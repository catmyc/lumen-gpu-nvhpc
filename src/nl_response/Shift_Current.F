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
 !   r^b_cv r^c_{vc;i} ~ 1/(2 dkappa_i) sum_{s=+-} s  r^b_cv(k) T_vv'(k,k+s) r^c_v'c'(k+s) T*_cc'(k,k+s)
 !
 ! T is the parallel transport k <- k+s. On coarse grids the band with index n at k+s is often
 ! NOT the continuation of band n at k (crossings, also with bands outside NRBands), and
 ! |S_nn| << 1. The bands are therefore followed by character: inside the valence and inside
 ! the conduction manifold each band n at k is matched to the band p(n) at k+s with the largest
 ! |S_np|^2 (greedy assignment). For each degenerate group G at k the transport is the unitary
 ! (polar) part of the block S(G,p(G)), i.e. S/|S| for a non-degenerate band. The accumulated
 ! quantity is gauge invariant and O(dk^2) accurate; on a fine grid it reduces to the plain
 ! band-index estimator (p(n)=n, |S_nn| -> 1).
 ! When the grid has at least 6 points along direction i (as in DIPOLE_overlaps, where the
 ! overlaps with k+2dk are then stored in DIP_S(:,:,i+3,:)) the four-point stencil
 !   f' = 4/3 [f(+1)-f(-1)]/(2 dkappa) - 1/3 [f(+2)-f(-2)]/(4 dkappa)
 ! is used, error O(dk^4); otherwise the central difference, error O(dk^2).
 ! S are the ground-state overlaps DIP_S, r the covariant dipoles rotated to the BZ
 ! (NR_dipoles_bz). Reduced -> Cartesian: d/dk_a = sum_i a(i,a)/(2 pi) d/dkappa_i.
 !
 ! Output in atomic units (e = hbar = 1, Bohr, Hartree): 1 a.u. = 8.9453 muA/V^2.
!
 ! Sign convention: the output is -1 times the expression above with e>0, i.e. the
 ! convention of Sipe & Shkrebtii as used in the ab initio literature (Wannier90 /
 ! Ibanez-Azpiroz et al. PRB 97, 245143 (2018)) and of the Lumen real-time + yambopy
 ! analysis. With it, GeS monolayer gives sigma^{yyy} < 0 at the main peak (~2.8 eV),
 ! as in the references.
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
 use functions,      ONLY:outer,band_groups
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
 integer     :: i_sp,ikbz,ik,id_red,isg,is,idx(3),iv,ic,nbf,ia,ib,icc,ikn,nb1,nb2,istep
 integer     :: max_step(3)
 integer,  allocatable :: blo(:),bhi(:),pmap(:)
 real(SP)    :: fac,G(3,3),w_cv,pref,wstep(2,3)
 real(SP),   allocatable :: delta_w(:)
 complex(SP) :: X(3,3,3)
 complex(SP), allocatable :: Sk(:,:),Tm(:,:),r_nb(:,:,:)
 complex(SP), allocatable :: r_k(:,:,:),r_tr(:,:,:,:,:,:)
 !
 sc_out=cZERO
 !
 if (any(E%nbf(1:n_sp_pol)/=E%nbm(1:n_sp_pol))) call error(' Shift current implemented only for insulators')
 if (.not.allocated(k_map%k_map_dir)) call error(' Shift current: k_map not available (overlaps are needed)')
 !
 pref=pi*spin_occ/2._SP/real(k%nbz,SP)/DL_vol      ! sign: see the convention note above
 !
 nb1=NR_bands(1)
 nb2=NR_bands(2)
 !
 ! Finite-difference stencil along each reduced direction (same rule as DIPOLE_overlaps)
 !
 max_step=1
 wstep=0._SP
 wstep(1,:)=1._SP
 do id_red=1,3
   if (k_map%max_kdir(id_red)>=6) then
     max_step(id_red)=2
     wstep(:,id_red)=(/4._SP/3._SP,-1._SP/3._SP/)   ! weights of [f(+n)-f(-n)]/(2 n dkappa)
   endif
 enddo
 !
 YAMBO_ALLOC(delta_w,(NR_n_freqs))
 YAMBO_ALLOC(blo,(nb1:nb2))
 YAMBO_ALLOC(bhi,(nb1:nb2))
 YAMBO_ALLOC(pmap,(nb1:nb2))
 YAMBO_ALLOC(Sk,(nb1:nb2,nb1:nb2))
 YAMBO_ALLOC(Tm,(nb1:nb2,nb1:nb2))
 !
 call live_timing("Shift current:",k%nbz*n_sp_pol)
 !
 do i_sp=1,n_sp_pol
   !
   nbf=E%nbf(i_sp)
   if (NR_bands(1)>nbf.or.NR_bands(2)<=nbf) call error(' NRBands must include both valence and conduction bands')
   !
   YAMBO_ALLOC(r_k, (3,nbf+1:nb2,nb1:nbf))
   YAMBO_ALLOC(r_nb,(3,nbf+1:nb2,nb1:nbf))
   YAMBO_ALLOC(r_tr,(3,nbf+1:nb2,nb1:nbf,3,2,2))
   !
   do ikbz=1,k%nbz
     !
     ik=k%sstar(ikbz,1)
     !
     ! Degenerate groups at k (separately in valence and conduction)
     !
     call band_groups(E%E(NR_bands(1):nbf,ik,i_sp),deg_thr,NR_bands(1),blo(NR_bands(1):nbf),bhi(NR_bands(1):nbf))
     call band_groups(E%E(nbf+1:NR_bands(2),ik,i_sp),deg_thr,nbf+1,blo(nbf+1:NR_bands(2)),bhi(nbf+1:NR_bands(2)))
     !
     ! Dipoles at k, and dipoles at the neighbours k +/- n dk_i (n=1,2) transported back to k:
     !   r_tr^c_cv = sum_{c'v'} T_cc' r^c_c'v'(k+s) T*_vv' ,  so that  r^c_{vc}(transported) = conjg(r_tr)
     !
     call NR_dipoles_bz(ikbz,i_sp,nbf,k,r_k)
     do id_red=1,3
       if (k_map%max_kdir(id_red)==1) cycle
       do istep=1,max_step(id_red)
         do is=1,2
           isg=3-2*is      ! is=1 -> +n dk, is=2 -> -n dk
           idx=k_map%k_map_inv(ikbz,:)
           idx(id_red)=idx(id_red)+isg*istep*k_map%step
           idx=k_periodic_idx(idx,k_map)
           ikn=k_map%k_map_dir(idx(1),idx(2),idx(3))
           call NR_dipoles_bz(ikn,i_sp,nbf,k,r_nb)
           !
           ! S(k,k+n dk) = DIP_S(:,:,i+3(n-1),k);  S(k,k-n dk) = S(k-n dk,k)^+
           if (isg==1) then
             Sk=DIP_S(nb1:nb2,nb1:nb2,id_red+(istep-1)*3,ikbz,i_sp)
           else
             Sk=conjg(transpose(DIP_S(nb1:nb2,nb1:nb2,id_red+(istep-1)*3,ikn,i_sp)))
           endif
           !
           ! Follow the bands by maximum overlap, separately in valence and conduction
           call match_bands(nb1,nbf)
           call match_bands(nbf+1,nb2)
           !
           ! Transport matrices T(G,p(G)) = polar part of S(G,p(G)) for each degenerate group G
           call build_transport(nb1,nbf)
           call build_transport(nbf+1,nb2)
           !
           do icc=1,3
             r_tr(icc,:,:,id_red,is,istep)=matmul(Tm(nbf+1:nb2,nbf+1:nb2), &
&                                        matmul(r_nb(icc,:,:),conjg(transpose(Tm(nb1:nbf,nb1:nbf)))))
           enddo
         enddo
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
         do id_red=1,3
           if (k_map%max_kdir(id_red)==1) cycle
           do istep=1,max_step(id_red)
             fac=wstep(istep,id_red)*real(k_map%max_kdir(id_red),SP)/(4._SP*pi*real(istep*k_map%step,SP))
             do is=1,2
               isg=3-2*is
               ! X(a,b,c) += s fac a(i,a) r^b_cv(k) r^c_vc(k+s, transported)
               do ia=1,3
                 X(ia,:,:)=X(ia,:,:)+real(isg,SP)*fac*a(id_red,ia)* &
