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
! IMPLEMENTATION NOTES
! =============================================================================
!
! PHYSICAL FORMULA (Stokes EE process):
!
!   R_{ab}(nu1,nu2,q,wL) = 1/(Nk*sqrt(V)*sqrt(Nq)) *
!     sum_{k,cv}  d_a(cv,k) * [ M1 + M2 - M3 - M4 ] * d*_b(cv,k)
!                 / [(wL - DeltaE_cv + i*eta)(wL - ph_sum - DeltaE'_cv + i*eta)]
!     + anti-resonant (complex conjugate, outer/inner ares denominators)
!
! PROCESSES (ph_sum definition):
!   EE (emit phonon il@q AND jl@-q): ph_sum = -wq_jl - wmq_il
!     inner_res_EE: 1/(wL + wq_jl + wmq_il - dE_inner + i*eta)
!   AA (absorb il@q AND jl@-q):       ph_sum = +wq_il + wmq_jl
!     inner_res_AA: 1/(wL - wq_il - wmq_jl - dE_inner + i*eta)
!   AE (absorb il@q, emit jl@-q):     ph_sum = +wq_il - wmq_jl
!     inner_res_AE: 1/(wL - wq_il + wmq_jl - dE_inner + i*eta)
!
! Anti-resonant denominators have opposite sign of phonon energies AND
! opposite sign of ieta (i.e., delta_inner replaced by conjg(delta_inner)).
!
! FOUR M-DIAGRAMS:
!
!   M1 (electron-electron, ADD):
!     sum_{c'} g1 * g2 / (norm_q_il * norm_mq_jl)
!     g1 = dVc_q( il, icp, ic,  K_io_map(ik_bz),     1)  [ic(k)  -> icp(k+q) via il,q]
!     g2 = dVc_mq(jl, ic,  icp, K_io_map(ik_plus_q), 1)  [icp(k+q) -> ic(k) via jl,-q]
!     Intermediate: E(icp, k+q) - E(iv, k)
!
!   M2 (hole-hole, ADD):
!     sum_{v'} g1 * g2 / (norm_mq_jl * norm_q_il)
!     g1 = dVc_mq(jl, ivp, iv,  K_io_map(ik_bz),      1) [iv(k)   -> ivp(k-q) via jl,-q]
!     g2 = dVc_q( il, iv,  ivp, K_io_map(ik_minus_q), 1) [ivp(k-q)-> iv(k)  via il,q]
!     Intermediate: E(ic, k) - E(ivp, k-q)
!
!   M3 (electron-hole cross, SUBTRACT):
!     g1 = dVc_q( il, ic, ic, K_io_map(ik_plus_q), 1)    [ic(k+q)->ic(k) via il,q  (diagonal)]
!     g2 = dVc_mq(jl, iv, iv, K_io_map(ik_bz),    1)     [iv(k)  ->iv(k-q) via jl,-q (diag.)]
!     Intermediate: E(ic, k+q) - E(iv, k)
!
!   M4 (hole-electron cross, SUBTRACT):
!     g1 = dVc_mq(jl, ic, ic, K_io_map(ik_bz),      1)   [ic(k)->ic(k-q) via jl,-q (diagonal)]
!     g2 = dVc_q( il, iv, iv, K_io_map(ik_minus_q), 1)   [iv(k-q)->iv(k) via il,q (diagonal)]
!     Intermediate: E(ic, k) - E(iv, k-q)
!
! STOKES FACTOR (applied after k-loop per (iq_bz, il_idx, jl_idx, iw)):
!   EE: sqrt(|wL - wq_jl - wmq_il| / wL) * ram_fac   (scattered photon red-shifted)
!   AA: sqrt(|wL + wq_il + wmq_jl| / wL) * ram_fac   (scattered photon blue-shifted)
!   AE: sqrt(|wL - wq_il + wmq_jl| / wL) * ram_fac   (mixed)
!
! RAMAN_tensor_2ph(iw, proc, iq_bz, il_idx, jl_idx, pol_in, pol_out)
!   proc=1: EE, proc=2: AA, proc=3: AE
!
! =============================================================================
!
subroutine RAMAN_twoph_ip(E,k,q,X)
 !! **RAMAN_twoph_ip - 2-Phonon IP Raman Tensor**
 !!
 !! Computes the 2-phonon Raman tensor (omega_L resolved) at independent-particle
 !! level for three processes:
 !!   1: Stokes EE (emit both phonons)
 !!   2: anti-Stokes AA (absorb both phonons)
 !!   3: Mixed AE (absorb il@q, emit jl@-q)
 !! Each process uses four scattering diagrams M1-M4.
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
 real(SP) :: broading_Ha,ram_fac,stokes_fac
 real(SP) :: inv_norm_q_il,inv_norm_q_jl,inv_norm_mq_il,inv_norm_mq_jl
 real(SP) :: dE_cv,dE_inner
 complex(SP) :: delta_E_cv,delta_inner
 complex(SP) :: g1,g2
 complex(SP) :: g_M1,g_M2,g_M3,g_M4
 complex(SP) :: num,ares
 complex(SP) :: dip_cv(3)
 !
 type(PP_indexes) :: px
 !
 ! Omega-work arrays (precomputed denominators for all omega at once)
 complex(SP), allocatable :: outer_res_w(:)
 complex(SP), allocatable :: outer_ares_w(:)
 complex(SP), allocatable :: inner_res_EE_w(:)
 complex(SP), allocatable :: inner_res_AA_w(:)
 complex(SP), allocatable :: inner_res_AE_w(:)
 complex(SP), allocatable :: inner_ares_EE_w(:)
 complex(SP), allocatable :: inner_ares_AA_w(:)
 complex(SP), allocatable :: inner_ares_AE_w(:)
 !
 ! Precomputed rotated dipoles: dip_rot(3, b:b, b:b, nk_bz)
 complex(SP), allocatable :: dip_rot(:,:,:,:)
 !
 ! Local GKKP copies for +q and -q
 complex(SP), allocatable :: dVc_q(:,:,:,:,:)
 complex(SP), allocatable :: dVc_mq(:,:,:,:,:)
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
 !
 broading_Ha = RAMAN_broadening / 2.0_SP
 ram_fac     = 1.0_SP / real(nk,SP) / sqrt(DL_vol) / sqrt(real(nq,SP))
 !
 ! ==========================================================================
 ! [0] PREREQUISITE: k_plus_q_table guard
 ! ==========================================================================
 !
 if (.not.allocated(k_plus_q_table)) then
   call warning('[RAMAN] k+q table not available. 2-phonon Raman requires BSE scattering setup.')
   !TOCHECK does it exist?
   !call warning('[RAMAN] Run with BSE scattering first (BSEmod=scattering).')
   return
 endif
 !
 call msg('sr','Raman band range (elph_bands) :',elph_bands)
 !
 ! ==========================================================================
 ! [1] PRECOMPUTE SYMMETRY-ROTATED DIPOLES
 ! ==========================================================================
 !
 YAMBO_ALLOC(dip_rot,(3,elph_bands(1):elph_bands(2),elph_bands(1):elph_bands(2),nk))
 dip_rot = cZERO
 call live_timing('Raman 2ph dipole precomp',nk)
 do ik_bz=1,nk
   ik_ibz = k%sstar(ik_bz,1)
   do ic=elph_bands(1),elph_bands(2)
     if (E%f(ic,ik_ibz,1) > 0.5_SP) cycle
     do iv=elph_bands(1),elph_bands(2)
       if (E%f(iv,ik_ibz,1) < 0.5_SP) cycle
       call DIPOLE_rotate(ic,iv,ik_bz,1,'DIP_v',k,dip_rot(:,ic,iv,ik_bz))
     enddo
   enddo
   call live_timing(steps=1)
 enddo
 call live_timing()
 !
 ! ==========================================================================
 ! [2] ALLOCATE LOCAL GKKP COPIES
 ! ==========================================================================
 ! Shape matches GKKP%dVc after io_ELPH read:
 !   (ph_modes, elph_bands(1):elph_bands(2), elph_bands(1):elph_bands(2), nk_ibz, n_sp_pol)
 ! Reads happen at the top of the iq_bz loop.
 ! ==========================================================================
 !
 YAMBO_ALLOC(dVc_q, (ph_modes,elph_bands(1):elph_bands(2),elph_bands(1):elph_bands(2),nk_ibz,n_sp_pol))
 YAMBO_ALLOC(dVc_mq,(ph_modes,elph_bands(1):elph_bands(2),elph_bands(1):elph_bands(2),nk_ibz,n_sp_pol))
 dVc_q  = cZERO
 dVc_mq = cZERO
 !
 ! ==========================================================================
 ! [3] ALLOCATE OMEGA WORK ARRAYS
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
 ! Allocate output tensor: (n_omega, 3_procs, nq, nmodes, nmodes, npol, npol)
 call RAMAN_tensor_2ph_alloc(RAMAN_n_omega,nq,nmodes)
 !
 ! ===================================
 ! Parallelization over mode pairs
 ! ===================================
 !
 ! Flatten (il_idx, jl_idx) into i_proc = (il_idx-1)*nmodes + jl_idx
 ! Unpacking: il_idx=(i_proc-1)/nmodes+1, jl_idx=mod(i_proc-1,nmodes)+1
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
     call find_minus_q(q,iq_bz,iq_minus)
     iq_minus_db = Q_io_map(iq_minus)
     !
     ! Phonon energies for this q-point
     ph_E_q_il  = sqrt(abs(ph_freqs_sq(iq_db,      il)))
     ph_E_q_jl  = sqrt(abs(ph_freqs_sq(iq_db,      jl)))
     ph_E_mq_il = sqrt(abs(ph_freqs_sq(iq_minus_db,il)))
     ph_E_mq_jl = sqrt(abs(ph_freqs_sq(iq_minus_db,jl)))
     !
     ! Skip if acoustic modes dominate (below threshold)
     if (ph_E_q_il  < RAMAN_ph_freq_threshold .and. &
&        ph_E_mq_jl < RAMAN_ph_freq_threshold) cycle
     if (ph_E_q_jl  < RAMAN_ph_freq_threshold .and. &
&        ph_E_mq_il < RAMAN_ph_freq_threshold) cycle
     !
     ! 1/sqrt(2*omega_nu) normalisation factors
     inv_norm_q_il  = 1.0_SP / sqrt(2.0_SP * ph_E_q_il)
     inv_norm_q_jl  = 1.0_SP / sqrt(2.0_SP * ph_E_q_jl)
     inv_norm_mq_il = 1.0_SP / sqrt(2.0_SP * ph_E_mq_il)
     inv_norm_mq_jl = 1.0_SP / sqrt(2.0_SP * ph_E_mq_jl)
     !
     ! -------------------------------------------------------------------
     ! [2] READ GKKP FOR THIS Q-POINT PAIR (Option A: per q inside loop)
     ! -------------------------------------------------------------------
     !
     ! Read GKKP at +q
     elph_branches_save = elph_branches
     call io_control(ACTION=OP_RD,COM=REP,MODE=DUMP,SEC=(/1/),ID=ID_gkkp)
     io_err = io_ELPH(ID_gkkp,'gkkp_expanded')
     if (io_err/=0) call error('[RAMAN] Error reading gkkp_expanded header (+q)')
     elph_branches = elph_branches_save
     call io_control(ACTION=RD_CL,SEC=(/iq_db+1/),ID=ID_gkkp)
     io_err = io_ELPH(ID_gkkp,'gkkp_expanded')
     if (io_err/=0) call error('[RAMAN] Error reading gkkp_expanded fragment +q')
     dVc_q = GKKP%dVc
     !
     ! Read GKKP at -q (reuse +q if q is self-inverse, e.g. Gamma or zone boundary)
     if (iq_minus /= iq_bz) then
       elph_branches_save = elph_branches
       call io_control(ACTION=OP_RD,COM=REP,MODE=DUMP,SEC=(/1/),ID=ID_gkkp)
       io_err = io_ELPH(ID_gkkp,'gkkp_expanded')
       if (io_err/=0) call error('[RAMAN] Error reading gkkp_expanded header (-q)')
       elph_branches = elph_branches_save
       call io_control(ACTION=RD_CL,SEC=(/iq_minus_db+1/),ID=ID_gkkp)
       io_err = io_ELPH(ID_gkkp,'gkkp_expanded')
       if (io_err/=0) call error('[RAMAN] Error reading gkkp_expanded fragment -q')
       dVc_mq = GKKP%dVc
     else
       dVc_mq = dVc_q
     endif
     !
     ! -------------------------------------------------------------------
     ! K-BAND LOOP
     ! -------------------------------------------------------------------
     !
     do ik_bz=1,nk
       !
       ik_ibz = k%sstar(ik_bz,1)
       ik_db  = K_io_map(ik_bz)
       !
       ! [5] K±Q lookup
       ik_plus_q  = k_plus_q_table(ik_bz, iq_bz)    ! BZ index of k+q
       ik_minus_q = k_plus_q_table(ik_bz, iq_minus)  ! BZ index of k-q
       !
       do ic=elph_bands(1),elph_bands(2)
         if (E%f(ic,ik_ibz,1) > 0.5_SP) cycle   ! must be conduction (empty)
         !
         do iv=elph_bands(1),elph_bands(2)
           if (E%f(iv,ik_ibz,1) < 0.5_SP) cycle  ! must be valence (occupied)
           !
           ! [6] Precomputed rotated dipoles
           dip_cv = dip_rot(:,ic,iv,ik_bz)
           !
           ! [7] Outer transition energy and omega-dependent denominators
           dE_cv      = E%E(ic,ik_ibz,1) - E%E(iv,ik_ibz,1)
           delta_E_cv = cmplx(dE_cv,-broading_Ha,SP)
           do iw=1,RAMAN_n_omega
             outer_res_w(iw)  = 1.0_SP / (RAMAN_omega_grid(iw) - delta_E_cv)
             outer_ares_w(iw) = 1.0_SP / (RAMAN_omega_grid(iw) + delta_E_cv)
           enddo
           !
           ! ==============================================================
           ! M3: ELECTRON-HOLE CROSS DIAGRAM (diagonal bands, SUBTRACT)
           ! ==============================================================
           ! Electron ic(k+q)->ic(k) via phonon il at q [diagonal in band]
           ! Hole    iv(k)->iv(k-q)  via phonon jl at -q [diagonal in band]
           ! Intermediate state: ic at k+q, iv at k
           ! ==============================================================
           !
           g1   = dVc_q( il, ic, ic, K_io_map(ik_plus_q),  1) * inv_norm_q_il
           g2   = dVc_mq(jl, iv, iv, K_io_map(ik_bz),      1) * inv_norm_mq_jl
           g_M3 = g1 * g2
           !
           dE_inner    = E%E(ic,k%sstar(ik_plus_q, 1),1) - E%E(iv,ik_ibz,1)
           delta_inner = cmplx(dE_inner,-broading_Ha,SP)
           !
           do iw=1,RAMAN_n_omega
             inner_res_EE_w(iw)  = 1.0_SP / (RAMAN_omega_grid(iw) + ph_E_q_jl + ph_E_mq_il - delta_inner)
             inner_ares_EE_w(iw) = 1.0_SP / (RAMAN_omega_grid(iw) - ph_E_q_jl - ph_E_mq_il + delta_inner)
             inner_res_AA_w(iw)  = 1.0_SP / (RAMAN_omega_grid(iw) - ph_E_q_il - ph_E_mq_jl - delta_inner)
             inner_ares_AA_w(iw) = 1.0_SP / (RAMAN_omega_grid(iw) + ph_E_q_il + ph_E_mq_jl + delta_inner)
             inner_res_AE_w(iw)  = 1.0_SP / (RAMAN_omega_grid(iw) - ph_E_q_il + ph_E_mq_jl - delta_inner)
             inner_ares_AE_w(iw) = 1.0_SP / (RAMAN_omega_grid(iw) + ph_E_q_il - ph_E_mq_jl + delta_inner)
           enddo
           !
           do i_pol_in=1,RAMAN_npol
             do i_pol_out=1,RAMAN_npol
               num  = dip_cv(i_pol_in) * conjg(g_M3) * conjg(dip_cv(i_pol_out))
               ares = conjg(num)
               do iw=1,RAMAN_n_omega
                 ! EE (proc=1): subtract M3
                 RAMAN_tensor_2ph(iw,1,iq_bz,il_idx,jl_idx,i_pol_in,i_pol_out) = &
&                  RAMAN_tensor_2ph(iw,1,iq_bz,il_idx,jl_idx,i_pol_in,i_pol_out) &
&                  - num  * outer_res_w(iw) * inner_res_EE_w(iw) &
&                  - ares * outer_ares_w(iw) * inner_ares_EE_w(iw)
                 ! AA (proc=2): subtract M3
                 RAMAN_tensor_2ph(iw,2,iq_bz,il_idx,jl_idx,i_pol_in,i_pol_out) = &
&                  RAMAN_tensor_2ph(iw,2,iq_bz,il_idx,jl_idx,i_pol_in,i_pol_out) &
&                  - ares * outer_res_w(iw) * inner_res_AA_w(iw) &
&                  - num  * outer_ares_w(iw) * inner_ares_AA_w(iw)
                 ! AE (proc=3): subtract M3
                 RAMAN_tensor_2ph(iw,3,iq_bz,il_idx,jl_idx,i_pol_in,i_pol_out) = &
&                  RAMAN_tensor_2ph(iw,3,iq_bz,il_idx,jl_idx,i_pol_in,i_pol_out) &
&                  - num  * outer_res_w(iw) * inner_res_AE_w(iw) &
&                  - ares * outer_ares_w(iw) * inner_ares_AE_w(iw)
               enddo
             enddo
           enddo
           !
           ! ==============================================================
           ! M4: HOLE-ELECTRON CROSS DIAGRAM (diagonal bands, SUBTRACT)
           ! ==============================================================
           ! Hole ic(k)->ic(k-q)   via phonon jl at -q [diagonal in band]
           ! Electron iv(k-q)->iv(k) via phonon il at q  [diagonal in band]
           ! Intermediate state: ic at k, iv at k-q
           ! ==============================================================
           !
           g1   = dVc_mq(jl, ic, ic, K_io_map(ik_bz),      1) * inv_norm_mq_jl
           g2   = dVc_q( il, iv, iv, K_io_map(ik_minus_q),  1) * inv_norm_q_il
           g_M4 = g1 * g2
           !
           dE_inner    = E%E(ic,ik_ibz,1) - E%E(iv,k%sstar(ik_minus_q,1),1)
           delta_inner = cmplx(dE_inner,-broading_Ha,SP)
           !
           do iw=1,RAMAN_n_omega
             inner_res_EE_w(iw)  = 1.0_SP / (RAMAN_omega_grid(iw) + ph_E_q_jl + ph_E_mq_il - delta_inner)
             inner_ares_EE_w(iw) = 1.0_SP / (RAMAN_omega_grid(iw) - ph_E_q_jl - ph_E_mq_il + delta_inner)
             inner_res_AA_w(iw)  = 1.0_SP / (RAMAN_omega_grid(iw) - ph_E_q_il - ph_E_mq_jl - delta_inner)
             inner_ares_AA_w(iw) = 1.0_SP / (RAMAN_omega_grid(iw) + ph_E_q_il + ph_E_mq_jl + delta_inner)
             inner_res_AE_w(iw)  = 1.0_SP / (RAMAN_omega_grid(iw) - ph_E_q_il + ph_E_mq_jl - delta_inner)
             inner_ares_AE_w(iw) = 1.0_SP / (RAMAN_omega_grid(iw) + ph_E_q_il - ph_E_mq_jl + delta_inner)
           enddo
           !
           do i_pol_in=1,RAMAN_npol
             do i_pol_out=1,RAMAN_npol
               num  = dip_cv(i_pol_in) * conjg(g_M4) * conjg(dip_cv(i_pol_out))
               ares = conjg(num)
               do iw=1,RAMAN_n_omega
                 RAMAN_tensor_2ph(iw,1,iq_bz,il_idx,jl_idx,i_pol_in,i_pol_out) = &
&                  RAMAN_tensor_2ph(iw,1,iq_bz,il_idx,jl_idx,i_pol_in,i_pol_out) &
&                  - num  * outer_res_w(iw) * inner_res_EE_w(iw) &
&                  - ares * outer_ares_w(iw) * inner_ares_EE_w(iw)
                 RAMAN_tensor_2ph(iw,2,iq_bz,il_idx,jl_idx,i_pol_in,i_pol_out) = &
&                  RAMAN_tensor_2ph(iw,2,iq_bz,il_idx,jl_idx,i_pol_in,i_pol_out) &
&                  - ares * outer_res_w(iw) * inner_res_AA_w(iw) &
&                  - num  * outer_ares_w(iw) * inner_ares_AA_w(iw)
                 RAMAN_tensor_2ph(iw,3,iq_bz,il_idx,jl_idx,i_pol_in,i_pol_out) = &
&                  RAMAN_tensor_2ph(iw,3,iq_bz,il_idx,jl_idx,i_pol_in,i_pol_out) &
&                  - num  * outer_res_w(iw) * inner_res_AE_w(iw) &
&                  - ares * outer_ares_w(iw) * inner_ares_AE_w(iw)
               enddo
             enddo
           enddo
           !
           ! ==============================================================
           ! M1: ELECTRON-ELECTRON DIAGRAM (sum over c', ADD)
           ! ==============================================================
           ! Phonon il at q scatters electron ic(k) -> icp(k+q)
           ! Phonon jl at -q scatters electron icp(k+q) -> ic(k)
           ! Intermediate state: icp at k+q, iv at k
           ! ==============================================================
           !
           do icp=elph_bands(1),elph_bands(2)
             if (E%f(icp,k%sstar(ik_plus_q,1),1) > 0.5_SP) cycle  ! icp must be conduction
             !
             g1   = dVc_q( il, icp, ic,  K_io_map(ik_bz),      1) * inv_norm_q_il
             g2   = dVc_mq(jl, ic,  icp, K_io_map(ik_plus_q),  1) * inv_norm_mq_jl
             g_M1 = g1 * g2
             !
             dE_inner    = E%E(icp,k%sstar(ik_plus_q,1),1) - E%E(iv,ik_ibz,1)
             delta_inner = cmplx(dE_inner,-broading_Ha,SP)
             !
             do iw=1,RAMAN_n_omega
               inner_res_EE_w(iw)  = 1.0_SP / (RAMAN_omega_grid(iw) + ph_E_q_jl + ph_E_mq_il - delta_inner)
               inner_ares_EE_w(iw) = 1.0_SP / (RAMAN_omega_grid(iw) - ph_E_q_jl - ph_E_mq_il + delta_inner)
               inner_res_AA_w(iw)  = 1.0_SP / (RAMAN_omega_grid(iw) - ph_E_q_il - ph_E_mq_jl - delta_inner)
               inner_ares_AA_w(iw) = 1.0_SP / (RAMAN_omega_grid(iw) + ph_E_q_il + ph_E_mq_jl + delta_inner)
               inner_res_AE_w(iw)  = 1.0_SP / (RAMAN_omega_grid(iw) - ph_E_q_il + ph_E_mq_jl - delta_inner)
               inner_ares_AE_w(iw) = 1.0_SP / (RAMAN_omega_grid(iw) + ph_E_q_il - ph_E_mq_jl + delta_inner)
             enddo
             !
             do i_pol_in=1,RAMAN_npol
               do i_pol_out=1,RAMAN_npol
                 num  = dip_cv(i_pol_in) * conjg(g_M1) * conjg(dip_cv(i_pol_out))
                 ares = conjg(num)
                 do iw=1,RAMAN_n_omega
                   ! EE (proc=1): add M1
                   RAMAN_tensor_2ph(iw,1,iq_bz,il_idx,jl_idx,i_pol_in,i_pol_out) = &
&                    RAMAN_tensor_2ph(iw,1,iq_bz,il_idx,jl_idx,i_pol_in,i_pol_out) &
&                    + num  * outer_res_w(iw) * inner_res_EE_w(iw) &
&                    + ares * outer_ares_w(iw) * inner_ares_EE_w(iw)
                   ! AA (proc=2): add M1 — note: res<->ares swap for AA
                   RAMAN_tensor_2ph(iw,2,iq_bz,il_idx,jl_idx,i_pol_in,i_pol_out) = &
&                    RAMAN_tensor_2ph(iw,2,iq_bz,il_idx,jl_idx,i_pol_in,i_pol_out) &
&                    + ares * outer_res_w(iw) * inner_res_AA_w(iw) &
&                    + num  * outer_ares_w(iw) * inner_ares_AA_w(iw)
                   ! AE (proc=3): add M1
                   RAMAN_tensor_2ph(iw,3,iq_bz,il_idx,jl_idx,i_pol_in,i_pol_out) = &
&                    RAMAN_tensor_2ph(iw,3,iq_bz,il_idx,jl_idx,i_pol_in,i_pol_out) &
&                    + num  * outer_res_w(iw) * inner_res_AE_w(iw) &
&                    + ares * outer_ares_w(iw) * inner_ares_AE_w(iw)
                 enddo
               enddo
             enddo
             !
           enddo ! icp (M1)
           !
           ! ==============================================================
           ! M2: HOLE-HOLE DIAGRAM (sum over v', ADD)
           ! ==============================================================
           ! Phonon jl at -q scatters hole iv(k) -> ivp(k-q)
           ! Phonon il at q scatters hole ivp(k-q) -> iv(k)
           ! Intermediate state: ic at k, ivp at k-q
           ! ==============================================================
           !
           do ivp=elph_bands(1),elph_bands(2)
             if (E%f(ivp,k%sstar(ik_minus_q,1),1) < 0.5_SP) cycle  ! ivp must be valence
             !
             g1   = dVc_mq(jl, ivp, iv,  K_io_map(ik_bz),      1) * inv_norm_mq_jl
             g2   = dVc_q( il, iv,  ivp,  K_io_map(ik_minus_q), 1) * inv_norm_q_il
             g_M2 = g1 * g2
             !
             dE_inner    = E%E(ic,ik_ibz,1) - E%E(ivp,k%sstar(ik_minus_q,1),1)
             delta_inner = cmplx(dE_inner,-broading_Ha,SP)
             !
             do iw=1,RAMAN_n_omega
               inner_res_EE_w(iw)  = 1.0_SP / (RAMAN_omega_grid(iw) + ph_E_q_jl + ph_E_mq_il - delta_inner)
               inner_ares_EE_w(iw) = 1.0_SP / (RAMAN_omega_grid(iw) - ph_E_q_jl - ph_E_mq_il + delta_inner)
               inner_res_AA_w(iw)  = 1.0_SP / (RAMAN_omega_grid(iw) - ph_E_q_il - ph_E_mq_jl - delta_inner)
               inner_ares_AA_w(iw) = 1.0_SP / (RAMAN_omega_grid(iw) + ph_E_q_il + ph_E_mq_jl + delta_inner)
               inner_res_AE_w(iw)  = 1.0_SP / (RAMAN_omega_grid(iw) - ph_E_q_il + ph_E_mq_jl - delta_inner)
               inner_ares_AE_w(iw) = 1.0_SP / (RAMAN_omega_grid(iw) + ph_E_q_il - ph_E_mq_jl + delta_inner)
             enddo
             !
             do i_pol_in=1,RAMAN_npol
               do i_pol_out=1,RAMAN_npol
                 num  = dip_cv(i_pol_in) * conjg(g_M2) * conjg(dip_cv(i_pol_out))
                 ares = conjg(num)
                 do iw=1,RAMAN_n_omega
                   ! EE (proc=1): add M2
                   RAMAN_tensor_2ph(iw,1,iq_bz,il_idx,jl_idx,i_pol_in,i_pol_out) = &
&                    RAMAN_tensor_2ph(iw,1,iq_bz,il_idx,jl_idx,i_pol_in,i_pol_out) &
&                    + num  * outer_res_w(iw) * inner_res_EE_w(iw) &
&                    + ares * outer_ares_w(iw) * inner_ares_EE_w(iw)
                   ! AA (proc=2): add M2
                   RAMAN_tensor_2ph(iw,2,iq_bz,il_idx,jl_idx,i_pol_in,i_pol_out) = &
&                    RAMAN_tensor_2ph(iw,2,iq_bz,il_idx,jl_idx,i_pol_in,i_pol_out) &
&                    + ares * outer_res_w(iw) * inner_res_AA_w(iw) &
&                    + num  * outer_ares_w(iw) * inner_ares_AA_w(iw)
                   ! AE (proc=3): add M2
                   RAMAN_tensor_2ph(iw,3,iq_bz,il_idx,jl_idx,i_pol_in,i_pol_out) = &
&                    RAMAN_tensor_2ph(iw,3,iq_bz,il_idx,jl_idx,i_pol_in,i_pol_out) &
&                    + num  * outer_res_w(iw) * inner_res_AE_w(iw) &
&                    + ares * outer_ares_w(iw) * inner_ares_AE_w(iw)
                 enddo
               enddo
             enddo
             !
           enddo ! ivp (M2)
           !
         enddo ! iv
       enddo ! ic
       !
     enddo ! ik_bz
     !
     ! ==============================================================
     ! [12] STOKES FACTOR
     ! ==============================================================
     ! Applied per (iq_bz, il_idx, jl_idx) after the k-loop.
     ! The scattered photon frequency depends on the process and omega_L:
     !   EE: wS = wL - wq_jl - wmq_il   (Stokes, red-shifted)
     !   AA: wS = wL + wq_il + wmq_jl   (anti-Stokes, blue-shifted)
     !   AE: wS = wL - wq_il + wmq_jl   (mixed)
     ! Factor: sqrt(|wS| / wL) * ram_fac
     ! The abs ensures we handle cases where wL < omega_phonon_sum gracefully.
     ! ==============================================================
     !
     do iw=1,RAMAN_n_omega
       !
       stokes_fac = sqrt(abs(RAMAN_omega_grid(iw) - ph_E_q_jl - ph_E_mq_il) &
&                       / RAMAN_omega_grid(iw)) * ram_fac
       RAMAN_tensor_2ph(iw,1,iq_bz,il_idx,jl_idx,:,:) = &
&        RAMAN_tensor_2ph(iw,1,iq_bz,il_idx,jl_idx,:,:) * stokes_fac
       !
       stokes_fac = sqrt(abs(RAMAN_omega_grid(iw) + ph_E_q_il + ph_E_mq_jl) &
&                       / RAMAN_omega_grid(iw)) * ram_fac
       RAMAN_tensor_2ph(iw,2,iq_bz,il_idx,jl_idx,:,:) = &
&        RAMAN_tensor_2ph(iw,2,iq_bz,il_idx,jl_idx,:,:) * stokes_fac
       !
       stokes_fac = sqrt(abs(RAMAN_omega_grid(iw) - ph_E_q_il + ph_E_mq_jl) &
&                       / RAMAN_omega_grid(iw)) * ram_fac
       RAMAN_tensor_2ph(iw,3,iq_bz,il_idx,jl_idx,:,:) = &
&        RAMAN_tensor_2ph(iw,3,iq_bz,il_idx,jl_idx,:,:) * stokes_fac
       !
     enddo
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
 !TODO extend to tensors of rank 6/7
 !call PP_redux_wait(RAMAN_tensor_2ph)
 call live_timing()
 call PP_indexes_reset(px)
 !
 ! [13] FREE ALL ALLOCATIONS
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
   iq_m = iq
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
