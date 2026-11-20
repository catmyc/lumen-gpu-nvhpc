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
 ! Ingredients (operator method, no band matching; operator_derivative in src/dipoles, shared with Shift_Current):
 !   r_cv      : covariant dipoles DIP_iR rotated to the BZ (dipoles_bz)
 !   r_vv',r_cc': intra-block connections xi_nm = (D^a H)_nm/(i w_nm), with D^a H the derivative
 !               of the energies transported with the polar part of the overlap blocks
 !   r_{cv;a}  : covariant derivative of the transported interband operator T_C r_CV(k') T_V^+
 !               minus the intra-block connections (only the cv/vc pairs enter, through f_jl)
 !   Delta_n   : d_a E_n = Re (D^a H)_nn
 ! 4-point stencil if >= 6 k-points along a direction. Cartesian components along non-periodic
 ! directions are dropped (dipoles_bz): in a 2D slab the components with a z index are zero.
 ! (Previous version: bands followed by maximum overlap, NR_band_transport / NR_r_overlaps,
 !  2-point stencil. It broke the D3h symmetry of MoS2 with SOC by up to 40%.)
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
 use pars,           ONLY:SP,cI,cZERO
 use electrons,      ONLY:levels,n_sp_pol,spin_occ
 use DIPOLES,        ONLY:DIP_S,DIP_iR
 use D_lattice,      ONLY:DL_vol
 use frequency,      ONLY:w_samp
 use R_lattice,      ONLY:bz_samp,k_map
 use nl_resp,        ONLY:NR_bands,NR_n_freqs,NR_deg_thr,NR_deg_stats
 use LIVE_t,         ONLY:live_timing
 use smearing,       ONLY:delta_rep,delta_rep_der
 use functions,      ONLY:outer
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
 integer     :: i_sp,ikbz,ik,b1,b2,nb,nbf,nt1
 integer     :: ia,ib,ic,iw,iv,icn
 real(SP)    :: pref
 real(SP),    allocatable :: f(:),en(:),vel(:,:),fmat(:,:),dv(:,:,:)
 complex(SP), allocatable :: r_k(:,:,:),rdcv(:,:,:,:),xiV(:,:,:),xiC(:,:,:)
 complex(SP), allocatable :: rd(:,:,:,:),rc(:,:,:),wmat(:,:)
 complex(SP), allocatable :: P1(:,:),dP1(:,:),P2(:,:),Am(:,:,:),B(:,:,:,:)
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
 nt1=min(b1,max(lbound(DIP_S,1),lbound(DIP_iR,3)))   ! first band of the transport window
 pref=-spin_occ/real(k%nbz,SP)/DL_vol
 !
 YAMBO_ALLOC(f,(b1:b2))
 YAMBO_ALLOC(en,(b1:b2))
 YAMBO_ALLOC(vel,(3,nt1:b2))
 YAMBO_ALLOC(rc,(b1:b2,b1:b2,3))
 YAMBO_ALLOC(rd,(b1:b2,b1:b2,3,3))     ! rd(l,j,b,a) = r^b_{lj;a}  (cv and vc pairs only)
 YAMBO_ALLOC(wmat,(b1:b2,b1:b2))       ! wmat(l,j) = w_lj
 YAMBO_ALLOC(fmat,(b1:b2,b1:b2))       ! fmat(l,j) = f_j - f_l = f_jl
 YAMBO_ALLOC(dv,(b1:b2,b1:b2,3))       ! dv(l,j,a)  = Delta^a_lj
 YAMBO_ALLOC(P1,(b1:b2,b1:b2))
 YAMBO_ALLOC(dP1,(b1:b2,b1:b2))
 YAMBO_ALLOC(P2,(b1:b2,b1:b2))
 YAMBO_ALLOC(Am,(b1:b2,b1:b2,3))
 YAMBO_ALLOC(B,(b1:b2,b1:b2,3,3))      ! B(l,j,b,c) = B^{bc}_lj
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
   YAMBO_ALLOC(r_k, (3,nbf+1:b2,nt1:nbf))
   YAMBO_ALLOC(rdcv,(3,3,nbf+1:b2,nt1:nbf))
   YAMBO_ALLOC(xiV, (3,nt1:nbf,nt1:nbf))
   YAMBO_ALLOC(xiC, (3,nbf+1:b2,nbf+1:b2))
   !
   do ikbz=1,k%nbz
     !
     if (.not.PAR_IND_Xk_bz%element_1D(ikbz)) cycle
     !
     ik=k%sstar(ikbz,1)
     en(:)=E%E(b1:b2,ik,i_sp)
     !
     ! r_cv, r^b_{cv;a}, intra-block r (= xi) and band velocities at k (operator method)
     !
     call operator_derivative(ikbz,i_sp,E,k,nt1,nbf,b2,NR_deg_thr,r_k,rdcv,xiV,xiC,vel,NR_deg_stats)
     !
     ! Full position matrix on the NRBands window: rc(l,j,a) = r^a_lj (zero on the diagonal
     ! and inside degenerate groups)
     rc=cZERO
     rd=cZERO
     do ia=1,3
       rc(nbf+1:b2,b1:nbf,ia)=r_k(ia,:,b1:nbf)
       rc(b1:nbf,nbf+1:b2,ia)=conjg(transpose(r_k(ia,:,b1:nbf)))
       rc(b1:nbf,b1:nbf,ia)  =xiV(ia,b1:nbf,b1:nbf)
       rc(nbf+1:b2,nbf+1:b2,ia)=xiC(ia,:,:)
       do ib=1,3
         rd(nbf+1:b2,b1:nbf,ib,ia)=rdcv(ib,ia,:,b1:nbf)                       ! r^b_{cv;a}
         rd(b1:nbf,nbf+1:b2,ib,ia)=conjg(transpose(rdcv(ib,ia,:,b1:nbf)))     ! r^b_{vc;a} = conjg(r^b_{cv;a})
       enddo
     enddo
     !
     wmat=cmplx(spread(en,2,nb)-spread(en,1,nb),0._SP,kind=SP)
     do ia=1,3
       dv(:,:,ia)=spread(vel(ia,b1:b2),2,nb)-spread(vel(ia,b1:b2),1,nb)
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
   !
   YAMBO_FREE(r_k)
   YAMBO_FREE(rdcv)
   YAMBO_FREE(xiV)
   YAMBO_FREE(xiC)
   !
 enddo ! i_sp
 !
 call live_timing()
 !
 ! Sum the (k,w) contributions of all CPUs
 call PP_redux_wait(chi_out)
 !
 YAMBO_FREE(f)
 YAMBO_FREE(en)
 YAMBO_FREE(vel)
 YAMBO_FREE(rc)
 YAMBO_FREE(rd)
 YAMBO_FREE(P1)
 YAMBO_FREE(dP1)
 YAMBO_FREE(P2)
 YAMBO_FREE(Am)
 YAMBO_FREE(B)
 YAMBO_FREE(wmat)
 YAMBO_FREE(fmat)
 YAMBO_FREE(dv)
 !
end subroutine SHG