&                          outer(r_k(:,ic,iv),conjg(r_tr(:,ic,iv,id_red,is,istep)))
               enddo
             enddo ! is
           enddo ! istep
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
   YAMBO_FREE(r_tr)
   !
 enddo ! i_sp
 !
 call live_timing()
 !
 YAMBO_FREE(delta_w)
 YAMBO_FREE(blo)
 YAMBO_FREE(bhi)
 YAMBO_FREE(pmap)
 YAMBO_FREE(Sk)
 YAMBO_FREE(Tm)
 !
 contains
   !
   subroutine match_bands(n1,n2)
     ! pmap(n) = band at k+s matched to band n at k, greedy on |S(n,m)|^2 within [n1,n2]
     integer, intent(in) :: n1,n2
     real(SP) :: A(n1:n2,n1:n2)
     integer  :: it,loc(2)
     A=abs(Sk(n1:n2,n1:n2))**2
     do it=n1,n2
       loc=maxloc(A)+n1-1
       pmap(loc(1))=loc(2)
       A(loc(1),:)=-1._SP
       A(:,loc(2))=-1._SP
     enddo
   end subroutine match_bands
   !
   subroutine build_transport(n1,n2)
     ! Tm(G,p(G)) = S(G,p(G)) [S^+ S]^(-1/2)  (unitary polar factor), zero elsewhere
     integer, intent(in) :: n1,n2
     integer     :: l,ng,it
     complex(SP) :: P(n2-n1+1,n2-n1+1),Id(n2-n1+1,n2-n1+1)
     Tm(n1:n2,n1:n2)=cZERO
     l=n1
     do while (l<=n2)
       ng=bhi(l)-blo(l)+1
       P(1:ng,1:ng)=Sk(blo(l):bhi(l),pmap(blo(l):bhi(l)))
       if (ng==1) then
         if (abs(P(1,1))>1.E-6_SP) P(1,1)=P(1,1)/abs(P(1,1))
       else
         ! Newton-Schulz iteration X <- X (3 - X^+ X)/2, converges to the polar factor
         ! for singular values in (0,sqrt(3)); |S| <= 1 here
         Id(1:ng,1:ng)=cZERO
         do it=1,ng
           Id(it,it)=(1._SP,0._SP)
         enddo
         do it=1,60
           P(1:ng,1:ng)=0.5_SP*matmul(P(1:ng,1:ng),3._SP*Id(1:ng,1:ng)- &
&                       matmul(conjg(transpose(P(1:ng,1:ng))),P(1:ng,1:ng)))
         enddo
       endif
       Tm(blo(l):bhi(l),pmap(blo(l):bhi(l)))=P(1:ng,1:ng)
       l=bhi(l)+1
     enddo
   end subroutine build_transport
   !
end subroutine Shift_Current
