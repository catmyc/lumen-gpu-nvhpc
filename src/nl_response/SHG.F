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
 !   D1_jl = w - w_jl + i eta,  D2_jl = 2w - w_jl + i eta,  S_bc = symmetrization in (b,c)
 !
 ! Ingredients, all from the ground-state overlaps DIP_S (finite differences in k):
 !   r_jl      : NR_r_overlaps (group-dual covariant differences, all band pairs)
 !   r_{lj;a}  : dipoles at k+-dk parallel-transported back to k, central difference
 !   Delta_j   : central differences of the band energies
 ! Bands at k+-dk are followed by maximum overlap and transported with the unitary part of
 ! the overlaps (NR_band_transport), so that crossings on coarse grids are handled.
 ! Broadening (NRDmType, as in Xhi1), through the smearing module with resonant ordering 'r':
 !   1/(W - w0)    ->  delta_rep    (W,w0,'r',damp_type)  [1/Z or gauss_pole(Z)]
 !   1/(W - w0)^2  -> -delta_rep_der(W,w0,'r',damp_type)  [d/dRe(W) of the above]
 ! so that the intraband terms remain the k-derivative of the broadened first-order
 ! density matrix. D2 = 2w - w_lj + i eta (W = 2 Re(Xw%p) + i Im(Xw%p)) has the SAME width eta:
 ! this is the constant-dephasing model of the real-time code (every coherence decays with
 ! the same rate), not the adiabatic switching e^{eta t} of each field (which gives 2 eta).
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
 use functions,      ONLY:outer,band_groups
 use parallel_m,     ONLY:PAR_IND_Xk_bz,PAR_IND_freqs,PAR_Xk_nbz
 use parallel_int,   ONLY:PP_redux_wait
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
 integer     :: i_sp,ikbz,ik,id_red,is,isg,idx(3),ik_nb(3,2),b1,b2,nb,nbf,nt1
 integer     :: l,ia,ib,ic,iw,iv,icn
 integer,  allocatable :: blo(:),bhi(:),pm_nb(:,:,:)
 real(SP)    :: fac,pref
 real(SP),    allocatable :: f(:),en(:),vel(:,:),fmat(:,:),dv(:,:,:)
 complex(SP), allocatable :: r_k(:,:,:),r_nb(:,:,:,:,:),rd(:,:,:,:),rc(:,:,:),wmat(:,:)
 complex(SP), allocatable :: P1(:,:),dP1(:,:),P2(:,:),Am(:,:,:),B(:,:,:,:),Sk(:,:),Mt(:,:)
 complex(SP), allocatable :: Tm_nb(:,:,:,:),Dm(:,:)
 complex(SP) :: wc,w0,dvel(3),Pg,dPg,Ph,dPh,g(3),h(3),gd(3,3),hd(3,3),T(3,3,3)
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
 nt1=min(b1,lbound(DIP_S,1))   ! r and transport built on the whole valence manifold [nt1,nbf]
 pref=-spin_occ/real(k%nbz,SP)/DL_vol
 !
 YAMBO_ALLOC(blo,(nt1:b2))
 YAMBO_ALLOC(bhi,(nt1:b2))
 YAMBO_ALLOC(f,(b1:b2))
 YAMBO_ALLOC(en,(b1:b2))
 YAMBO_ALLOC(vel,(3,b1:b2))
 YAMBO_ALLOC(r_k,(3,nt1:b2,nt1:b2))
 YAMBO_ALLOC(rc,(b1:b2,b1:b2,3))
 YAMBO_ALLOC(r_nb,(3,nt1:b2,nt1:b2,3,2))
 YAMBO_ALLOC(rd,(b1:b2,b1:b2,3,3))     ! rd(l,j,b,a) = r^b_{lj;a}
 YAMBO_ALLOC(wmat,(b1:b2,b1:b2))       ! wmat(l,j) = w_lj
 YAMBO_ALLOC(fmat,(b1:b2,b1:b2))       ! fmat(l,j) = f_j - f_l = f_jl
 YAMBO_ALLOC(dv,(b1:b2,b1:b2,3))       ! dv(l,j,a)  = Delta^a_lj
 YAMBO_ALLOC(Tm_nb,(nt1:b2,nt1:b2,3,2))
 YAMBO_ALLOC(Dm,(nt1:b2,nt1:b2))
 YAMBO_ALLOC(pm_nb,(nt1:b2,3,2))
 YAMBO_ALLOC(Mt,(b1:b2,b1:b2))
 YAMBO_ALLOC(P1,(b1:b2,b1:b2))
 YAMBO_ALLOC(dP1,(b1:b2,b1:b2))
 YAMBO_ALLOC(P2,(b1:b2,b1:b2))
 YAMBO_ALLOC(Am,(b1:b2,b1:b2,3))
 YAMBO_ALLOC(B,(b1:b2,b1:b2,3,3))      ! B(l,j,b,c) = B^{bc}_lj
 YAMBO_ALLOC(Sk,(nt1:b2,nt1:b2))
 !
 call live_timing("SHG (Berry polarization):",PAR_Xk_nbz*n_sp_pol)
 !
 do i_sp=1,n_sp_pol
   !
   nbf=E%nbf(i_sp)
   if (b1>nbf.or.b2<=nbf) call error(' NRBands must include both valence and conduction bands')
   f=0._SP
   f(b1:nbf)=1._SP
   fmat=spread(f,1,nb)-spread(f,2,nb)
   !
   do ikbz=1,k%nbz
     !
     if (.not.PAR_IND_Xk_bz%element_1D(ikbz)) cycle
     !
     ik=k%sstar(ikbz,1)
     en(:)=E%E(b1:b2,ik,i_sp)
     call band_groups(E%E(nt1:b2,ik,i_sp),deg_thr,nt1,blo,bhi)
     !
     ! r at k and at the neighbours; transport k <- k+s; band velocities of the matched bands
     !
     call NR_r_overlaps(ikbz,i_sp,E,k,nt1,b2,r_k)
     do ia=1,3
       rc(:,:,ia)=r_k(ia,b1:b2,b1:b2)   ! contiguous copy of the NRBands block: rc(:,:,a) = r^a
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
         call NR_r_overlaps(ik_nb(id_red,is),i_sp,E,k,nt1,b2,r_nb(:,:,:,id_red,is))
         if (isg==1) then
           Sk=DIP_S(nt1:b2,nt1:b2,id_red,ikbz,i_sp)                               ! S(k,k+dk)
         else
           Sk=conjg(transpose(DIP_S(nt1:b2,nt1:b2,id_red,ik_nb(id_red,is),i_sp))) ! S(k,k-dk)
         endif
         call NR_band_transport(nt1,b2,nbf,Sk,blo,bhi,pm_nb(:,id_red,is),Tm_nb(:,:,id_red,is),Dm)
         do ia=1,3
           vel(ia,:)=vel(ia,:)+real(isg,SP)*fac*a(id_red,ia)* &
