!
! License-Identifier: GPL
!
! Copyright (C) 2026 The Yambo / Lumen Team
!
! Authors (see AUTHORS file for details): CA
!
#include<y_memory.h>
!
subroutine Shift_Current(E,k,Xw,sc_out)
 !
 ! DC shift-current conductivity (independent particles / QP energies), cold insulator.
 !
 !   J^a(0) = sum_bc sigma^{abc}(0;w,-w) E^b(w) E^c(-w) + (w <-> -w)
 !
 !   sigma^{abc} = -(pi e^3 f / 2 hbar^2) Int[dk] sum_{v,c}
 !                  Im[ r^b_cv r^c_{vc;a} + r^c_cv r^b_{vc;a} ] delta(w_cv - w)
 !
 ! For b=c: sigma^{abb} = -(pi e^3 f/hbar^2) Int[dk] sum R^{a,b}_cv |r^b_cv|^2 delta(w_cv - w),
 ! with shift vector R^{a,b}_cv = d_a phi^b_cv + xi^a_cc - xi^a_vv
 ! (Sipe & Shkrebtii, PRB 61, 5337 (2000); derivation: shift_current_analytic notes, Sec. 7).
 !
 ! The generalized derivative is evaluated with the gauge-invariant finite difference
 !
 !   r^b_cv r^c_{vc;i} ~ 1/(2 dkappa_i) sum_{s=+-} s  r^b_cv(k) S_vv'(k,k+s) r^c_v'c'(k+s) S_c'c(k+s,k)
 !
 ! v' (c') run over the bands degenerate with v (c) at k: the accumulated quantity is then
 ! invariant under U(N) rotations of degenerate subspaces. S are the ground-state overlaps
 ! DIP_S, r the covariant dipoles rotated to the BZ (NR_dipoles_bz). Error O(dk^2).
 ! Reduced -> Cartesian: d/dk_a = sum_i a(i,a)/(2 pi) d/dkappa_i.
 !
 ! Output in atomic units (e = hbar = 1, Bohr, Hartree): 1 a.u. = 8.9453 muA/V^2.
 ! sigma^{abc} is real and symmetric in (b,c); it is stored in the real part of sc_out.
 !
 use pars,           ONLY:SP,pi,cZERO
 use electrons,      ONLY:levels,n_sp_pol,spin_occ
 use DIPOLES,        ONLY:DIP_S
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
 complex(SP),    intent(out) :: sc_out(NR_n_freqs,3,3,3)
 !
 ! Work Space
 !
 real(SP), parameter :: deg_thr=1.E-5_SP   ! Ha, degeneracy threshold
 integer     :: i_sp,ikbz,ik,id_red,isg,is,idx(3),iv,ic,nbf,ia,ib,icc,v1,v2,c1,c2,ikn
 integer     :: ik_nb(3,2)
 integer,  allocatable :: blo(:),bhi(:)
 real(SP)    :: fac,G(3,3),w_cv,pref
 real(SP),   allocatable :: delta_w(:)
 complex(SP) :: q(3),X(3,3,3)
 complex(SP), allocatable :: Svv(:),Scc(:)
 complex(SP), allocatable :: r_k(:,:,:),r_nb(:,:,:,:,:)
 !
 sc_out=cZERO
 !
 if (any(E%nbf(1:n_sp_pol)/=E%nbm(1:n_sp_pol))) call error(' Shift current implemented only for insulators')
 if (.not.allocated(k_map%k_map_dir)) call error(' Shift current: k_map not available (overlaps are needed)')
 !
 pref=-pi*spin_occ/2._SP/real(k%nbz,SP)/DL_vol
 !
 YAMBO_ALLOC(delta_w,(NR_n_freqs))
 YAMBO_ALLOC(blo,(NR_bands(1):NR_bands(2)))
 YAMBO_ALLOC(bhi,(NR_bands(1):NR_bands(2)))
 YAMBO_ALLOC(Svv,(NR_bands(1):NR_bands(2)))
 YAMBO_ALLOC(Scc,(NR_bands(1):NR_bands(2)))
 !
 call live_timing("Shift current:",k%nbz*n_sp_pol)
 !
 do i_sp=1,n_sp_pol
   !
   nbf=E%nbf(i_sp)
   if (NR_bands(1)>nbf.or.NR_bands(2)<=nbf) call error(' NRBands must include both valence and conduction bands')
   !
   YAMBO_ALLOC(r_k, (3,nbf+1:NR_bands(2),NR_bands(1):nbf))
   YAMBO_ALLOC(r_nb,(3,nbf+1:NR_bands(2),NR_bands(1):nbf,3,2))
   !
   do ikbz=1,k%nbz
     !
     ik=k%sstar(ikbz,1)
     !
     ! Degenerate groups at k (separately in valence and conduction)
     !
     call band_groups(NR_bands(1),nbf)
     call band_groups(nbf+1,NR_bands(2))
     !
     ! Dipoles at k and at the first neighbours k +/- dk_i (same gauge as DIP_S)
     !
     call NR_dipoles_bz(ikbz,i_sp,nbf,k,r_k)
     do id_red=1,3
       if (k_map%max_kdir(id_red)==1) cycle
       do is=1,2
         isg=3-2*is      ! is=1 -> +dk, is=2 -> -dk
         idx=k_map%k_map_inv(ikbz,:)
         idx(id_red)=idx(id_red)+isg*k_map%step
         idx=k_periodic_idx(idx,k_map)
         ik_nb(id_red,is)=k_map%k_map_dir(idx(1),idx(2),idx(3))
         call NR_dipoles_bz(ik_nb(id_red,is),i_sp,nbf,k,r_nb(:,:,:,id_red,is))
       enddo
     enddo
     !
     do iv=NR_bands(1),nbf
       do ic=nbf+1,NR_bands(2)
         !
         w_cv=E%E(ic,ik,i_sp)-E%E(iv,ik,i_sp)
         !
         ! delta(w_cv - w), same broadening as in Xhi1
         delta_w(:)=-aimag(delta_rep(Xw%p(:),cmplx(w_cv,0._SP,kind=SP),'r',Xw%damp_type))/pi
         if (all(abs(delta_w)<1.E-10_SP)) cycle
         !
         X=cZERO   ! X(a,b,c) = r^b_cv r^c_{vc;a}  (Cartesian a)
         !
         v1=blo(iv); v2=bhi(iv)   ! bands degenerate with v
         c1=blo(ic); c2=bhi(ic)   ! bands degenerate with c
         !
         do id_red=1,3
           if (k_map%max_kdir(id_red)==1) cycle
           fac=real(k_map%max_kdir(id_red),SP)/(4._SP*pi*real(k_map%step,SP))
           do is=1,2
             isg=3-2*is
             ikn=ik_nb(id_red,is)
             if (isg==1) then
               Svv(v1:v2)=      DIP_S(iv,v1:v2,id_red,ikbz,i_sp)    ! <u_v(k)|u_v'(k+dk)>
               Scc(c1:c2)=conjg(DIP_S(ic,c1:c2,id_red,ikbz,i_sp))   ! <u_c'(k+dk)|u_c(k)>
             else
               Svv(v1:v2)=conjg(DIP_S(v1:v2,iv,id_red,ikn,i_sp))    ! <u_v(k)|u_v'(k-dk)>
               Scc(c1:c2)=      DIP_S(c1:c2,ic,id_red,ikn,i_sp)     ! <u_c'(k-dk)|u_c(k)>
             endif
             ! q^c = sum_{v'c'} S_vv' r^c_v'c'(k+s) S_c'c ,  with r_v'c' = conjg(r_c'v')
             do icc=1,3
               q(icc)=sum( Scc(c1:c2)*matmul(conjg(r_nb(icc,c1:c2,v1:v2,id_red,is)),Svv(v1:v2)) )
             enddo
             ! X(a,b,c) += s fac a(i,a) r^b_cv(k) q^c
             do ia=1,3
               X(ia,:,:)=X(ia,:,:)+real(isg,SP)*fac*a(id_red,ia)*outer(r_k(:,ic,iv),q)
             enddo
           enddo ! is
         enddo ! id_red
         !
         do ia=1,3
           G=aimag(X(ia,:,:)+transpose(X(ia,:,:)))     ! Im[ X^{bc} + X^{cb} ]
           do ib=1,3
             do icc=1,3
               sc_out(:,ia,ib,icc)=sc_out(:,ia,ib,icc)+pref*G(ib,icc)*delta_w(:)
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
   YAMBO_FREE(r_nb)
   !
 enddo ! i_sp
 !
 call live_timing()
 !
 YAMBO_FREE(delta_w)
 YAMBO_FREE(blo)
 YAMBO_FREE(bhi)
 YAMBO_FREE(Svv)
 YAMBO_FREE(Scc)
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
   subroutine band_groups(b1,b2)
     ! blo(b):bhi(b) = bands in [b1,b2] degenerate with b at the current k
     integer, intent(in) :: b1,b2
     integer :: ib1,ib2
     ib1=b1
     do while (ib1<=b2)
       ib2=ib1
       do while (ib2<b2)
         if (abs(E%E(ib2+1,ik,i_sp)-E%E(ib1,ik,i_sp))>deg_thr) exit
         ib2=ib2+1
       enddo
       blo(ib1:ib2)=ib1
       bhi(ib1:ib2)=ib2
       ib1=ib2+1
     enddo
   end subroutine band_groups
   !
end subroutine Shift_Current
