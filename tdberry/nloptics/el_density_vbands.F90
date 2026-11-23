!
! License-Identifier: GPL
!
! Copyright (C) 2016 The Yambo Team
!
! Authors (see AUTHORS file for details): MG CA   
!
subroutine el_density_vbands(en,Xk,rho,VAL_BANDS)
 !
 !Electronic density from the time-dependent valence bands 
 !(much faster than the standard el_density_vbands() subsoutine)
 !
 !Note that here the identity
 !
 ! \sum_{S_k} F(S_k r) = 1/R_k \sum_{S} F(S r) (1)
 ! 
 !where S_k is a symm. op. in the star of k, S is a generic symm. op.
 !and R_k is the rank of the small group at k.
 !
 !Using (1) the density is calculated in two steps
 !
 ! rho(r) = 1/nkibz \sum_{ n k S_k } f_{n k} |wf_{n k}(S_k^-1 r)|^2=
 !        = 1/nkibz \sum_{S} \sum_{n k} f_{n k}/R_k |wf_{n k}(S^-1 r)|^2 =
 !        = 1/nsym \sum_{S} ( \sum_{n k} f_{n k} w_k |wf_{n k}(S^-1 r)|^2 )
 !
 ! where we have used the relation
 !
 ! w_k = nsym/(nkibz * rank(k))
 !
 !
 use pars,          ONLY:SP,rZERO
 use electrons,     ONLY:levels,n_sp_pol,spin_occ
 use R_lattice,     ONLY:bz_samp
 use D_lattice,     ONLY:nsym,i_time_rev
 use FFT_m,         ONLY:fft_size,fft_rot_r
 use parallel_m,    ONLY:PAR_IND_Xk_ibz,PAR_COM_Xk_ibz_INDEX,PAR_Xk_ibz_index,PAR_Xk_nibz
 use parallel_int,  ONLY:PP_redux_wait
 use timing_m,       ONLY:timing
 !
 implicit none
 type(bz_samp),intent(in)  :: Xk
 type(levels), intent(in)  :: en       
 real(SP),     intent(out) :: rho(fft_size)
 complex(SP),  intent(in)  :: VAL_BANDS(fft_size,maxval(en%nbf),PAR_Xk_nibz,n_sp_pol)
 !
 ! Work Space 
 !
 integer     :: i1,ik,is,rho_syms,ir,ik_mem
 real(SP)    :: rho_no_sym(fft_size)
 !
 call timing('FL Density',OPR='start')
 !
!$OMP PARALLEL WORKSHARE  
 rho_no_sym=rZERO
!$OMP END PARALLEL WORKSHARE  
 !
 do ik=1,Xk%nibz
   !  
   if (.not.PAR_IND_Xk_ibz%element_1D(ik)) cycle
   ik_mem=PAR_Xk_ibz_index(ik)
   !
   !$omp parallel do default(shared), private(is,ir),reduction(+:rho_no_sym),collapse(2)
   do is=1,n_sp_pol
     do ir=1,fft_size
       rho_no_sym(ir)=rho_no_sym(ir)+real(spin_occ,SP)*Xk%weights(ik)*&
&                         sum(abs(VAL_BANDS(ir,:en%nbf(is),ik_mem,is))**2._SP)
     enddo
   enddo
   !$omp end parallel do
   !
 enddo
 !
 call PP_redux_wait(rho_no_sym,COMM=PAR_COM_Xk_ibz_INDEX%COMM)
 !
 ! Simmetrization
 !
 rho_syms=nsym/(i_time_rev+1)
!$OMP PARALLEL WORKSHARE  
 rho(:)=rZERO
!$OMP END PARALLEL WORKSHARE  
 ! 
!$omp parallel do default(shared), private(ir), reduction(+:rho)
 do ir=1,fft_size
   rho(ir)=rho(ir)+sum(rho_no_sym(fft_rot_r(ir,1:rho_syms)))/real(nsym,SP)
 enddo
!$omp end parallel do
 !
!$omp parallel do
 do ir=1,fft_size
   rho(ir)=real(1._SP+i_time_rev,SP)*rho(ir)
 enddo
!$omp end parallel do
 !
 call timing('FL Density',OPR='stop')
 !
end subroutine