&                    E%E(pm_nb(b1:b2,id_red,is),k%sstar(ik_nb(id_red,is),1),i_sp)
         enddo
       enddo
     enddo
     !
     wmat=cmplx(spread(en,2,nb)-spread(en,1,nb),0._SP,kind=SP)
     do ia=1,3
       dv(:,:,ia)=spread(vel(ia,:),2,nb)-spread(vel(ia,:),1,nb)
     enddo
     !
     ! Generalized derivative r^b_{lj;a}: transport r(k+s) back to k,
     !   r^b_{lj;a} ~ sum_{s,i} s fac_i a(i,a) [ T r^b(k+s) T^+ ]_lj
     ! with T the unitary transport between matched degenerate groups (NR_band_transport).
     !
     rd=cZERO
     do id_red=1,3
       if (k_map%max_kdir(id_red)==1) cycle
       fac=real(k_map%max_kdir(id_red),SP)/(4._SP*pi*real(k_map%step,SP))
       do is=1,2
         isg=3-2*is
         do ib=1,3
           Mt=matmul(matmul(Tm_nb(b1:b2,:,id_red,is),r_nb(ib,:,:,id_red,is)),conjg(transpose(Tm_nb(b1:b2,:,id_red,is))))
           do ia=1,3
             rd(:,:,ib,ia)=rd(:,:,ib,ia)+real(isg,SP)*fac*a(id_red,ia)*Mt
           enddo
         enddo
       enddo
     enddo
     !
     do iw=1,Xw%n_freqs
       !
       if (.not.PAR_IND_freqs%element_1D(iw)) cycle
       !
       wc=Xw%p(iw)              ! w + i eta
       P1 = delta_rep    (wc,      wmat,'r',Xw%damp_type)   ! 1/D1_lj
       dP1=-delta_rep_der(wc,      wmat,'r',Xw%damp_type)   ! 1/D1_lj^2
       P2 = delta_rep    (cmplx(2._SP*real(wc),aimag(wc),kind=SP),wmat,'r',Xw%damp_type)   ! 1/D2_lj, width eta
       !
       ! rho2_lj(2w) = B^{bc}_lj/D2_lj (e=hbar=1, unit fields)
       ! Am^b_xy = r^b_xy f_yx / D1_xy appears in both three-band terms
       do ib=1,3
         Am(:,:,ib)=rc(:,:,ib)*fmat*P1
       enddo
       do ib=1,3
         do ic=1,3
           ! interband part: sum_m [ r^c_lm A^b_mj - A^b_lm r^c_mj ] = [r^c, A^b]_lj
           ! intraband part: i f_jl [ r^b_{lj;c}/D1_lj + r^b_lj Delta^c_lj/D1_lj^2 ]
           B(:,:,ib,ic)=matmul(rc(:,:,ic),Am(:,:,ib))-matmul(Am(:,:,ib),rc(:,:,ic)) &
