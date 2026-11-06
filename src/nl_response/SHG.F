!
! License-Identifier: GPL
!
! Copyright (C) 2026 The Lumen Team
!
! Authors (see AUTHORS file for details): CA
!
#include<y_memory.h>
!
subroutine SHG(E,k,Xw,chi_out)
 !
 ! Second-harmonic susceptibility chi^{abc}(-2w;w,w) from the second-order expansion of the
 ! Berry-phase polarization (independent particles / QP energies, cold insulator).
 ! See shift_current_analytic notes, Sec. 8:
 !
 !   P2^a = -e f Int[dk] { sum_{j/=l} r^a_jl rho2_lj - Im sum_{cv} rho1*_cv (rho1_cv)_{;a} }
 !
 !   chi^{abc} = -(e^3 f/hbar^2) Int[dk] S_bc { sum_{j/=l} r^a_jl B^{bc}_lj / D2_lj
 !                 - 1/(2i) sum_{cv} [ h^b_vc (g^c_cv)_{;a} - g^c_cv (h^b_vc)_{;a} ] }
 !
 !   B^{bc}_lj = sum_m [ r^c_lm r^b_mj f_jm/D1_mj - r^b_lm r^c_mj f_ml/D1_lm ]
 !             + i f_jl [ r^b_{lj;c}/D1_lj + r^b_lj Delta^c_lj/D1_lj^2 ]
 !   g^c_cv = r^c_cv/(w - w_cv + i eta),  h^b_vc = -r^b_vc/(w + w_cv + i eta)
 !   D1_jl = w - w_jl + i eta,  D2_jl = 2w - w_jl + 2i eta,  S_bc = symmetrization in (b,c)
 !
 ! Ingredients, all from the ground-state overlaps DIP_S (finite differences in k):
 !   r_jl      : NR_r_overlaps (group-dual covariant differences, all band pairs)
 !   r_{lj;a}  : dipoles at k+-dk parallel-transported back to k with S, central difference
 !   Delta_j   : central differences of the band energies
 ! Broadening (NRDmType, as in Xhi1), through the smearing module with resonant ordering 'r':
 !   1/(W - w0)    ->  delta_rep    (W,w0,'r',damp_type)  [1/Z or gauss_pole(Z)]
 !   1/(W - w0)^2  -> -delta_rep_der(W,w0,'r',damp_type)  [d/dRe(W) of the above]
 ! so that the intraband terms remain the k-derivative of the broadened first-order
 ! density matrix. D2 = 2w - w_lj + 2i eta (W = 2 Xw%p) has width 2 eta.
 !
 ! Output: chi^{abc}(-2w;w,w) in atomic units (P = chi E E);  1 a.u. = 24.438 pm/V (SI).
 !
 use pars,           ONLY:SP,pi,cI,cZERO
 use electrons,      ONLY:levels,n_sp_pol,spin_occ
 use DIPOLES,        ONLY:DIP_S
 use D_lattice,      ONLY:DL_vol,a
 use frequency,      ONLY:w_samp
 use R_lattice,      ONLY:bz_samp,k_map
 use vec_operate,    ONLY:k_periodic_idx
 use nl_resp,        ONLY:NR_bands,NR_n_freqs
 use LIVE_t,         ONLY:live_timing
 use smearing,       ONLY:delta_rep,delta_rep_der
 use y_memory_alloc
 !
 implicit none
 !
 type(levels),   intent(in)  :: E
 type(bz_samp),  intent(in)  :: k
 type(w_samp),   intent(in)  :: Xw
 complex(SP),    intent(out) :: chi_out(NR_n_freqs,3,3,3)
 !
 ! Work Space
 !
 real(SP), parameter :: deg_thr=1.E-5_SP
 integer     :: i_sp,ikbz,ik,id_red,is,isg,idx(3),ik_nb(3,2),b1,b2,nb,nbf
 integer     :: l,j,lp,jp,ia,ib,ic,iw,iv,icn
 integer,  allocatable :: blo(:),bhi(:)
 real(SP)    :: fac,pref,wcv
 real(SP),    allocatable :: f(:),en(:),vel(:,:)
 complex(SP), allocatable :: r_k(:,:,:),r_nb(:,:,:,:,:),rd(:,:,:,:),rc(:,:,:)
 complex(SP), allocatable :: P1(:,:),dP1(:,:),P2(:,:),Am(:,:,:),B(:,:,:,:),Sk(:,:)
 complex(SP) :: wc,w0,acc,Pg,dPg,Ph,dPh,g(3),h(3),gd(3,3),hd(3,3),T(3,3,3)
 !
 chi_out=cZERO
 !
 if (any(E%nbf(1:n_sp_pol)/=E%nbm(1:n_sp_pol))) call error(' SHG implemented only for insulators')
 if (.not.allocated(k_map%k_map_dir)) call error(' SHG: k_map not available (overlaps are needed)')
 if (trim(Xw%damp_type)/="Lorentzian".and.trim(Xw%damp_type)/="Gaussian") &
