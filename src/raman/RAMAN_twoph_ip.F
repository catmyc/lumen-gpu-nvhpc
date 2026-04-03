!
! License-Identifier: GPL
!
! Copyright (C) 2000-2021 the YAMBO team
!              http://www.yambo-code.org
!
! Authors (see AUTHORS file for details): PMI
!
! 2-phonon Raman tensor at independent-particle (IP) level
! Physical review. B, 2026-02, Vol.113 (8), Article 085201
! DOI: 10.1103/ty8m-mgml
! Appendix
!
! headers
!
#include<y_memory.h>
!
! =============================================================================
! IMPLEMENTATION NOTES — READ BEFORE EDITING
! =============================================================================
!
! PHYSICAL FORMULA (Stokes EE process, all others follow by sign change):
!
!   R_{ab}(nu1,nu2,q) = 1/(Nk*sqrt(V)*sqrt(Nq)) *
!     sum_{k,cv}  d_a(cv,k) * [ M1 + M2 - M3 - M4 ] * d*_b(cv,k)
!                 / [(wL - DeltaE_cv + i*eta)(wL - ph_sum - DeltaE'_cv + i*eta)]
!     + anti-resonant
!
! where ph_sum depends on the process:
!   EE  (process 1): ph_sum = -omega_{q,jl}  - omega_{-q,il}   (emit two phonons)
!   AA  (process 0): ph_sum = +omega_{q,il}  + omega_{-q,jl}   (absorb two phonons)
!   AE  (process 2): ph_sum = +omega_{q,il}  - omega_{-q,jl}   (mixed)
!   EA  (process 2): ph_sum = -omega_{q,jl}  + omega_{-q,il}   (mixed, sum AE+EA)
!
! FOUR M-DIAGRAMS (electron/hole scattering paths):
!
!   M1 (electron-electron):
!     g1 = GKKP(il, ic, ic', k+q,   q)   electron scattered by phonon at q
!     g2 = GKKP(jl, ic, ic'', k+q, -q)   intermediate electron scattered by -q
!     M1 = sum_{c'} g1_{c,c'} * g2_{c',c''} / sqrt(2*wq_il * 2*wmq_jl)
!     Intermediate state energy: E(c', k+q) - E(v, k)
!
!   M2 (hole-hole):
!     g1 = GKKP(jl, iv', iv, k-q,   -q)  hole scattered by phonon at -q
!     g2 = GKKP(il, iv'', iv', k-q,  q)  intermediate hole scattered by q
!     M2 = sum_{v'} g1_{v',v} * g2_{v'',v'} / sqrt(2*wq_il * 2*wmq_jl)
!     Intermediate state energy: E(c, k) - E(v', k-q)
!
!   M3 (electron then hole — cross term, subtract):
!     g1 = GKKP(il, ic, ic', k+q,  q)
!     g2 = GKKP(jl, iv', iv, k-q, -q)
!     M3 = g1 * g2 / sqrt(2*wq_il * 2*wmq_jl)    (no band sum)
!
!   M4 (hole then electron — cross term, subtract):
!     g1 = GKKP(jl, ic'', ic, k, -q)   (scatter c at k by -q)
!     g2 = GKKP(il, iv, iv'', k, +q)   (scatter v at k by q)
!     M4 = g1 * g2 / sqrt(2*wq_il * 2*wmq_jl)    (no band sum)
!
! NOTE: Signs of g-elements follow EXCPH_gkkp_eval.F convention:
!   GKKP%dVc(il, ic_out, ic_in, ik_db, 1) / sqrt(2*omega_nu)
!
! DENOMINATOR STRUCTURE:
!   outer: 1/(wL - E_c(k)    + E_v(k)    + i*eta)
!   inner: 1/(wL - ph_sum - E_c''(k') + E_v(k) + i*eta)
!   (DeltaE' depends on which M-diagram and which k' is the intermediate)
!
! STATUS OF TODOs:
!   [0]  DONE — k_plus_q_table guard + band range message
!   [1]  DONE — dip_rot precomputed for all (ic,iv,ik_bz) in elph_bands
!   [2]  DONE — GKKP read for +q and -q inside q-loop; local copies dVc_q/dVc_mq
!   [3]  DONE — omega work arrays allocated
!   [4]  N/A  — absorbed into [2]; reads happen at top of q-loop
!   [5]  DONE — ik_plus_q / ik_minus_q from k_plus_q_table
!   [6]  DONE — dip_cv = dip_rot(:,ic,iv,ik_bz)
!   [7]  DONE — outer_res_w / outer_ares_w precomputed per cv pair
!   [8]  TODO — M1 electron-electron diagram
!   [9]  TODO — M2 hole-hole diagram
!   [10] TODO — M3 cross diagram (subtract)
!   [11] TODO — M4 cross diagram (subtract)
!   [12] TODO — Stokes factor per (q, mode pair)
!   [13] DONE — FREE calls for all allocations
!
! =============================================================================
!
subroutine RAMAN_twoph_ip(E,k,q,X)
 !! **RAMAN_twoph_ip - 2-Phonon IP Raman Tensor**
 !!
 !! Computes the 2-phonon Raman tensor at independent-particle level.
 !! Includes all four processes:
 !!   0: Anti-Stokes (absorb+absorb, AA)
 !!   1: Stokes (emit+emit, EE)
 !!   2: Absorb-Emit (AE) + Emit-Absorb (EA) combined
 !!
 !! Each process has 4 scattering diagrams:
 !!   M1 (electron-electron), M2 (hole-hole),
 !!   M3 (electron-hole cross), M4 (hole-electron cross)
 !!
 use pars,           ONLY:SP,cZERO,rZERO
 use units,          ONLY:HA2EV
 use electrons,      ONLY:levels,n_sp_pol
 use R_lattice,      ONLY:bz_samp
 use D_lattice,      ONLY:DL_vol
 use X_m,            ONLY:X_t
 use DIPOLES,        ONLY:DIP_v
 use ALLOC,          ONLY:ELPH_alloc
 use ELPH,           ONLY:ph_freqs_sq,elph_branches,GKKP,Q_io_map,K_io_map,elph_bands,ph_modes
 use IO_m,           ONLY:OP_RD,RD_CL,REP,DUMP
 use IO_int,         ONLY:io_control
 use EXCPH,          ONLY:k_plus_q_table
 use RAMAN,          ONLY:RAMAN_omega_grid,RAMAN_n_omega,RAMAN_broadening, &
&                          RAMAN_ph_freq_threshold,RAMAN_npol, &
&                          RAMAN_tensor_2ph_alloc, &
&                          RAMAN_tensor_2ph
 use LIVE_t,         ONLY:live_timing
 use com,            ONLY:msg
 use parallel_m,     ONLY:PP_indexes,myid,PP_indexes_reset
 use parallel_int,   ONLY:PP_redux_wait,PARALLEL_index
 !
 use y_memory_alloc
 !
 implicit none
 !
 type(levels)   :: E
 type(bz_samp)  :: k,q
 type(X_t)      :: X
 !
 ! Work Space
 !
 integer, external :: io_ELPH
 !
 ! Loop indices
 integer :: iw,il,jl,iq_bz,iq_db,ik_bz,ik_ibz,ik_db
 integer :: iv,ic,ivp,icp,i_pol_in,i_pol_out
 integer :: ik_plus_q,ik_minus_q,iq_minus,iq_minus_db
 integer :: nmodes,nk,nq,nk_ibz
 integer :: i_proc,il_idx,jl_idx
 integer :: elph_branches_save(2),ID_gkkp,io_err
 !
 ! Scalars
 real(SP) :: ph_E_q_il,ph_E_q_jl,ph_E_mq_il,ph_E_mq_jl
 real(SP) :: broading_Ha,ram_fac
 real(SP) :: inv_norm_q_il,inv_norm_q_jl,inv_norm_mq_il,inv_norm_mq_jl
 real(SP) :: dE_cv,dE_inner_EE,dE_inner_AA,dE_inner_AE
 complex(SP) :: delta_E_cv
 complex(SP) :: delta_inner_EE,delta_inner_AA,delta_inner_AE
 complex(SP) :: g_q_il,g_mq_jl       ! g-elements at q(il) and -q(jl)
 complex(SP) :: g_M1,g_M2,g_M3,g_M4
 complex(SP) :: num_EE,num_AA,num_AE  ! omega-independent numerators
 complex(SP) :: dip_cv(3),dip_cpv(3),dip_cvp(3)
 !
 type(PP_indexes) :: px
 !
 ! Omega-work arrays (precomputed denominators per omega)
 complex(SP), allocatable :: outer_res_w(:)
 complex(SP), allocatable :: outer_ares_w(:)
 complex(SP), allocatable :: inner_res_EE_w(:)
 complex(SP), allocatable :: inner_res_AA_w(:)
 complex(SP), allocatable :: inner_res_AE_w(:)
 complex(SP), allocatable :: inner_ares_EE_w(:)
 complex(SP), allocatable :: inner_ares_AA_w(:)
 complex(SP), allocatable :: inner_ares_AE_w(:)
 !
 ! Precomputed rotated dipoles [TODO 1]
 complex(SP), allocatable :: dip_rot(:,:,:,:)   ! (3, b:b, b:b, nk_bz)
 !
 ! Local GKKP copies for +q and -q at the current BZ q-point [TODO 2]
 complex(SP), allocatable :: dVc_q(:,:,:,:,:)   ! GKKP%dVc copy at +q
 complex(SP), allocatable :: dVc_mq(:,:,:,:,:)  ! GKKP%dVc copy at -q
 !
 call section('=','2-phonon IP Raman')
 !
 nk     = k%nbz
 nq     = q%nbz
 nk_ibz = k%nibz
 nmodes = elph_branches(2) - elph_branches(1) + 1
 !
 call msg('sr','Number of k-points (BZ)   :',nk)
 call msg('sr','Number of q-points (BZ)   :',nq)
 call msg('sr','Number of phonon modes    :',nmodes)
 call msg('sr','Number of omega_L points  :',RAMAN_n_omega)
 call msg('sr','Expected scaling: O(Nq * Nmodes^2 * Nk * Nbands^2 * Nomega)')
 !
 broading_Ha = RAMAN_broadening / 2.0_SP
 ram_fac = 1.0_SP / real(nk,SP) / sqrt(DL_vol) / sqrt(real(nq,SP))
 !
 ! ==========================================================================
 ! [0] DONE — PREREQUISITE: k_plus_q_table guard
 ! ==========================================================================
 ! The 2-phonon computation requires k+q BZ mapping for all (k,q) pairs.
 ! This table is built by the BSE scattering setup (EXCPH machinery).
 ! If it is not available, return immediately.
 !
 ! FUTURE: build this table independently without requiring BSE+EXCPH setup.
 ! ==========================================================================
 !
 if (.not.allocated(k_plus_q_table)) then
   call warning('[RAMAN] k+q table not available. 2-phonon Raman requires BSE scattering setup.')
   call warning('[RAMAN] Run with BSE scattering first (BSEmod=scattering).')
   return
 endif
 !
 call msg('sr','Raman band range (elph_bands) :',elph_bands)
 !
 ! ==========================================================================
 ! [1] DONE — PRECOMPUTE SYMMETRY-ROTATED DIPOLES
 ! ==========================================================================
 ! dip_rot(:, ic, iv, ik_bz) = <iv,k_bz|v|ic,k_bz> (rotated from IBZ)
 ! Only valid entries (ic=conduction, iv=valence) are filled.
 ! This avoids calling DIPOLE_rotate millions of times inside the hot loop.
 ! ==========================================================================
 !
 YAMBO_ALLOC(dip_rot,(3,elph_bands(1):elph_bands(2),elph_bands(1):elph_bands(2),nk))
 dip_rot = cZERO
 call live_timing('Raman 2ph dipole precomp',nk)
 do ik_bz=1,nk
   ik_ibz = k%sstar(ik_bz,1)
   do ic=elph_bands(1),elph_bands(2)
     if (E%f(ic,ik_ibz,1) > 0.5_SP) cycle   ! skip valence
     do iv=elph_bands(1),elph_bands(2)
       if (E%f(iv,ik_ibz,1) < 0.5_SP) cycle  ! skip conduction
       call DIPOLE_rotate(ic,iv,ik_bz,1,'DIP_v',k,dip_rot(:,ic,iv,ik_bz))
     enddo
   enddo
   call live_timing(steps=1)
 enddo
 call live_timing()
 !
 ! ==========================================================================
 ! [2] DONE — ALLOCATE LOCAL GKKP COPIES
 ! ==========================================================================
 ! For 2-phonon at BZ q-point iq_bz we need GKKP%dVc at both +q and -q.
 ! Since GKKP is a single module variable, we copy it into local arrays
 ! after each read.  Shape matches GKKP%dVc:
 !   (ph_modes, elph_bands(1):elph_bands(2), elph_bands(1):elph_bands(2),
 !    nk_ibz, n_sp_pol)
 ! The actual reads happen at the top of the iq_bz loop below (Option A).
 ! ==========================================================================
 !
 YAMBO_ALLOC(dVc_q, (ph_modes,elph_bands(1):elph_bands(2),elph_bands(1):elph_bands(2),nk_ibz,n_sp_pol))
 YAMBO_ALLOC(dVc_mq,(ph_modes,elph_bands(1):elph_bands(2),elph_bands(1):elph_bands(2),nk_ibz,n_sp_pol))
 dVc_q  = cZERO
 dVc_mq = cZERO
 !
 ! ==========================================================================
 ! [3] DONE — ALLOCATE OMEGA WORK ARRAYS
 ! ==========================================================================
 !
 YAMBO_ALLOC(outer_res_w,    (RAMAN_n_omega))
 YAMBO_ALLOC(outer_ares_w,   (RAMAN_n_omega))
 YAMBO_ALLOC(inner_res_EE_w, (RAMAN_n_omega))
 YAMBO_ALLOC(inner_ares_EE_w,(RAMAN_n_omega))
 YAMBO_ALLOC(inner_res_AA_w, (RAMAN_n_omega))
 YAMBO_ALLOC(inner_ares_AA_w,(RAMAN_n_omega))
 YAMBO_ALLOC(inner_res_AE_w, (RAMAN_n_omega))
 YAMBO_ALLOC(inner_ares_AE_w,(RAMAN_n_omega))
 !
 ! Allocate output tensor: (3 processes, nq, nmodes, nmodes, npol, npol)
 call RAMAN_tensor_2ph_alloc(nq,nmodes)
 !
 ! ===================================
 ! Parallelization over mode pairs
 ! ===================================
 !
 ! Flatten (il, jl) pair into a single index i_proc:
 !   i_proc = (il_idx-1)*nmodes + jl_idx,  range [1, nmodes^2]
 ! Unpacking:
 !   il_idx = (i_proc-1)/nmodes + 1
 !   jl_idx = mod(i_proc-1, nmodes) + 1
 !   il = elph_branches(1) + il_idx - 1
 !   jl = elph_branches(1) + jl_idx - 1
 !
 call PP_indexes_reset(px)
 call PARALLEL_index(px,uplim=(/nmodes*nmodes/),low_range=(/1/))
 !
 call live_timing('Raman 2ph IP',px%n_of_elements(myid+1)*nq)
 !
 ! ===================================
 ! Main loop: mode pairs -> q -> k -> bands -> omega
 ! ===================================
 !
 do i_proc=1,nmodes*nmodes
   !
   if (.not.px%element_1D(i_proc)) cycle
   !
   il_idx = (i_proc-1) / nmodes + 1
   jl_idx = mod(i_proc-1, nmodes) + 1
   il = elph_branches(1) + il_idx - 1
   jl = elph_branches(1) + jl_idx - 1
   !
   do iq_bz=1,nq
     !
     iq_db = Q_io_map(iq_bz)
     !
     call find_minus_q(q,iq_bz,iq_minus)
     iq_minus_db = Q_io_map(iq_minus)
     !
     ph_E_q_il  = sqrt(abs(ph_freqs_sq(iq_db,      il)))
     ph_E_q_jl  = sqrt(abs(ph_freqs_sq(iq_db,      jl)))
     ph_E_mq_il = sqrt(abs(ph_freqs_sq(iq_minus_db,il)))
     ph_E_mq_jl = sqrt(abs(ph_freqs_sq(iq_minus_db,jl)))
     !
     ! Skip if both phonons are acoustic (below threshold)
     if (ph_E_q_il  < RAMAN_ph_freq_threshold .and. &
&        ph_E_mq_jl < RAMAN_ph_freq_threshold) cycle
     if (ph_E_q_jl  < RAMAN_ph_freq_threshold .and. &
&        ph_E_mq_il < RAMAN_ph_freq_threshold) cycle
     !
     ! Normalisation factors for the g-elements: 1/sqrt(2*omega_nu)
     inv_norm_q_il  = 1.0_SP / sqrt(2.0_SP * ph_E_q_il)
     inv_norm_q_jl  = 1.0_SP / sqrt(2.0_SP * ph_E_q_jl)
     inv_norm_mq_il = 1.0_SP / sqrt(2.0_SP * ph_E_mq_il)
     inv_norm_mq_jl = 1.0_SP / sqrt(2.0_SP * ph_E_mq_jl)
     !
     ! -------------------------------------------------------------------
     ! [2] DONE — READ GKKP FOR THIS Q-POINT PAIR
     ! -------------------------------------------------------------------
     ! Option A: read on every (mode-pair, q) iteration.
     ! The reads are independent per MPI rank, so no synchronization needed.
     !
     ! Read GKKP at +q
     !
     elph_branches_save = elph_branches
     call io_control(ACTION=OP_RD,COM=REP,MODE=DUMP,SEC=(/1/),ID=ID_gkkp)
     io_err = io_ELPH(ID_gkkp,'gkkp_expanded')
     if (io_err/=0) call error('[RAMAN] Error reading gkkp_expanded header (+q)')
     elph_branches = elph_branches_save
     !
     call io_control(ACTION=RD_CL,SEC=(/iq_db+1/),ID=ID_gkkp)
     io_err = io_ELPH(ID_gkkp,'gkkp_expanded')
     if (io_err/=0) call error('[RAMAN] Error reading gkkp_expanded fragment for +q')
     !
     dVc_q = GKKP%dVc
     !
     ! Read GKKP at -q (or reuse +q if q is self-inverse, e.g. Gamma or zone boundary)
     !
     if (iq_minus /= iq_bz) then
       !
       elph_branches_save = elph_branches
       call io_control(ACTION=OP_RD,COM=REP,MODE=DUMP,SEC=(/1/),ID=ID_gkkp)
       io_err = io_ELPH(ID_gkkp,'gkkp_expanded')
       if (io_err/=0) call error('[RAMAN] Error reading gkkp_expanded header (-q)')
       elph_branches = elph_branches_save
       !
       call io_control(ACTION=RD_CL,SEC=(/iq_minus_db+1/),ID=ID_gkkp)
       io_err = io_ELPH(ID_gkkp,'gkkp_expanded')
       if (io_err/=0) call error('[RAMAN] Error reading gkkp_expanded fragment for -q')
       !
       dVc_mq = GKKP%dVc
       !
     else
       dVc_mq = dVc_q   ! q == -q (Gamma or zone-boundary point)
     endif
     !
     do ik_bz=1,nk
       !
       ik_ibz = k%sstar(ik_bz,1)
       ik_db  = K_io_map(ik_bz)
       !
       ! [5] DONE — K±Q lookup from the pre-built scattering table
       ik_plus_q  = k_plus_q_table(ik_bz, iq_bz)    ! BZ index of k+q
       ik_minus_q = k_plus_q_table(ik_bz, iq_minus)  ! BZ index of k-q
       !
       do ic=elph_bands(1),elph_bands(2)
         if (E%f(ic,ik_ibz,1) > 0.5_SP) cycle  ! must be conduction (empty)
         !
         do iv=elph_bands(1),elph_bands(2)
           if (E%f(iv,ik_ibz,1) < 0.5_SP) cycle  ! must be valence (occupied)
           !
           ! Outer (initial) cv pair energies and dipoles
           !
           ! [6] DONE — use precomputed rotated dipoles
           dip_cv = dip_rot(:, ic, iv, ik_bz)
           !
           dE_cv      = E%E(ic,ik_ibz,1) - E%E(iv,ik_ibz,1)
           delta_E_cv = cmplx(dE_cv,-broading_Ha,SP)
           !
           ! [7] DONE — precompute outer denominators for all omega
           do iw=1,RAMAN_n_omega
             outer_res_w(iw)  = 1.0_SP / (RAMAN_omega_grid(iw) - delta_E_cv)
             outer_ares_w(iw) = 1.0_SP / (RAMAN_omega_grid(iw) + delta_E_cv)
           enddo
           !
           ! ===========================================================
           ! TODO [8] — M1: ELECTRON-ELECTRON DIAGRAM
           ! ===========================================================
           !
           ! Loop over intermediate conduction band icp at k+q:
           !
           !   do icp=elph_bands(1),elph_bands(2)
           !     if (E%f(icp,k%sstar(ik_plus_q,1),1) > 0.5_SP) cycle
           !
           !     ! g-elements: phonon il at q scatters ic->icp at k+q,
           !     !             phonon jl at -q scatters icp back at k+q
           !     g_q_il  = dVc_q(il,  icp, ic, K_io_map(ik_plus_q), 1) * inv_norm_q_il
           !     g_mq_jl = dVc_mq(jl, icp, ic, K_io_map(ik_plus_q), 1) * inv_norm_mq_jl
           !     g_M1 = g_q_il * g_mq_jl
           !
           !     ! Intermediate state energy at k+q (same for all processes):
           !     dE_inner_EE = E%E(icp, k%sstar(ik_plus_q,1), 1) - E%E(iv, ik_ibz, 1)
           !     dE_inner_AA = dE_inner_EE
           !     dE_inner_AE = dE_inner_EE
           !     delta_inner_EE = cmplx(dE_inner_EE, -broading_Ha, SP)
           !     delta_inner_AA = delta_inner_EE
           !     delta_inner_AE = delta_inner_EE
           !
           !     ! Inner denominators for EE, AA, AE (ph_sum has opposite signs):
           !     !  EE: inner = wL - (-wmq_jl - wq_il) - dE
           !     !  AA: inner = wL - (+wq_il + wmq_jl) - dE   [= wL - EE_ph_sum - dE]
           !     !  AE: inner = wL - (+wq_il - wmq_jl) - dE
           !     do iw=1,RAMAN_n_omega
           !       inner_res_EE_w(iw)  = 1.0_SP / (RAMAN_omega_grid(iw) &
           !&                              + ph_E_mq_jl + ph_E_q_il - delta_inner_EE)
           !       inner_ares_EE_w(iw) = 1.0_SP / (RAMAN_omega_grid(iw) &
           !&                              - ph_E_mq_jl - ph_E_q_il + delta_inner_EE)
           !       inner_res_AA_w(iw)  = 1.0_SP / (RAMAN_omega_grid(iw) &
           !&                              - ph_E_q_il  - ph_E_mq_jl - delta_inner_AA)
           !       inner_ares_AA_w(iw) = 1.0_SP / (RAMAN_omega_grid(iw) &
           !&                              + ph_E_q_il  + ph_E_mq_jl + delta_inner_AA)
           !       inner_res_AE_w(iw)  = 1.0_SP / (RAMAN_omega_grid(iw) &
           !&                              - ph_E_q_il  + ph_E_mq_jl - delta_inner_AE)
           !       inner_ares_AE_w(iw) = 1.0_SP / (RAMAN_omega_grid(iw) &
           !&                              + ph_E_q_il  - ph_E_mq_jl + delta_inner_AE)
           !     enddo
           !
           !     dipole for intermediate state (same outer cv pair):
           !     dip_cpv = dip_rot(:, icp, iv, ik_bz)   ! note: k, not k+q (c' has been folded back)
           !
           !     do i_pol_in=1,RAMAN_npol
           !       do i_pol_out=1,RAMAN_npol
           !         num_EE = dip_cv(i_pol_in)  * conjg(g_M1) * conjg(dip_cpv(i_pol_out))
           !         num_AA = conjg(dip_cv(i_pol_in)) * g_M1  * dip_cpv(i_pol_out)
           !         num_AE = num_EE  ! same prefactor for AE
           !         do iw=1,RAMAN_n_omega
           !           ! EE (process 1)
           !           RAMAN_tensor_2ph(1,iq_bz,il_idx,jl_idx,i_pol_in,i_pol_out) = &
           !&            RAMAN_tensor_2ph(1,iq_bz,il_idx,jl_idx,i_pol_in,i_pol_out) &
           !&            + num_EE * outer_res_w(iw) * inner_res_EE_w(iw)             &
           !&            + conjg(num_EE) * outer_ares_w(iw) * inner_ares_EE_w(iw)
           !           ! AA (process 0)
           !           RAMAN_tensor_2ph(0,iq_bz,il_idx,jl_idx,i_pol_in,i_pol_out) = &
           !&            RAMAN_tensor_2ph(0,iq_bz,il_idx,jl_idx,i_pol_in,i_pol_out) &
           !&            + num_AA * outer_res_w(iw) * inner_res_AA_w(iw)             &
           !&            + conjg(num_AA) * outer_ares_w(iw) * inner_ares_AA_w(iw)
           !           ! AE (process 2)
           !           RAMAN_tensor_2ph(2,iq_bz,il_idx,jl_idx,i_pol_in,i_pol_out) = &
           !&            RAMAN_tensor_2ph(2,iq_bz,il_idx,jl_idx,i_pol_in,i_pol_out) &
           !&            + num_AE * outer_res_w(iw) * inner_res_AE_w(iw)             &
           !&            + conjg(num_AE) * outer_ares_w(iw) * inner_ares_AE_w(iw)
           !         enddo
           !       enddo
           !     enddo
           !
           !   enddo ! icp
           !
           ! ===========================================================
           ! TODO [9] — M2: HOLE-HOLE DIAGRAM
           ! ===========================================================
           !
           ! Loop over intermediate valence band ivp at k-q:
           !
           !   do ivp=elph_bands(1),elph_bands(2)
           !     if (E%f(ivp,k%sstar(ik_minus_q,1),1) < 0.5_SP) cycle
           !
           !     ! phonon jl at -q scatters iv->ivp at k-q,
           !     ! phonon il at q scatters ivp->iv'' at k-q
           !     g_mq_jl = dVc_mq(jl, ivp, iv,  K_io_map(ik_minus_q), 1) * inv_norm_mq_jl
           !     g_q_il  = dVc_q(il,  iv,  ivp,  K_io_map(ik_bz),     1) * inv_norm_q_il
           !     g_M2 = g_mq_jl * g_q_il
           !
           !     ! Intermediate state energy at k-q:
           !     dE_inner_EE = E%E(ic, ik_ibz, 1) - E%E(ivp, k%sstar(ik_minus_q,1), 1)
           !     ...  (same denominator building as M1 but using dE_inner for k-q hole)
           !
           !     ! NOTE: M2 is added (+) to the tensor.
           !     ...
           !   enddo ! ivp
           !
           ! ===========================================================
           ! TODO [10] — M3: ELECTRON-HOLE CROSS DIAGRAM (subtract)
           ! ===========================================================
           !
           ! No intermediate band sum. ic and iv are the same initial/final bands.
           !
           !   g_q_il  = dVc_q(il,  ic, ic, K_io_map(ik_plus_q), 1) * inv_norm_q_il
           !   g_mq_jl = dVc_mq(jl, iv, iv, K_io_map(ik_bz),    1) * inv_norm_mq_jl
           !   g_M3 = g_q_il * g_mq_jl
           !
           ! Inner denominator same cv transition:
           !   delta_inner = delta_E_cv  (no change in state)
           !
           ! NOTE: M3 is subtracted (-) from the tensor.
           !
           ! ===========================================================
           ! TODO [11] — M4: HOLE-ELECTRON CROSS DIAGRAM (subtract)
           ! ===========================================================
           !
           ! No intermediate band sum. ic and iv are the same initial/final bands.
           !
           !   g_mq_jl = dVc_mq(jl, ic, ic, K_io_map(ik_bz),       1) * inv_norm_mq_jl
           !   g_q_il  = dVc_q(il,  iv, iv, K_io_map(ik_minus_q),   1) * inv_norm_q_il
           !   g_M4 = g_mq_jl * g_q_il
           !
           ! NOTE: M4 is subtracted (-) from the tensor.
           !
         enddo ! iv
       enddo ! ic
       !
     enddo ! ik_bz
     !
     ! ===========================================================
     ! TODO [12] — STOKES FACTOR (apply once per (q, mode pair))
     ! ===========================================================
     !
     ! After the k-loop, apply the scattered-photon phase space factor
     ! and the global prefactor ram_fac for each process:
     !
     !   do iw=1,RAMAN_n_omega
     !     ! EE: scattered photon energy = wL + wq_jl + wmq_il (blue-shifted)
     !     RAMAN_tensor_2ph(1,iq_bz,il_idx,jl_idx,:,:) = &
     !&      RAMAN_tensor_2ph(1,iq_bz,il_idx,jl_idx,:,:) &
     !&      * sqrt(abs(RAMAN_omega_grid(iw) + ph_E_q_jl + ph_E_mq_il) &
     !&            / RAMAN_omega_grid(iw)) * ram_fac
     !     ! AA: scattered photon energy = wL - wq_il - wmq_jl (red-shifted)
     !     RAMAN_tensor_2ph(0,iq_bz,il_idx,jl_idx,:,:) = &
     !&      RAMAN_tensor_2ph(0,iq_bz,il_idx,jl_idx,:,:) &
     !&      * sqrt(abs(RAMAN_omega_grid(iw) - ph_E_q_il - ph_E_mq_jl) &
     !&            / RAMAN_omega_grid(iw)) * ram_fac
     !     ! AE: scattered photon energy = wL - wq_il + wmq_jl
     !     RAMAN_tensor_2ph(2,iq_bz,il_idx,jl_idx,:,:) = &
     !&      RAMAN_tensor_2ph(2,iq_bz,il_idx,jl_idx,:,:) &
     !&      * sqrt(abs(RAMAN_omega_grid(iw) - ph_E_q_il + ph_E_mq_jl) &
     !&            / RAMAN_omega_grid(iw)) * ram_fac
     !   enddo
     !
     call live_timing(steps=1)
     !
   enddo ! iq_bz
   !
 enddo ! mode pair (i_proc)
 !
 ! ===================================
 ! Reduce and cleanup
 ! ===================================
 !
 call PP_redux_wait(RAMAN_tensor_2ph)
 call live_timing()
 call PP_indexes_reset(px)
 !
 ! [13] DONE — FREE ALL ALLOCATIONS
 !
 YAMBO_FREE(dip_rot)
 YAMBO_FREE(dVc_q)
 YAMBO_FREE(dVc_mq)
 YAMBO_FREE(outer_res_w)
 YAMBO_FREE(outer_ares_w)
 YAMBO_FREE(inner_res_EE_w)
 YAMBO_FREE(inner_ares_EE_w)
 YAMBO_FREE(inner_res_AA_w)
 YAMBO_FREE(inner_ares_AA_w)
 YAMBO_FREE(inner_res_AE_w)
 YAMBO_FREE(inner_ares_AE_w)
 !
contains
 !
 ! -------------------------------------------------------------------
 ! find_minus_q: find the BZ index of the -q point
 ! Returns iq_m such that q%ptbz(iq,:) + q%ptbz(iq_m,:) = 0 (mod G)
 ! Falls back to iq itself (valid for Gamma: -0 = 0)
 ! -------------------------------------------------------------------
 !
 subroutine find_minus_q(q,iq,iq_m)
   use vec_operate, ONLY:rlu_v_is_zero,c2a
   implicit none
   type(bz_samp), intent(in)  :: q
   integer,       intent(in)  :: iq
   integer,       intent(out) :: iq_m
   !
   integer  :: jq
   real(SP) :: v_diff(3)
   !
   iq_m = iq   ! default: Gamma is its own inverse
   do jq=1,q%nbz
     v_diff = q%ptbz(iq,:) + q%ptbz(jq,:)
     call c2a(v_in=v_diff,mode='ki2a')
     if (rlu_v_is_zero(v_diff)) then
       iq_m = jq
       return
     endif
   enddo
   !
 end subroutine find_minus_q
 !
end subroutine RAMAN_twoph_ip
