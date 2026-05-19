!
! License-Identifier: GPL
!
! Copyright (C) 2007 The Yambo Team
!
! Authors (see AUTHORS file for details): AM DS
!
! headers
!
#include<y_memory.h>
!
subroutine XCo_local(E,Xk,PAR_IND,l_herm,l_eval_en,rho,magn)
 !
 ! Local V_xc
 !
 use pars,          ONLY:SP,pi
 use electrons,     ONLY:levels,n_spin,n_spinor,spin
 use QP_m,          ONLY:QP_Vxc,QP_n_states,QP_nb,QP_table
 use R_lattice,     ONLY:bz_samp
 use FFT_m,         ONLY:fft_size
 use wave_func,     ONLY:WF
 use xc_functionals,ONLY:E_xc,V_xc,XC_potential_driver
 use global_XC,     ONLY:WF_xc_functional,WF_exx_fraction,WF_exx_screening,WF_kind
 use wrapper_omp,   ONLY:Vstar_dot_V_omp
 use parallel_m,    ONLY:PP_indexes
 use parallel_int,  ONLY:PP_redux_wait
 use pseudo,        ONLY:pp_is_uspp
 use timing_m,      ONLY:timing
 use y_memory_alloc
 !
 implicit none
 !
 type(levels) ::E       
 type(bz_samp)::Xk
 type(PP_indexes), intent(in) :: PAR_IND
 logical, intent(in) :: l_eval_en
 logical, intent(in) :: l_herm
 real(SP), intent(in), optional :: rho(fft_size)
 real(SP), intent(in), optional :: magn(fft_size,3)
 !
 ! Work Space
 !
 integer     ::i1,ifft,iwf,iwfp,ib,ibp,ik,i_sp_pol,i_par_band
 logical     ::l_alloc_free_Vxc,l_alloc_free_Exc
 complex(SP) ::c_ws(fft_size,n_spinor)
 !
 ! Spin support (collinear and not collinear)
 !
 complex(SP), allocatable :: V_xc_mat(:,:,:)
 !
 call timing('XCo_local',OPR="start")
 !
 ! Allocation 
 !
 l_alloc_free_Vxc = .not.allocated(V_xc)
 l_alloc_free_Exc =(.not.allocated(V_xc)) .and. l_eval_en

 if (l_alloc_free_Vxc) then
   YAMBO_ALLOC(V_xc,(fft_size,n_spin))
 endif
 if (l_alloc_free_Exc) then
   YAMBO_ALLOC(E_xc,(fft_size))
 endif
 !
 ! ...LDA (and more) Vxc
 !
 if (l_eval_en) then
   ! evaluate E_xc as a double check against DFT
   call XC_potential_driver(E,Xk,WF_kind,WF_xc_functional,0,&
   &         exx_fraction=WF_exx_fraction,exx_screening=WF_exx_screening)
 endif
 !
 ! evaluate v_xc
 if (present(rho)) then
   call XC_potential_driver(E,Xk,WF_kind,WF_xc_functional,1,rho=rho,magn=magn,&
   &                        exx_fraction=WF_exx_fraction,exx_screening=WF_exx_screening)
 else
   call XC_potential_driver(E,Xk,WF_kind,WF_xc_functional,1,&
   &                        exx_fraction=WF_exx_fraction,exx_screening=WF_exx_screening)
 endif
 !
 if (n_spin==1) then
   ! 
   do i1=1,QP_n_states
     !
     ib =QP_table(i1,1)
     ibp=QP_table(i1,2)
     ik =QP_table(i1,3)
     !
     i_par_band=ib
     !
     if (l_herm) then
       i_par_band=ib+(ibp-ib)*QP_nb
       !
       if (ib>ibp) then
         QP_Vxc(i1) = conjg(QP_Vxc(i1-1))
         cycle
       endif
       !
     endif
     !
     if (.not.PAR_IND%element_2D(i_par_band,ik)) cycle
     !
     ! <iwf|V_xc|iwfp>
     !
     iwf =WF%index(ib,ik,1)
     iwfp=WF%index(ibp,ik,1)
     ! 
     !$omp parallel do default(shared), private(ifft)
     do ifft=1,fft_size
       c_ws(ifft,1)=V_xc(ifft,1)*WF%r(ifft,1,iwfp)
     enddo
     !$omp end parallel do
     !
     QP_Vxc(i1)=Vstar_dot_V_omp(fft_size*n_spinor,cmplx(WF%r(:,:,iwf),kind=SP),c_ws)
     !
     if (pp_is_uspp) then
       call PP_vloc_augment(QP_Vxc(i1),V_xc,ik,ib,ibp)
     endif
     !
   enddo
   !
 else if (n_spin==2) then
   !
   YAMBO_ALLOC(V_xc_mat,(fft_size,n_spin,n_spin))
   !
   call Build_V_xc_mat(V_xc,V_xc_mat)
   !
   do i1=1,QP_n_states
     !
     ib =QP_table(i1,1)
     ibp=QP_table(i1,2)
     ik =QP_table(i1,3)
     i_sp_pol=spin(QP_table(i1,:))
     !
     if (.not.PAR_IND%element_2D(ib,ik)) cycle
     !
     if (n_spinor==1) then
       !
       iwf =WF%index(ib,ik,i_sp_pol)
       iwfp=WF%index(ibp,ik,i_sp_pol)
       !
       c_ws(:,1)=V_xc_mat(:,i_sp_pol,i_sp_pol)*WF%r(:,1,iwfp)
       !
       QP_Vxc(i1)=Vstar_dot_V_omp(fft_size*n_spinor,cmplx(WF%r(:,:,iwf),kind=SP),c_ws)
       !
       if (pp_is_uspp) then
         call error('[PPs] USPP: nspin=2 and n_spinor=1 not implemented')
       endif
       !
     else
       !
       iwf=WF%index(ib,ik,1)
       iwfp=WF%index(ibp,ik,1)
       !
       c_ws(:,1)=V_xc_mat(:,1,1)*WF%r(:,1,iwfp)+V_xc_mat(:,1,2)*WF%r(:,2,iwfp)
       c_ws(:,2)=V_xc_mat(:,2,1)*WF%r(:,2,iwfp)+V_xc_mat(:,2,2)*WF%r(:,2,iwfp)
       !
       QP_Vxc(i1)=Vstar_dot_V_omp(fft_size*n_spinor,cmplx(WF%r(:,:,iwf),kind=SP),c_ws)
       !
       if (pp_is_uspp) then
         call error('[PPs] USPP: nspin=2 and n_spinor>1 not implemented')
       endif
       !
     endif
     !
   enddo
   !
   YAMBO_FREE(V_xc_mat)
   !
 endif
 !
 call PP_redux_wait(QP_Vxc)
 !
 if (l_alloc_free_Vxc) then
   YAMBO_FREE(V_xc)
 endif
 if (l_alloc_free_Exc) then
   YAMBO_FREE(E_xc)
 endif
 !
 call timing('XCo_local',OPR="stop")
 !
end subroutine