&  call error(' SHG: damping type must be Lorentzian or Gaussian')
 !
 b1=NR_bands(1)
 b2=NR_bands(2)
 nb=b2-b1+1
 pref=-spin_occ/real(k%nbz,SP)/DL_vol
 !
 YAMBO_ALLOC(blo,(b1:b2))
 YAMBO_ALLOC(bhi,(b1:b2))
 YAMBO_ALLOC(f,(b1:b2))
 YAMBO_ALLOC(en,(b1:b2))
 YAMBO_ALLOC(vel,(3,b1:b2))
 YAMBO_ALLOC(r_k,(3,b1:b2,b1:b2))
 YAMBO_ALLOC(rc,(b1:b2,b1:b2,3))
 YAMBO_ALLOC(r_nb,(3,b1:b2,b1:b2,3,2))
 YAMBO_ALLOC(rd,(3,3,b1:b2,b1:b2))     ! rd(a,b,l,j) = r^b_{lj;a}
 YAMBO_ALLOC(P1,(b1:b2,b1:b2))
 YAMBO_ALLOC(dP1,(b1:b2,b1:b2))
 YAMBO_ALLOC(P2,(b1:b2,b1:b2))
 YAMBO_ALLOC(Am,(b1:b2,b1:b2,3))
 YAMBO_ALLOC(B,(3,3,b1:b2,b1:b2))
 YAMBO_ALLOC(Sk,(b1:b2,b1:b2))
 !
 call live_timing("SHG (Berry polarization):",k%nbz*n_sp_pol)
 !
 do i_sp=1,n_sp_pol
   !
   nbf=E%nbf(i_sp)
   if (b1>nbf.or.b2<=nbf) call error(' NRBands must include both valence and conduction bands')
   f=0._SP
   f(b1:nbf)=1._SP
   !
   do ikbz=1,k%nbz
     !
     ik=k%sstar(ikbz,1)
     en(:)=E%E(b1:b2,ik,i_sp)
     call NR_band_groups(en,nb,deg_thr,blo,bhi)
     blo=blo+b1-1
     bhi=bhi+b1-1
     !
     ! r at k and at the 6 neighbours; band velocities
     !
     call NR_r_overlaps(ikbz,i_sp,E,k,r_k)
     do ia=1,3
       rc(:,:,ia)=r_k(ia,:,:)       ! contiguous copy for matmul
     enddo
     vel=0._SP
     do id_red=1,3
       if (k_map%max_kdir(id_red)==1) cycle
       fac=real(k_map%max_kdir(id_red),SP)/(4._SP*pi*real(k_map%step,SP))
       do is=1,2
         isg=3-2*is
         idx=k_map%k_map_inv(ikbz,:)
         idx(id_red)=idx(id_red)+isg*k_map%step
         idx=k_periodic_idx(idx,k_map)
         ik_nb(id_red,is)=k_map%k_map_dir(idx(1),idx(2),idx(3))
         call NR_r_overlaps(ik_nb(id_red,is),i_sp,E,k,r_nb(:,:,:,id_red,is))
         do ia=1,3
           vel(ia,:)=vel(ia,:)+real(isg,SP)*fac*a(id_red,ia)*E%E(b1:b2,k%sstar(ik_nb(id_red,is),1),i_sp)
         enddo
       enddo
     enddo
     !
     ! Generalized derivative r^b_{lj;a}: transport r(k+s) back to k with the overlaps
     !
     rd=cZERO
     do id_red=1,3
       if (k_map%max_kdir(id_red)==1) cycle
       fac=real(k_map%max_kdir(id_red),SP)/(4._SP*pi*real(k_map%step,SP))
       do is=1,2
         isg=3-2*is
         if (isg==1) then
           Sk=DIP_S(b1:b2,b1:b2,id_red,ikbz,i_sp)                                 ! S(k,k+dk)
         else
           Sk=conjg(transpose(DIP_S(b1:b2,b1:b2,id_red,ik_nb(id_red,is),i_sp)))   ! S(k,k-dk)
         endif
         do j=b1,b2
           do l=b1,b2
             do ib=1,3
               acc=cZERO
               do lp=blo(l),bhi(l)
                 do jp=blo(j),bhi(j)
                   acc=acc+Sk(l,lp)*r_nb(ib,lp,jp,id_red,is)*conjg(Sk(j,jp))
                 enddo
               enddo
               do ia=1,3
                 rd(ia,ib,l,j)=rd(ia,ib,l,j)+real(isg,SP)*fac*a(id_red,ia)*acc
               enddo
             enddo
           enddo
         enddo
       enddo
     enddo
     !
     do iw=1,Xw%n_freqs
       !
       wc=Xw%p(iw)              ! w + i eta
       do j=b1,b2
         do l=b1,b2
           w0=cmplx(en(l)-en(j),0._SP,kind=SP)
           P1(l,j) = delta_rep    (wc,      w0,'r',Xw%damp_type)   ! 1/D1_lj
           dP1(l,j)=-delta_rep_der(wc,      w0,'r',Xw%damp_type)   ! 1/D1_lj^2
           P2(l,j) = delta_rep    (2._SP*wc,w0,'r',Xw%damp_type)   ! 1/D2_lj
         enddo
       enddo
       !
       ! rho2_lj(2w) = B^{bc}_lj/D2_lj (e=hbar=1, unit fields)
       ! Am^b_xy = r^b_xy f_yx / D1_xy appears in both three-band terms
       do ib=1,3
         do j=b1,b2
           do l=b1,b2
             Am(l,j,ib)=rc(l,j,ib)*(f(j)-f(l))*P1(l,j)
           enddo
         enddo
       enddo
       do ib=1,3
         do ic=1,3
           B(ib,ic,:,:)=matmul(rc(:,:,ic),Am(:,:,ib))-matmul(Am(:,:,ib),rc(:,:,ic))
           do j=b1,b2
             do l=b1,b2
               B(ib,ic,l,j)=B(ib,ic,l,j)+cI*(f(j)-f(l))*( rd(ic,ib,l,j)*P1(l,j) + &
&                           rc(l,j,ib)*(vel(ic,l)-vel(ic,j))*dP1(l,j) )
             enddo
           enddo
         enddo
       enddo
       !
       ! (1) interband polarization of the second-order coherences: sum_{j/=l} r^a_jl rho2_lj
       !
       T=cZERO
       do ia=1,3
         do ib=1,3
           do ic=1,3
             acc=cZERO
             do j=b1,b2
               do l=b1,b2
                 acc=acc+rc(j,l,ia)*B(ib,ic,l,j)*P2(l,j)
               enddo
             enddo
             T(ia,ib,ic)=acc
           enddo
         enddo
       enddo
       !
       ! (2) second-order Berry phase of the occupied manifold: - Im sum rho1* rho1_{;a} at 2w
       !
       do iv=b1,nbf
         do icn=nbf+1,b2
           wcv=en(icn)-en(iv)
           w0=cmplx(wcv,0._SP,kind=SP)
           Pg = delta_rep    (wc, w0,'r',Xw%damp_type)   ! 1/(w - w_cv + i eta)
           dPg=-delta_rep_der(wc, w0,'r',Xw%damp_type)   ! 1/(w - w_cv + i eta)^2
           Ph = delta_rep    (wc,-w0,'r',Xw%damp_type)   ! 1/(w + w_cv + i eta)
           dPh=-delta_rep_der(wc,-w0,'r',Xw%damp_type)   ! 1/(w + w_cv + i eta)^2
           do ib=1,3
             g(ib)= rc(icn,iv,ib)*Pg
             h(ib)=-rc(iv,icn,ib)*Ph
             do ia=1,3
               gd(ia,ib)= rd(ia,ib,icn,iv)*Pg+rc(icn,iv,ib)*(vel(ia,icn)-vel(ia,iv))*dPg
               hd(ia,ib)=-rd(ia,ib,iv,icn)*Ph+rc(iv,icn,ib)*(vel(ia,icn)-vel(ia,iv))*dPh
             enddo
           enddo
           do ia=1,3
             do ib=1,3
               do ic=1,3
                 T(ia,ib,ic)=T(ia,ib,ic)-(h(ib)*gd(ia,ic)-g(ic)*hd(ia,ib))/(2._SP*cI)
               enddo
             enddo
           enddo
         enddo
       enddo
       !
       ! symmetrize in (b,c) and accumulate
       do ia=1,3
         do ib=1,3
           do ic=1,3
             chi_out(iw,ia,ib,ic)=chi_out(iw,ia,ib,ic)+pref*0.5_SP*(T(ia,ib,ic)+T(ia,ic,ib))
           enddo
         enddo
       enddo
       !
     enddo ! iw
     !
     call live_timing(steps=1)
     !
   enddo ! ikbz
 enddo ! i_sp
 !
 call live_timing()
 !
 YAMBO_FREE(blo)
 YAMBO_FREE(bhi)
 YAMBO_FREE(f)
 YAMBO_FREE(en)
 YAMBO_FREE(vel)
 YAMBO_FREE(r_k)
 YAMBO_FREE(rc)
 YAMBO_FREE(r_nb)
 YAMBO_FREE(rd)
 YAMBO_FREE(P1)
 YAMBO_FREE(dP1)
 YAMBO_FREE(P2)
 YAMBO_FREE(Am)
 YAMBO_FREE(B)
 YAMBO_FREE(Sk)
 !
end subroutine SHG
