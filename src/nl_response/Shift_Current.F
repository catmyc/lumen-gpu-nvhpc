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
 ! Reduced -> Cartesian: d/dk_a = sum_i a(i,a)/(2 pi) d/dkappa_i.
 ! S are the ground-state overlaps DIP_S, r the covariant dipoles rotated to the BZ (NR_dipoles_bz).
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
 use pars,           ONLY:SP,pi,cZERO,cONE,cI
 use electrons,      ONLY:levels,n_sp_pol,spin_occ
 use DIPOLES,        ONLY:DIP_S,DIP_iR
 use D_lattice,      ONLY:DL_vol,a
 use frequency,      ONLY:w_samp
 use R_lattice,      ONLY:bz_samp,k_map
 use vec_operate,    ONLY:k_periodic_idx
 use nl_resp,        ONLY:NR_bands,NR_n_freqs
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
 real(SP), parameter :: deg_thr=1.E-5_SP   ! Ha, degeneracy threshold
 integer     :: i_sp,ikbz,ik,id_red,isg,is,idx(3),iv,ic,nbf,ia,ib,icc,ikn,ikn_ibz,nb1,nb2,istep,nt1,i1,i2
 integer     :: max_step(3)
 real(SP)    :: fac,G(3,3),w_cv,pref,wstep(2,3),w12
 real(SP),   allocatable :: delta_w(:)
 complex(SP) :: X(3,3,3)
 complex(SP), allocatable :: Sk(:,:),r_nb(:,:,:),TV(:,:),TC(:,:),HV(:,:),HC(:,:),Mt(:,:)
 complex(SP), allocatable :: r_k(:,:,:),rd(:,:,:,:),DHV(:,:,:),DHC(:,:,:),xiV(:,:),xiC(:,:)
 !
 sc_out=cZERO
 !
 if (any(E%nbf(1:n_sp_pol)/=E%nbm(1:n_sp_pol))) call error(' Shift current implemented only for insulators')
 if (.not.allocated(k_map%k_map_dir)) call error(' Shift current: k_map not available (overlaps are needed)')
 !
 pref=-pi*spin_occ/2._SP/real(k%nbz,SP)/DL_vol     ! sign: see the convention note above
 !
 nb1=NR_bands(1)
 nb2=NR_bands(2)
 nt1=min(nb1,max(lbound(DIP_S,1),lbound(DIP_iR,3)))   ! first band of the transport window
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
 YAMBO_ALLOC(Sk,(nt1:nb2,nt1:nb2))
 !
 call live_timing("Shift current:",PAR_Xk_nbz*n_sp_pol)
 !
 do i_sp=1,n_sp_pol
   !
   nbf=E%nbf(i_sp)
   if (NR_bands(1)>nbf.or.NR_bands(2)<=nbf) call error(' NRBands must include both valence and conduction bands')
   !
   YAMBO_ALLOC(r_k, (3,nbf+1:nb2,nt1:nbf))
   YAMBO_ALLOC(r_nb,(3,nbf+1:nb2,nt1:nbf))
   YAMBO_ALLOC(rd,  (3,3,nbf+1:nb2,nt1:nbf))     ! rd(b,a,c,v) = r^b_{cv;a}
   YAMBO_ALLOC(DHV, (3,nt1:nbf,nt1:nbf))
   YAMBO_ALLOC(DHC, (3,nbf+1:nb2,nbf+1:nb2))
   YAMBO_ALLOC(TV,  (nt1:nbf,nt1:nbf))
   YAMBO_ALLOC(TC,  (nbf+1:nb2,nbf+1:nb2))
   YAMBO_ALLOC(HV,  (nt1:nbf,nt1:nbf))
   YAMBO_ALLOC(HC,  (nbf+1:nb2,nbf+1:nb2))
   YAMBO_ALLOC(Mt,  (nbf+1:nb2,nt1:nbf))
   YAMBO_ALLOC(xiV, (nt1:nbf,nt1:nbf))
   YAMBO_ALLOC(xiC, (nbf+1:nb2,nbf+1:nb2))
   !
   do ikbz=1,k%nbz
     !
     if (.not.PAR_IND_Xk_bz%element_1D(ikbz)) cycle
     !
     ik=k%sstar(ikbz,1)
     !
     ! Dipoles r_cv at k (valence from nt1: needed by the intra-block correction)
     !
     call NR_dipoles_bz(ikbz,i_sp,nt1,nbf,nb2,k,r_k)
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
           call NR_dipoles_bz(ikn,i_sp,nt1,nbf,nb2,k,r_nb)
           !
           ! S(k,k+n dk) = DIP_S(:,:,i+3(n-1),k);  S(k,k-n dk) = S(k-n dk,k)^+
           if (isg==1) then
             Sk=DIP_S(nt1:nb2,nt1:nb2,id_red+(istep-1)*3,ikbz,i_sp)
           else
             Sk=conjg(transpose(DIP_S(nt1:nb2,nt1:nb2,id_red+(istep-1)*3,ikn,i_sp)))
           endif
           !
           ! Polar part of the valence and conduction blocks (no band matching)
           call NR_polar(nbf-nt1+1,Sk(nt1:nbf,nt1:nbf),TV)
           call NR_polar(nb2-nbf,Sk(nbf+1:nb2,nbf+1:nb2),TC)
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
     ! Remove the intra-block connections between different bands
     !   r^b_{cv;a} = (D^a X^b)_cv + i sum_c' xi^a_cc' r^b_c'v - i sum_v' r^b_cv' xi^a_v'v
     !   xi^a_nm = (D^a H)_nm / (i w_nm),  |w_nm| > deg_thr
     !
     do ia=1,3
       xiV=cZERO
       xiC=cZERO
       do i1=nt1,nbf
         do i2=nt1,nbf
           w12=E%E(i1,ik,i_sp)-E%E(i2,ik,i_sp)
           if (abs(w12)>deg_thr) xiV(i1,i2)=DHV(ia,i1,i2)/(cI*w12)
         enddo
       enddo
       do i1=nbf+1,nb2
         do i2=nbf+1,nb2
           w12=E%E(i1,ik,i_sp)-E%E(i2,ik,i_sp)
           if (abs(w12)>deg_thr) xiC(i1,i2)=DHC(ia,i1,i2)/(cI*w12)
         enddo
       enddo
       do ib=1,3
         rd(ib,ia,:,:)=rd(ib,ia,:,:)+cI*matmul(xiC,r_k(ib,:,:))-cI*matmul(r_k(ib,:,:),xiV)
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
   YAMBO_FREE(r_nb)
   YAMBO_FREE(rd)
   YAMBO_FREE(DHV)
   YAMBO_FREE(DHC)
   YAMBO_FREE(TV)
   YAMBO_FREE(TC)
   YAMBO_FREE(HV)
   YAMBO_FREE(HC)
   YAMBO_FREE(Mt)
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
 YAMBO_FREE(Sk)
 !
 contains
   !
   subroutine NR_polar(n,S,T)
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
       if (maxval(abs(P-Id))<1.E-12_SP) exit
       T=0.5_SP*matmul(T,3._SP*Id-P)
     enddo
   end subroutine NR_polar
   !
end subroutine Shift_Current
