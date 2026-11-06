!
! License-Identifier: GPL
!
! Copyright (C) 2026 The Lumen Team
!
! Authors (see AUTHORS file for details): CA
!
#include<y_memory.h>
!
subroutine Injection_Current(E,k,Xw,inj_out)
 !
 ! Injection-current rate tensor (independent particles / QP energies), cold insulator:
 !
 !   d J^a / dt = sum_bc eta^{abc}(0;w,-w) E^b(w) E^c(-w)
 !
 !   eta^{abc} = -(2 pi e^3 f / hbar^2) Int[dk] sum_{v,c} Delta^a_cv r^b_cv r^c_vc delta(w_cv - w)
 !
 ! with Delta^a_cv = d_a (e_c - e_v)/hbar the difference of group velocities.
 ! It is the 1/eta (population) part of the second-order current (see shift_current_analytic
 ! notes, Sec. 7). eta^{acb} = conjg(eta^{abc}):
 !   - Re eta (symmetric in b,c)     -> linear injection (zero with time-reversal symmetry)
 !   - Im eta (antisymmetric in b,c) -> circular injection (circular photogalvanic effect)
 !
 ! Delta^a_cv is obtained by central finite differences of the transition energies on the
 ! k-grid (band-index ordered), converted from reduced to Cartesian coordinates.
 !
 ! Output in atomic units: 1 a.u. = 3.6981E+11 A/(V^2 s).
 !
 use pars,           ONLY:SP,pi,cZERO
 use electrons,      ONLY:levels,n_sp_pol,spin_occ
 use D_lattice,      ONLY:DL_vol,a
 use frequency,      ONLY:w_samp
 use R_lattice,      ONLY:bz_samp,k_map
 use vec_operate,    ONLY:k_periodic_idx
 use nl_resp,        ONLY:NR_bands,NR_n_freqs
 use smearing,       ONLY:delta_rep
 use LIVE_t,         ONLY:live_timing
 use y_memory_alloc
 !
 implicit none
 !
 type(levels),   intent(in)  :: E
 type(bz_samp),  intent(in)  :: k
 type(w_samp),   intent(in)  :: Xw
 complex(SP),    intent(out) :: inj_out(NR_n_freqs,3,3,3)
 !
 ! Work Space
 !
 integer     :: i_sp,ikbz,ik,id_red,is,isg,idx(3),iv,ic,nbf,ia,ib,icc
 integer     :: ik_pm(3,2)       ! IBZ index of k +/- dk_i
 real(SP)    :: fac(3),w_cv,dw(3),Delta(3),pref
 real(SP),   allocatable :: delta_w(:)
 complex(SP) :: rr(3,3)
 complex(SP), allocatable :: r_k(:,:,:)
 !
 inj_out=cZERO
 !
 if (any(E%nbf(1:n_sp_pol)/=E%nbm(1:n_sp_pol))) call error(' Injection current implemented only for insulators')
 if (.not.allocated(k_map%k_map_dir)) call error(' Injection current: k_map not available')
 !
 pref=-2._SP*pi*spin_occ/real(k%nbz,SP)/DL_vol
 !
 YAMBO_ALLOC(delta_w,(NR_n_freqs))
 !
 call live_timing("Injection current:",k%nbz*n_sp_pol)
 !
 do i_sp=1,n_sp_pol
   !
   nbf=E%nbf(i_sp)
   if (NR_bands(1)>nbf.or.NR_bands(2)<=nbf) call error(' NRBands must include both valence and conduction bands')
   !
   YAMBO_ALLOC(r_k,(3,nbf+1:NR_bands(2),NR_bands(1):nbf))
   !
   do ikbz=1,k%nbz
     !
     ik=k%sstar(ikbz,1)
     !
     call NR_dipoles_bz(ikbz,i_sp,nbf,k,r_k)
     !
     ! neighbours k +/- dk_i along the reciprocal lattice vectors
     !
     fac=0._SP
     ik_pm=ik
     do id_red=1,3
       if (k_map%max_kdir(id_red)==1) cycle
       fac(id_red)=real(k_map%max_kdir(id_red),SP)/(4._SP*pi*real(k_map%step,SP))
       do is=1,2
         isg=3-2*is
         idx=k_map%k_map_inv(ikbz,:)
         idx(id_red)=idx(id_red)+isg*k_map%step
         idx=k_periodic_idx(idx,k_map)
         ik_pm(id_red,is)=k%sstar(k_map%k_map_dir(idx(1),idx(2),idx(3)),1)
       enddo
     enddo
     !
     do iv=NR_bands(1),nbf
       do ic=nbf+1,NR_bands(2)
         !
         w_cv=E%E(ic,ik,i_sp)-E%E(iv,ik,i_sp)
         !
         delta_w(:)=-aimag(delta_rep(Xw%p(:),cmplx(w_cv,0._SP,kind=SP),'r',Xw%damp_type))/pi
         if (all(abs(delta_w)<1.E-10_SP)) cycle
         !
         ! Delta^a_cv = d_a w_cv  (central differences, reduced -> Cartesian)
         !
         dw=(E%E(ic,ik_pm(:,1),i_sp)-E%E(iv,ik_pm(:,1),i_sp)) &
&          -(E%E(ic,ik_pm(:,2),i_sp)-E%E(iv,ik_pm(:,2),i_sp))     ! w_cv(k+dk_i)-w_cv(k-dk_i)
         Delta=matmul(fac*dw,a)                                     ! sum_i fac_i dw_i a(i,:)
         !
         rr=outer(r_k(:,ic,iv),conjg(r_k(:,ic,iv)))                 ! rr(b,c) = r^b_cv r^c_vc
         do ia=1,3
           do ib=1,3
             do icc=1,3
               inj_out(:,ia,ib,icc)=inj_out(:,ia,ib,icc)+pref*Delta(ia)*rr(ib,icc)*delta_w(:)
             enddo
           enddo
         enddo
         !
       enddo ! ic
     enddo ! iv
     !
     call live_timing(steps=1)
     !
   enddo ! ikbz
   !
   YAMBO_FREE(r_k)
   !
 enddo ! i_sp
 !
 call live_timing()
 !
 YAMBO_FREE(delta_w)
 !
 contains
   !
   pure function outer(x,y)
     ! outer product: outer(i,j) = x(i) y(j)
     complex(SP), intent(in) :: x(3),y(3)
     complex(SP)             :: outer(3,3)
     outer=spread(x,2,3)*spread(y,1,3)
   end function outer
   !
end subroutine Injection_Current
