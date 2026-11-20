!
! License-Identifier: GPL
!
! Copyright (C) 2026 The Yambo / Lumen Team
!
! Authors (see AUTHORS file for details): CA
!
#include<y_memory.h>
!
subroutine NR_Shift_Current(E,k,Xw,sc_out)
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
 ! (Sipe & Shkrebtii, PRB 61, 5337 (2000); derivation: shift_current_analytic notes).
 !
 ! Generalized derivative r^b_{cv;a}  (operator method, no band matching)
 ! =======================================================================
 ! The interband operator X^b = Q r^b P (P/Q projectors on the valence [nt1,nbf] and conduction
 ! [nbf+1,nb2] blocks of the window) is transported from k' = k +/- s dk to k with the unitary
 ! (polar) part of the overlap blocks, T_V = polar S_VV(k,k'), T_C = polar S_CC(k,k'):
 !
 !   X~^b(k') = T_C r^b_CV(k') T_V^+ ,     D^a X^b = finite difference (4-point stencil if >= 6 k)
 !
 ! This is the covariant derivative of the operator, D^a X = d_a X - i[xi^a, X], with the Berry
 ! connection restricted to the two blocks. The generalized derivative follows by removing the
 ! intra-block connections between different bands:
 !
 !   r^b_{cv;a} = (D^a X^b)_cv + i sum_{c'/=c} xi^a_cc' r^b_c'v - i sum_{v'/=v} r^b_cv' xi^a_v'v
 !
 ! The intra-block connection is obtained, consistently with the same transport and stencil,
 ! from the transported energies:  D^a H = d_a E + i xi^a_nm w_nm  =>  xi^a_nm = (D^a H)_nm/(i w_nm).
 ! Pairs with |w_nm| < deg_thr (degenerate groups) are not corrected: inside a degenerate group
 ! the non-Abelian covariant derivative is the gauge-invariant quantity.
 ! No band of k' has to be identified with a band of k: band crossings (also with valence bands
 ! below NRBands, the window starts at nt1) are handled by the polar transport of the blocks.
 ! Only quantities at the same k (energies, r, connections) are band resolved.
 ! The energies enter only through D^a H and w_nm, consistently: QP energies can be used.
 !
 ! Implemented in operator_derivative (src/dipoles, shared with SHG).
 ! Reduced -> Cartesian: d/dk_a = sum_i a(i,a)/(2 pi) d/dkappa_i.
 ! S are the ground-state overlaps DIP_S, r the covariant dipoles rotated to the BZ (dipoles_bz).
 ! Cartesian components along non-periodic directions (not sampled by the k-grid, e.g. z in a
 ! 2D slab) are dropped from r: the components of sigma with a z index are zero.
 !
 ! Output in atomic units (converted in NL_resp_output according to NRUnits).
 !
 ! Sign convention: electron charge -e (e>0), J^a(0) = 2 sigma^{abc} E^b(w)E^c(-w), i.e. the
 ! expression above (Eq. sigma_final of the shift_current_analytic notes). This is the sign of
 ! the Lumen real-time current. NOTE: yambopy (Divide_by_the_Field, order 0) returns
 ! sigma_ypy = -J_DC/[E(w)E(-w)] = -2 sigma, and Wannier-interpolation codes (Ibanez-Azpiroz et
 ! al., PRB 97, 245143) use e>0 in the Sipe-Shkrebtii formula: both have the opposite sign.
 ! sigma^{abc} is real and symmetric in (b,c); it is stored in the real part of sc_out.
 !
 use pars,           ONLY:SP,pi,cZERO
 use electrons,      ONLY:levels,n_sp_pol,spin_occ
 use DIPOLES,        ONLY:DIP_S,DIP_iR
 use D_lattice,      ONLY:DL_vol
 use frequency,      ONLY:w_samp
 use R_lattice,      ONLY:bz_samp,k_map
 use nl_resp,        ONLY:NR_bands,NR_n_freqs,NR_deg_thr,NR_deg_stats
 use smearing,       ONLY:delta_rep
 use functions,      ONLY:outer
 use LIVE_t,         ONLY:live_timing
 use parallel_m,     ONLY:PAR_IND_Xk_bz,PAR_IND_freqs,PAR_Xk_nbz
 use parallel_int,   ONLY:PP_redux_wait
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
 integer     :: i_sp,ikbz,ik,iv,ic,nbf,ia,ib,icc,nb2,nt1
 real(SP)    :: G(3,3),w_cv,pref
 real(SP),   allocatable :: delta_w(:),vel(:,:)
 complex(SP) :: X(3,3,3)
 complex(SP), allocatable :: r_k(:,:,:),rd(:,:,:,:),xiV(:,:,:),xiC(:,:,:)
 !
 sc_out=cZERO
 !
 if (any(E%nbf(1:n_sp_pol)/=E%nbm(1:n_sp_pol))) call error(' Shift current implemented only for insulators')
 if (.not.allocated(k_map%k_map_dir)) call error(' Shift current: k_map not available (overlaps are needed)')
 !
 pref=-pi*spin_occ/2._SP/real(k%nbz,SP)/DL_vol     ! sign: see the convention note above
 !
 nb2=NR_bands(2)
 nt1=min(NR_bands(1),max(lbound(DIP_S,1),lbound(DIP_iR,3)))   ! first band of the transport window
 !
 YAMBO_ALLOC(delta_w,(NR_n_freqs))
 YAMBO_ALLOC(vel,(3,nt1:nb2))
 !
 call live_timing("Shift current:",PAR_Xk_nbz*n_sp_pol)
 !
 do i_sp=1,n_sp_pol
   !
   nbf=E%nbf(i_sp)
   if (NR_bands(1)>nbf.or.NR_bands(2)<=nbf) call error(' NRBands must include both valence and conduction bands')
   !
   YAMBO_ALLOC(r_k,(3,nbf+1:nb2,nt1:nbf))
   YAMBO_ALLOC(rd, (3,3,nbf+1:nb2,nt1:nbf))     ! rd(b,a,c,v) = r^b_{cv;a}
   YAMBO_ALLOC(xiV,(3,nt1:nbf,nt1:nbf))
   YAMBO_ALLOC(xiC,(3,nbf+1:nb2,nbf+1:nb2))
   !
   do ikbz=1,k%nbz
     !
     if (.not.PAR_IND_Xk_bz%element_1D(ikbz)) cycle
     !
     ik=k%sstar(ikbz,1)
     !
     call operator_derivative(ikbz,i_sp,E,k,nt1,nbf,nb2,NR_deg_thr,r_k,rd,xiV,xiC,vel,NR_deg_stats)
     !
     do iv=NR_bands(1),nbf
       do ic=nbf+1,NR_bands(2)
         !
         w_cv=E%E(ic,ik,i_sp)-E%E(iv,ik,i_sp)
         !
         ! delta(w_cv - w), same broadening as in Xhi1
         delta_w(:)=-aimag(delta_rep(Xw%p(:),cmplx(w_cv,0._SP,kind=SP),'r',Xw%damp_type))/pi
         where(.not.PAR_IND_freqs%element_1D(:)) delta_w=0._SP      ! frequencies of this CPU
         if (all(abs(delta_w)<1.E-10_SP)) cycle
         !
         ! X(a,b,c) = r^b_cv r^c_{vc;a},  r^c_{vc;a} = conjg(r^c_{cv;a})
         do ia=1,3
           X(ia,:,:)=outer(r_k(:,ic,iv),conjg(rd(:,ia,ic,iv)))
         enddo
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
   YAMBO_FREE(rd)
   YAMBO_FREE(xiV)
   YAMBO_FREE(xiC)
   !
 enddo ! i_sp
 !
 call live_timing()
 !
 ! Sum the (k,w) contributions of all CPUs
 call PP_redux_wait(sc_out)
 !
 YAMBO_FREE(delta_w)
 YAMBO_FREE(vel)
 !
end subroutine NR_Shift_Current