!
!> Variation of the electronic density with respect to the reference one (double precision)
!>
!>   delta_rho(r) = sum_{k,v} w_k occ [ 2 Re( phi_v^*(r) dpsi_v(r) ) + |dpsi_v(r)|^2 ]
!>   dpsi_v(r)    = sum_{ib>=lowest_band} [ V(ib,v) - delta(ib,v) ] phi_ib(r)
!>
!> phi are the Kohn-Sham wave-functions (stored in single precision), all the arithmetic is
!> in double precision: delta_rho does not suffer of the cancellation rho(t)-rho_reference
!> and of the SP round-off. dpsi is built k-point by k-point (no additional large arrays).
!> Symmetrization as in el_density_vbands.
subroutine NL_delta_density_DP(en,Xk,V_bands,drho,lowest_band)
 !
 use pars,          ONLY:SP,DP,cONE_DP
 use electrons,     ONLY:levels,n_sp_pol,spin_occ,n_spinor
 use R_lattice,     ONLY:bz_samp
 use D_lattice,     ONLY:nsym,i_time_rev
 use FFT_m,         ONLY:fft_size,fft_rot_r
 use QP_m,          ONLY:QP_nk
 use wave_func,     ONLY:WF
 use nl_optics,     ONLY:NL_bands
 use parallel_m,    ONLY:PAR_IND_Xk_ibz,PAR_COM_Xk_ibz_INDEX
 use parallel_int,  ONLY:PP_redux_wait
 use timing_m,      ONLY:timing
 !
 implicit none
 !
 type(bz_samp),intent(in)  :: Xk
 type(levels), intent(in)  :: en       
 integer,      intent(in)  :: lowest_band
 complex(DP),  intent(in)  :: V_bands(NL_bands(2),maxval(en%nbf),QP_nk,n_sp_pol)
 real(DP),     intent(out) :: drho(fft_size)
 !
 ! Work Space 
 !
 integer     :: ik,is,rho_syms,ir,iv,ib,i_wf,i_spinor
 real(DP)    :: drho_no_sym(fft_size),fac
 complex(DP) :: dV,phi_v
 complex(DP), allocatable :: dpsi(:,:)
 !
 call timing('NL delta Density',OPR='start')
 !
 allocate(dpsi(fft_size,maxval(en%nbf)))
 drho_no_sym=0._DP
 !
 do ik=1,Xk%nibz
   if (.not.PAR_IND_Xk_ibz%element_1D(ik)) cycle
   do is=1,n_sp_pol
     !
     fac=real(spin_occ,DP)*real(Xk%weights(ik),DP)
     !
     ! dpsi_v(r)
     !
     dpsi=(0._DP,0._DP)
!$omp parallel do default(shared), private(iv,ib,dV,i_wf,i_spinor)
     do iv=1,en%nbf(is)
       do ib=lowest_band,NL_bands(2)
         dV=V_bands(ib,iv,ik,is)
         if(ib==iv) dV=dV-cONE_DP
         if(dV==(0._DP,0._DP)) cycle
         i_wf=WF%index(ib,ik,is)
         do i_spinor=1,n_spinor
           dpsi(:,iv)=dpsi(:,iv)+dV*WF%r(:,i_spinor,i_wf)
         enddo
       enddo
     enddo
!$omp end parallel do
     !
     ! delta rho
     !
     do iv=1,en%nbf(is)
       if (iv>=lowest_band) then
         i_wf=WF%index(iv,ik,is)
!$omp parallel do default(shared), private(ir,i_spinor,phi_v)
         do ir=1,fft_size
           phi_v=(0._DP,0._DP)
           do i_spinor=1,n_spinor
             phi_v=phi_v+WF%r(ir,i_spinor,i_wf)
           enddo
           drho_no_sym(ir)=drho_no_sym(ir)+fac*(2._DP*real(conjg(phi_v)*dpsi(ir,iv),DP)+abs(dpsi(ir,iv))**2)
         enddo
!$omp end parallel do
       else
!$omp parallel do default(shared), private(ir)
         do ir=1,fft_size
           drho_no_sym(ir)=drho_no_sym(ir)+fac*abs(dpsi(ir,iv))**2
         enddo
!$omp end parallel do
       endif
     enddo
     !
   enddo
 enddo
 !
 deallocate(dpsi)
 !
 call PP_redux_wait(drho_no_sym,COMM=PAR_COM_Xk_ibz_INDEX%COMM)
 !
 ! Symmetrization
 !
 rho_syms=nsym/(i_time_rev+1)
 !
!$omp parallel do default(shared), private(ir)
 do ir=1,fft_size
   drho(ir)=real(1+i_time_rev,DP)*sum(drho_no_sym(fft_rot_r(ir,1:rho_syms)))/real(nsym,DP)
 enddo
!$omp end parallel do
 !
 call timing('NL delta Density',OPR='stop')
 !
end subroutine NL_delta_density_DP
