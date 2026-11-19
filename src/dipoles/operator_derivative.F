!
! License-Identifier: GPL
!
! Copyright (C) 2026 The Lumen Team
!
! Authors (see AUTHORS file for details): CA
!
#include<y_memory.h>
!
subroutine operator_derivative(ikbz,i_sp,E,k,nt1,nbf,nb2,deg_thr,r_k,rd,xiV,xiC,vel,deg_stats)
 !
 ! k-derivatives at the BZ point ikbz with the operator method (no band matching). Used by the
 ! second-order responses (Shift_Current, SHG) and available for any other k-derivative of
 ! interband operators built from the covariant dipoles and the overlaps DIP_S.
 ! See the shift_current_analytic notes,
 ! Sec. "Operator method".
 !
 ! The window [nt1,nb2] is split in the valence V=[nt1,nbf] and conduction C=[nbf+1,nb2] blocks.
 ! Quantities at k' = k +/- s dk are transported to k with the unitary (polar) part of the
 ! overlap blocks, T_V = polar S_VV(k,k'), T_C = polar S_CC(k,k'):
 !
 !   X~^b(k') = T_C r^b_CV(k') T_V^+        (interband operator)
 !   H~_V(k') = T_V diag E_V(k') T_V^+,  H~_C(k') = T_C diag E_C(k') T_C^+
 !
 ! and differentiated with the same finite-difference stencil (4-point if >= 6 k-points along
 ! the direction, 2-point otherwise). This gives the covariant derivatives D^a X^b, D^a H with the
 ! Berry connection restricted to the two blocks. Then
 !
 !   xi^a_nm  = (D^a H)_nm / (i w_nm)        n/=m in the same block, different degenerate groups
 !   v^a_n    = Re (D^a H)_nn = d_a E_n
 !   r^b_{cv;a} = (D^a X^b)_cv + i sum_c' xi^a_cc' r^b_c'v - i sum_v' r^b_cv' xi^a_v'v
 !
 ! Inside a block xi^a_nm (n/=m) is the intra-block interband position r^a_nm.
 ! Pairs inside a degenerate group are left at zero. Groups are chains of consecutive bands with
 ! splitting < deg_thr (in nl_response: input NRDegThr, default 0.25*eta, see NL_resp_driver).
 !
 ! Output (atomic units, Cartesian):
 !   r_k(b,c,v)    = r^b_cv at k
 !   rd(b,a,c,v)   = r^b_{cv;a}
 !   xiV(a,v,v')   = r^a_vv',   xiC(a,c,c') = r^a_cc'
 !   vel(a,n)      = d_a E_n
 !
 ! Non-periodic directions: r_cv comes from dipoles_bz, which drops the Cartesian components
 ! along directions not sampled by the k-grid; the k-derivatives along those directions vanish
 ! (no reduced direction with more than one k-point contributes to them).
 !
 use pars,           ONLY:SP,pi,cZERO,cONE,cI
 use electrons,      ONLY:levels
 use DIPOLES,        ONLY:DIP_S
 use D_lattice,      ONLY:a
 use R_lattice,      ONLY:bz_samp,k_map
 use vec_operate,    ONLY:k_periodic_idx
 use y_memory_alloc
 !
 implicit none
 !
 integer,       intent(in)  :: ikbz,i_sp,nt1,nbf,nb2
 real(SP),      intent(in)  :: deg_thr     ! Ha, bands closer than deg_thr form a degenerate group
 type(levels),  intent(in)  :: E
 type(bz_samp), intent(in)  :: k
 complex(SP),   intent(out) :: r_k(3,nbf+1:nb2,nt1:nbf)
 complex(SP),   intent(out) :: rd(3,3,nbf+1:nb2,nt1:nbf)
 complex(SP),   intent(out) :: xiV(3,nt1:nbf,nt1:nbf)
 complex(SP),   intent(out) :: xiC(3,nbf+1:nb2,nbf+1:nb2)
 real(SP),      intent(out) :: vel(3,nt1:nb2)
 real(SP),      intent(inout) :: deg_stats(2)   ! accumulated: (1) intra-block pairs grouped only by deg_thr,
                                                ! (2) all intra-block pairs (pass a dummy array if not needed)
 !
 ! Work Space
 !
 integer     :: ik,ikn,ikn_ibz,id_red,istep,is,isg,idx(3),ia,ib,i1,i2,max_step(3)
 real(SP)    :: fac,wstep(2,3),w12
 integer     :: grp(nt1:nb2)
 complex(SP), allocatable :: Sk(:,:),TV(:,:),TC(:,:),HV(:,:),HC(:,:),Mt(:,:),r_nb(:,:,:)
 complex(SP), allocatable :: DHV(:,:,:),DHC(:,:,:)
 !
 ik=k%sstar(ikbz,1)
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
 YAMBO_ALLOC(Sk,  (nt1:nb2,nt1:nb2))
 YAMBO_ALLOC(TV,  (nt1:nbf,nt1:nbf))
 YAMBO_ALLOC(TC,  (nbf+1:nb2,nbf+1:nb2))
 YAMBO_ALLOC(HV,  (nt1:nbf,nt1:nbf))
 YAMBO_ALLOC(HC,  (nbf+1:nb2,nbf+1:nb2))
 YAMBO_ALLOC(Mt,  (nbf+1:nb2,nt1:nbf))
 YAMBO_ALLOC(r_nb,(3,nbf+1:nb2,nt1:nbf))
 YAMBO_ALLOC(DHV, (3,nt1:nbf,nt1:nbf))
 YAMBO_ALLOC(DHC, (3,nbf+1:nb2,nbf+1:nb2))
 !
 call dipoles_bz(ikbz,i_sp,nt1,nbf,nb2,k,r_k)
 !
 rd =cZERO
 DHV=cZERO
 DHC=cZERO
 !
 do id_red=1,3
   if (k_map%max_kdir(id_red)==1) cycle
   do istep=1,max_step(id_red)
     fac=wstep(istep,id_red)*real(k_map%max_kdir(id_red),SP)/(4._SP*pi*real(istep*k_map%step,SP))
     do is=1,2
       isg=3-2*is      ! is=1 -> +n dk, is=2 -> -n dk
       idx=k_map%k_map_inv(ikbz,:)
       idx(id_red)=idx(id_red)+isg*istep*k_map%step
       idx=k_periodic_idx(idx,k_map)
       ikn=k_map%k_map_dir(idx(1),idx(2),idx(3))
       ikn_ibz=k%sstar(ikn,1)
       call dipoles_bz(ikn,i_sp,nt1,nbf,nb2,k,r_nb)
       !
       ! S(k,k+n dk) = DIP_S(:,:,i+3(n-1),k);  S(k,k-n dk) = S(k-n dk,k)^+
       if (isg==1) then
         Sk=DIP_S(nt1:nb2,nt1:nb2,id_red+(istep-1)*3,ikbz,i_sp)
       else
         Sk=conjg(transpose(DIP_S(nt1:nb2,nt1:nb2,id_red+(istep-1)*3,ikn,i_sp)))
       endif
       !
       ! Polar part of the valence and conduction blocks (no band matching)
       call polar_part(nbf-nt1+1,Sk(nt1:nbf,nt1:nbf),TV)
       call polar_part(nb2-nbf,Sk(nbf+1:nb2,nbf+1:nb2),TC)
       !
       ! transported energies:  T diag(E(k')) T^+
       do i1=nt1,nbf
         HV(:,i1)=TV(:,i1)*E%E(i1,ikn_ibz,i_sp)
       enddo
       do i1=nbf+1,nb2
         HC(:,i1)=TC(:,i1)*E%E(i1,ikn_ibz,i_sp)
       enddo
       HV=matmul(HV,conjg(transpose(TV)))
       HC=matmul(HC,conjg(transpose(TC)))
       do ia=1,3
         DHV(ia,:,:)=DHV(ia,:,:)+real(isg,SP)*fac*a(id_red,ia)*HV
         DHC(ia,:,:)=DHC(ia,:,:)+real(isg,SP)*fac*a(id_red,ia)*HC
       enddo
       !
       ! transported operator  X~^b(k') = T_C r^b(k') T_V^+  ->  rd(b,a,:,:) += s fac a(i,a) X~^b
       do ib=1,3
         Mt=matmul(TC,matmul(r_nb(ib,:,:),conjg(transpose(TV))))
         do ia=1,3
           rd(ib,ia,:,:)=rd(ib,ia,:,:)+real(isg,SP)*fac*a(id_red,ia)*Mt
         enddo
       enddo
       !
     enddo ! is
   enddo ! istep
 enddo ! id_red
 !
 ! Intra-block connections, band velocities and generalized derivative
 !
 ! Degenerate groups at k: chains of consecutive bands (inside each block) with splitting
 ! < deg_thr. Pairs in the same group get no xi correction (non-Abelian derivative of the
 ! group); all pairs of different groups are corrected. Transitive by construction.
 grp(nt1)=nt1
 do i1=nt1+1,nb2
   grp(i1)=i1
   if (i1/=nbf+1.and.abs(E%E(i1,ik,i_sp)-E%E(i1-1,ik,i_sp))<deg_thr) grp(i1)=grp(i1-1)
 enddo
 do i1=nt1,nb2
   do i2=i1+1,nb2
     if ((i1<=nbf).neqv.(i2<=nbf)) cycle
     deg_stats(2)=deg_stats(2)+1._SP
     if (grp(i1)==grp(i2).and.abs(E%E(i1,ik,i_sp)-E%E(i2,ik,i_sp))>1.E-5_SP) deg_stats(1)=deg_stats(1)+1._SP
   enddo
 enddo
 !
 xiV=cZERO
 xiC=cZERO
 do ia=1,3
   do i1=nt1,nbf
     vel(ia,i1)=real(DHV(ia,i1,i1),SP)
     do i2=nt1,nbf
       w12=E%E(i1,ik,i_sp)-E%E(i2,ik,i_sp)
       if (grp(i1)/=grp(i2)) xiV(ia,i1,i2)=DHV(ia,i1,i2)/(cI*w12)
     enddo
   enddo
   do i1=nbf+1,nb2
     vel(ia,i1)=real(DHC(ia,i1,i1),SP)
     do i2=nbf+1,nb2
       w12=E%E(i1,ik,i_sp)-E%E(i2,ik,i_sp)
       if (grp(i1)/=grp(i2)) xiC(ia,i1,i2)=DHC(ia,i1,i2)/(cI*w12)
     enddo
   enddo
   do ib=1,3
     rd(ib,ia,:,:)=rd(ib,ia,:,:)+cI*matmul(xiC(ia,:,:),r_k(ib,:,:))-cI*matmul(r_k(ib,:,:),xiV(ia,:,:))
   enddo
 enddo
 !
 YAMBO_FREE(Sk)
 YAMBO_FREE(TV)
 YAMBO_FREE(TC)
 YAMBO_FREE(HV)
 YAMBO_FREE(HC)
 YAMBO_FREE(Mt)
 YAMBO_FREE(r_nb)
 YAMBO_FREE(DHV)
 YAMBO_FREE(DHC)
 !
 contains
   !
   subroutine polar_part(n,S,T)
     !
     ! Unitary polar factor T = S (S^+ S)^{-1/2} by Newton-Schulz iterations
     ! X <- X (3 - X^+ X)/2 (singular values of an overlap block are <= 1).
     ! Zero singular values (states leaving the block) give a partial isometry.
     !
     integer,     intent(in)  :: n
     complex(SP), intent(in)  :: S(n,n)
     complex(SP), intent(out) :: T(n,n)
     complex(SP) :: Id(n,n),P(n,n)
     integer     :: it,i
     Id=cZERO
     do i=1,n
       Id(i,i)=cONE
     enddo
     T=S
     do it=1,100
       P=matmul(conjg(transpose(T)),T)
       if (maxval(abs(P-Id))<100._SP*epsilon(1._SP)) exit
       T=0.5_SP*matmul(T,3._SP*Id-P)
     enddo
   end subroutine polar_part
   !
end subroutine operator_derivative