&                      +cI*fmat*( rd(:,:,ib,ic)*P1 + rc(:,:,ib)*dv(:,:,ic)*dP1 )
         enddo
       enddo
       !
       ! (1) interband polarization of the second-order coherences: sum_{j/=l} r^a_jl rho2_lj
       !
       do ia=1,3
         do ib=1,3
           do ic=1,3
             T(ia,ib,ic)=sum(transpose(rc(:,:,ia))*B(:,:,ib,ic)*P2)
           enddo
         enddo
       enddo
       !
       ! (2) second-order Berry phase of the occupied manifold: - Im sum rho1* rho1_{;a} at 2w
       !
       do iv=b1,nbf
         do icn=nbf+1,b2
           w0=wmat(icn,iv)
           Pg = delta_rep    (wc, w0,'r',Xw%damp_type)   ! 1/(w - w_cv + i eta)
           dPg=-delta_rep_der(wc, w0,'r',Xw%damp_type)   ! 1/(w - w_cv + i eta)^2
           Ph = delta_rep    (wc,-w0,'r',Xw%damp_type)   ! 1/(w + w_cv + i eta)
           dPh=-delta_rep_der(wc,-w0,'r',Xw%damp_type)   ! 1/(w + w_cv + i eta)^2
           dvel=dv(icn,iv,:)                             ! Delta^a_cv
           g = rc(icn,iv,:)*Pg                           ! g^b_cv
           h =-rc(iv,icn,:)*Ph                           ! h^b_vc
           gd= transpose(rd(icn,iv,:,:))*Pg + outer(dvel,rc(icn,iv,:))*dPg   ! gd(a,b) = (g^b_cv)_{;a}
           hd=-transpose(rd(iv,icn,:,:))*Ph + outer(dvel,rc(iv,icn,:))*dPh   ! hd(a,b) = (h^b_vc)_{;a}
           do ia=1,3
             ! T(a,b,c) -= [ h^b (g^c)_{;a} - g^c (h^b)_{;a} ] / 2i
             T(ia,:,:)=T(ia,:,:)-(outer(h,gd(ia,:))-outer(hd(ia,:),g))/(2._SP*cI)
           enddo
         enddo
       enddo
       !
       ! symmetrize in (b,c) and accumulate
       do ia=1,3
         chi_out(iw,ia,:,:)=chi_out(iw,ia,:,:)+pref*0.5_SP*(T(ia,:,:)+transpose(T(ia,:,:)))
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
 ! Sum the (k,w) contributions of all CPUs
 call PP_redux_wait(chi_out)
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
 YAMBO_FREE(Tm_nb)
 YAMBO_FREE(Dm)
 YAMBO_FREE(pm_nb)
 YAMBO_FREE(Mt)
 YAMBO_FREE(wmat)
 YAMBO_FREE(fmat)
 YAMBO_FREE(dv)
 !
end subroutine SHG
