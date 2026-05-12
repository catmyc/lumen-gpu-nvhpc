!
! License-Identifier: GPL
!
! Copyright (C) 2025-2026 the YAMBO team
!              http://www.yambo-code.org
!
! Authors (see AUTHORS file for details): PMI
!
! 2-phonon Raman tensor at independent-particle (IP) level.
! Reference: Sotgiu et al., Phys. Rev. B 113, 085201 (2026), Appendix E.
! Cross-check: PhdScripts/exph/raman.py, compute_Raman_twoph_iq (lines 198-580).
!
! ============================================================================
!  STRUCTURE (rewritten from the legacy LEGACY backup file)
! ============================================================================
!
!  Per (iq_bz, il, jl, ik_bz, ic, iv) and per process p in {AA, EE, AE, EA}
!  the matrix element is a sum over four diagrams M1+M2-M3-M4. Each diagram
!  carries THREE propagator factors (Eqs. E2-E13 of the article):
!
!    1/(omega_L - dE_outer_S(k,c,v)        + i*gamma)        ← outer S
!    1/(omega_L - dE_outer_Spp - sum_phonons + i*gamma)      ← outer S″ (with both ph)
!    1/(omega_L - dE_inner_Sp  - one_phonon  + i*gamma)      ← inner S′ (after first ph)
!
!  Numerator pattern (article M1, Eq. E10 first term, EE process):
!     d_a^*(k, c, v) · g_q^*(il, c', c) · g_mq^*(jl, c, c', k+q) · d_b(k, c', v)
!     (with d^* = DIP_v in Yambo convention).
!
!  Phonon-energy combinations per process (matches Python lines 343, 394, 444, 494):
!     AA  ph_sum =  +omega_q,il + omega_mq,jl
!     EE  ph_sum =  -omega_q,jl - omega_mq,il
!     AE  ph_sum =  +omega_q,il - omega_q,jl
!     EA  ph_sum =  +omega_mq,jl - omega_mq,il
!
!  After the main loop (mirroring Python lines 563-575):
!     T[AA] += T[AA][-q, jl, il]            (q-symmetrize)
!     T[EE] += T[EE][-q, jl, il]            (q-symmetrize)
!     T[AE] += T[EA][-q, jl, il]            (merge EA into AE)
!     Stokes prefactor sqrt(|omega_out|/omega_L) * ram_fac applied at end.
!
!  Output: RAMAN_tensor_2ph(iw, 1:3, iq_bz, il_idx, jl_idx, a, b)
!     1 = EE (Stokes), 2 = AA (anti-Stokes), 3 = AE (mixed)
!
! ============================================================================
!  IMPLEMENTATION STATUS (this file)
!  ✓ M1 (electron-electron) — implemented per article and Python
!  ✓ M2 (hole-hole)         — implemented (sum over v')
!  ✓ M3 (electron-hole xs)  — implemented (sum over c' & v', bra at k+q)
!  ✓ M4 (hole-electron xs)  — implemented (sum over c' & v', bra at k-q)
!  ✓ post-loop q-sym + EA-merge
!  ✓ MPI reduce (flatten)
!  ⚠ untested — needs compile and numerical comparison vs Python
! ============================================================================
!
! headers
!
#include<y_memory.h>
!
subroutine RAMAN_twoph_ip(E,k,q,X)
 !
 use pars,           ONLY:SP,cZERO,rZERO
 use units,          ONLY:HA2EV
 use electrons,      ONLY:levels,n_sp_pol
 use R_lattice,      ONLY:bz_samp
 use D_lattice,      ONLY:DL_vol
 use X_m,            ONLY:X_t
 use DIPOLES,        ONLY:DIP_v
 use ALLOC,          ONLY:ELPH_alloc
 use ELPH,           ONLY:ph_freqs_sq,elph_branches,GKKP,Q_io_map,K_io_map, &
&                          elph_bands,ph_modes
 use IO_m,           ONLY:OP_RD,RD_CL,REP,DUMP
 use IO_int,         ONLY:io_control
 use EXCPH,          ONLY:k_plus_q_table
 use RAMAN,          ONLY:RAMAN_omega_grid,RAMAN_n_omega,RAMAN_broadening, &
&                          RAMAN_ph_freq_threshold,RAMAN_npol, &
&                          RAMAN_tensor_2ph_alloc,RAMAN_tensor_2ph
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
 integer, external :: io_ELPH
 !
 ! -- Loop indices ----------------------------------------------------------
 integer :: iw,il,jl,iq_bz,iq_db,iq_minus,iq_minus_db
 integer :: ik_bz,ik_ibz,ik_plus_q,ik_minus_q,ik_pq_ibz,ik_mq_ibz
 integer :: iv,ic,ivp,icp,a,b
 integer :: nmodes,nk,nq,nk_ibz
 integer :: i_proc,il_idx,jl_idx,ip
 integer :: elph_branches_save(2),ID_gkkp,io_err
 !
 ! -- Scalars ---------------------------------------------------------------
 real(SP) :: ph_E_q_il,ph_E_q_jl,ph_E_mq_il,ph_E_mq_jl
 real(SP) :: broading_Ha,ram_fac,stokes_fac
 real(SP) :: inv_norm_q_il,inv_norm_q_jl,inv_norm_mq_il,inv_norm_mq_jl
 real(SP) :: dE_outer_S
 real(SP) :: dE_outer_Spp_M1,dE_inner_Sp_M1
 real(SP) :: dE_outer_Spp_M2,dE_inner_Sp_M2
 real(SP) :: ph_sum(4),one_ph(4)
 complex(SP) :: gamma_c
 complex(SP) :: g_q,g_mq,g_M1,g_M2
 complex(SP) :: num,ares
 complex(SP) :: dip_in,dip_out
 !
 type(PP_indexes) :: px
 !
 ! -- Per-omega denominator scratch ----------------------------------------
 ! D1 (outer S) is process-independent; D2 (outer S″) and D3 (inner S′)
 ! depend on the process via ph_sum and the chosen single phonon (one_ph_M1).
 complex(SP), allocatable :: D_outer_S_w(:)            ! (n_omega)  [no phonons]
 complex(SP), allocatable :: D_outer_Spp_w(:,:)        ! (n_omega, 4 procs)
 complex(SP), allocatable :: D_inner_Sp_w(:,:)         ! (n_omega, 4 procs)
 complex(SP), allocatable :: D_outer_S_ares_w(:)
 complex(SP), allocatable :: D_outer_Spp_ares_w(:,:)
 complex(SP), allocatable :: D_inner_Sp_ares_w(:,:)
 !
 ! Pre-computed rotated dipoles dip_rot(3, b1:b2, b1:b2, nk_bz)
 complex(SP), allocatable :: dip_rot(:,:,:,:)
 !
 ! Local GKKP copies for +q and -q
 complex(SP), allocatable :: dVc_q(:,:,:,:,:)
 complex(SP), allocatable :: dVc_mq(:,:,:,:,:)
 !
 ! 4-process work tensor (last dim absorbs EA before merge)
 complex(SP), allocatable :: T_4(:,:,:,:,:,:,:)        ! (n_omega, 4, nq, nm, nm, 3, 3)
 !
 ! q -> -q lookup
 integer, allocatable :: i_minus_q(:)
 !
 call section('=','2-phonon IP Raman (rewritten)')
 !
 nk     = k%nbz
 nq     = q%nbz
 nk_ibz = k%nibz
 nmodes = elph_branches(2) - elph_branches(1) + 1
 !
 broading_Ha = RAMAN_broadening / 2.0_SP
 gamma_c     = cmplx(0.0_SP, broading_Ha, SP)
 ram_fac     = 1.0_SP / real(nk,SP) / sqrt(DL_vol) / sqrt(real(nq,SP))
 !
 call msg('sr','Number of k-points (BZ)   :',nk)
 call msg('sr','Number of q-points (BZ)   :',nq)
 call msg('sr','Number of phonon modes    :',nmodes)
 call msg('sr','Number of omega_L points  :',RAMAN_n_omega)
 !
 ! ==========================================================================
 ! [0] PREREQUISITES
 ! ==========================================================================
 if (.not.allocated(k_plus_q_table)) then
   call warning('[RAMAN 2ph IP] k+q table not available (need BSE scattering setup).')
   return
 endif
 !
 ! ==========================================================================
 ! [1] PRECOMPUTE SYMMETRY-ROTATED DIPOLES
 ! ==========================================================================
 YAMBO_ALLOC(dip_rot,(3,elph_bands(1):elph_bands(2),elph_bands(1):elph_bands(2),nk))
 dip_rot = cZERO
 call live_timing('Raman 2ph IP dipole precomp',nk)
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
 ! [2] BUILD i_minus_q LOOKUP TABLE  (used both during main loop and post)
 ! ==========================================================================
 YAMBO_ALLOC(i_minus_q,(nq))
 do iq_bz=1,nq
   call find_minus_q(q,iq_bz,i_minus_q(iq_bz))
 enddo
 !
 ! ==========================================================================
 ! [3] ALLOCATE WORK SPACES
 ! ==========================================================================
 ! Last dim is 1: GKKP%dVc holds one q-fragment at a time (Nq_mem=1);
 ! all access sites index this dimension as (...,1) explicitly.
 YAMBO_ALLOC(dVc_q, (ph_modes,elph_bands(1):elph_bands(2),elph_bands(1):elph_bands(2),nk_ibz,1))
 YAMBO_ALLOC(dVc_mq,(ph_modes,elph_bands(1):elph_bands(2),elph_bands(1):elph_bands(2),nk_ibz,1))
 dVc_q  = cZERO
 dVc_mq = cZERO
 !
 YAMBO_ALLOC(D_outer_S_w,       (RAMAN_n_omega))
 YAMBO_ALLOC(D_outer_S_ares_w,  (RAMAN_n_omega))
 YAMBO_ALLOC(D_outer_Spp_w,     (RAMAN_n_omega,4))
 YAMBO_ALLOC(D_outer_Spp_ares_w,(RAMAN_n_omega,4))
 YAMBO_ALLOC(D_inner_Sp_w,      (RAMAN_n_omega,4))
 YAMBO_ALLOC(D_inner_Sp_ares_w, (RAMAN_n_omega,4))
 !
 ! 4-slot work tensor (will be reduced to 3 final slots after q-sym + EA merge)
 YAMBO_ALLOC(T_4,(RAMAN_n_omega,4,nq,nmodes,nmodes,3,3))
 T_4 = cZERO
 !
 ! Output (3 final slots)
 call RAMAN_tensor_2ph_alloc(RAMAN_n_omega,nq,nmodes)
 !
 ! ==========================================================================
 ! [4] PARALLELIZE OVER MODE PAIRS
 ! ==========================================================================
 call PP_indexes_reset(px)
 call PARALLEL_index(px,uplim=(/nmodes*nmodes/),low_range=(/1/))
 call live_timing('Raman 2ph IP',px%n_of_elements(myid+1)*nq)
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
     iq_db       = Q_io_map(iq_bz)
     iq_minus    = i_minus_q(iq_bz)
     iq_minus_db = Q_io_map(iq_minus)
     !
     ! Phonon energies
     ph_E_q_il   = sqrt(abs(ph_freqs_sq(iq_db,      il)))
     ph_E_q_jl   = sqrt(abs(ph_freqs_sq(iq_db,      jl)))
     ph_E_mq_il  = sqrt(abs(ph_freqs_sq(iq_minus_db,il)))
     ph_E_mq_jl  = sqrt(abs(ph_freqs_sq(iq_minus_db,jl)))
     !
     ! Skip if both relevant modes are below the acoustic threshold
     if (ph_E_q_il   < RAMAN_ph_freq_threshold .and. &
&        ph_E_mq_jl  < RAMAN_ph_freq_threshold) then
       call live_timing(steps=1)
       cycle
     endif
     if (ph_E_q_jl   < RAMAN_ph_freq_threshold .and. &
&        ph_E_mq_il  < RAMAN_ph_freq_threshold) then
       call live_timing(steps=1)
       cycle
     endif
     !
     ! 1/sqrt(2 omega_nu) phonon normalization
     inv_norm_q_il   = 1.0_SP / sqrt(2.0_SP * ph_E_q_il )
     inv_norm_q_jl   = 1.0_SP / sqrt(2.0_SP * ph_E_q_jl )
     inv_norm_mq_il  = 1.0_SP / sqrt(2.0_SP * ph_E_mq_il)
     inv_norm_mq_jl  = 1.0_SP / sqrt(2.0_SP * ph_E_mq_jl)
     !
     ! Process-dependent phonon-energy combinations:
     !   p=1 AA, p=2 EE, p=3 AE, p=4 EA  (note: index order chosen for clarity here)
     ph_sum(1) = +ph_E_q_il   + ph_E_mq_jl                   ! AA  (Python p=0)
     ph_sum(2) = -ph_E_q_jl   - ph_E_mq_il                   ! EE  (Python p=1)
     ph_sum(3) = +ph_E_q_il   - ph_E_q_jl                    ! AE  (Python p=2)
     ph_sum(4) = +ph_E_mq_jl  - ph_E_mq_il                   ! EA  (Python p=3)
     !
     ! "One phonon" appearing in the inner-S' denominator for both M1 and M2.
     ! Convention: il (Lumen) = article's "l" (first phonon, +q channel),
     !             jl (Lumen) = article's "λ" (second phonon, −q channel).
     ! The inner-S′ denominator is `1/(omega_L − dE_inner − one_ph(p) + iγ)`,
     ! which after equating to the article (Eqs. E2/E6/E10/E11 inner factors)
     ! gives, for example for AA: article middle has `+ω_qλ` ⇒ −one_ph = +ω_qλ
     ! ⇒ one_ph = −ω_qλ = −ph_E_q_jl.
     !
     !   AA  inner article: +ω_qλ   ⇒ one_ph = −ph_E_q_jl
     !   EE  inner article: −ω_-qλ  ⇒ one_ph = +ph_E_mq_jl
     !   AE  inner article: +ω_qλ   ⇒ one_ph = −ph_E_q_jl
     !   EA  (Python only): same form as EE ⇒ one_ph = +ph_E_mq_jl
     one_ph(1) = -ph_E_q_jl       ! AA
     one_ph(2) = +ph_E_mq_jl      ! EE
     one_ph(3) = -ph_E_q_jl       ! AE
     one_ph(4) = +ph_E_mq_jl      ! EA
     !
     ! ----------------------------------------------------------------------
     ! [4.1] READ GKKP at +q and -q
     ! ----------------------------------------------------------------------
     elph_branches_save = elph_branches
     call io_control(ACTION=OP_RD,COM=REP,MODE=DUMP,SEC=(/1/),ID=ID_gkkp)
     io_err = io_ELPH(ID_gkkp,'gkkp_expanded')
     if (io_err/=0) call error('[RAMAN 2ph IP] header read failed (+q)')
     elph_branches = elph_branches_save
     call io_control(ACTION=RD_CL,SEC=(/iq_db+1/),ID=ID_gkkp)
     io_err = io_ELPH(ID_gkkp,'gkkp_expanded')
     if (io_err/=0) call error('[RAMAN 2ph IP] fragment read failed (+q)')
     dVc_q = GKKP%dVc
     !
     if (iq_minus /= iq_bz) then
       elph_branches_save = elph_branches
       call io_control(ACTION=OP_RD,COM=REP,MODE=DUMP,SEC=(/1/),ID=ID_gkkp)
       io_err = io_ELPH(ID_gkkp,'gkkp_expanded')
       if (io_err/=0) call error('[RAMAN 2ph IP] header read failed (-q)')
       elph_branches = elph_branches_save
       call io_control(ACTION=RD_CL,SEC=(/iq_minus_db+1/),ID=ID_gkkp)
       io_err = io_ELPH(ID_gkkp,'gkkp_expanded')
       if (io_err/=0) call error('[RAMAN 2ph IP] fragment read failed (-q)')
       dVc_mq = GKKP%dVc
     else
       dVc_mq = dVc_q
     endif
     !
     ! ----------------------------------------------------------------------
     ! [4.2] K-LOOP
     ! ----------------------------------------------------------------------
     do ik_bz=1,nk
       !
       ik_ibz     = k%sstar(ik_bz,1)
       ik_plus_q  = k_plus_q_table(ik_bz, iq_bz)
       ik_minus_q = k_plus_q_table(ik_bz, iq_minus)
       ik_pq_ibz  = k%sstar(ik_plus_q, 1)
       ik_mq_ibz  = k%sstar(ik_minus_q,1)
       !
       do ic=elph_bands(1),elph_bands(2)
         if (E%f(ic,ik_ibz,1) > 0.5_SP) cycle
         do iv=elph_bands(1),elph_bands(2)
           if (E%f(iv,ik_ibz,1) < 0.5_SP) cycle
           !
           ! Outer-S energy (NO phonons)
           dE_outer_S = E%E(ic,ik_ibz,1) - E%E(iv,ik_ibz,1)
           do iw=1,RAMAN_n_omega
             D_outer_S_w(iw)      = 1.0_SP / (RAMAN_omega_grid(iw) - dE_outer_S + gamma_c)
             D_outer_S_ares_w(iw) = 1.0_SP / (RAMAN_omega_grid(iw) + dE_outer_S - gamma_c)
           enddo
           !
           ! ============================================================
           ! M1 — ELECTRON-ELECTRON  (Eqs. E2 / E6 / E10 first term, etc.)
           ! ============================================================
           !   sum_{c'} d_b^*(k, c', v) · g_q^*(il, c', c) · g_mq^*(jl, c, c', k+q) · d_a(k, c, v)
           !   D_outer_Spp uses outer band c' at k (the post-phonon outer state)
           !   D_inner_Sp  uses intermediate band c' at k+q with ONE phonon
           !
           do icp=elph_bands(1),elph_bands(2)
             ! intermediate icp must be a conduction band at BOTH k and k+q
             ! (k for the OUT vertex dipole, k+q for the inner propagator)
             if (E%f(icp,ik_pq_ibz,1) > 0.5_SP) cycle
             if (E%f(icp,ik_ibz,   1) > 0.5_SP) cycle
             !
             g_q  = dVc_q( il, icp, ic,  K_io_map(ik_bz),     1) * inv_norm_q_il
             g_mq = dVc_mq(jl, ic,  icp, K_io_map(ik_plus_q), 1) * inv_norm_mq_jl
             g_M1 = conjg(g_q) * conjg(g_mq)            ! article M1 first-term phonon factor
             !
             ! Outer-S″ uses (icp, iv, k) = c' band at outer k
             dE_outer_Spp_M1 = E%E(icp,ik_ibz,1) - E%E(iv,ik_ibz,1)
             ! Inner-S′ uses (icp, iv, k+q)
             dE_inner_Sp_M1  = E%E(icp,ik_pq_ibz,1) - E%E(iv,ik_ibz,1)
             !
             do ip=1,4
               do iw=1,RAMAN_n_omega
                 D_outer_Spp_w(iw,ip)      = 1.0_SP / &
&                  (RAMAN_omega_grid(iw) - dE_outer_Spp_M1 - ph_sum(ip) + gamma_c)
                 D_outer_Spp_ares_w(iw,ip) = 1.0_SP / &
&                  (RAMAN_omega_grid(iw) + dE_outer_Spp_M1 + ph_sum(ip) - gamma_c)
                 D_inner_Sp_w(iw,ip)       = 1.0_SP / &
&                  (RAMAN_omega_grid(iw) - dE_inner_Sp_M1  - one_ph(ip) + gamma_c)
                 D_inner_Sp_ares_w(iw,ip)  = 1.0_SP / &
&                  (RAMAN_omega_grid(iw) + dE_inner_Sp_M1  + one_ph(ip) - gamma_c)
               enddo
             enddo
             !
             ! Photon vertices  (DIP_v stores <v|v|c> = d^*; d_a = conjg(DIP_v))
             do a=1,RAMAN_npol
               dip_in  = dip_rot(a, ic,  iv, ik_bz)        ! d_a^*(c, v)
               do b=1,RAMAN_npol
                 dip_out = dip_rot(b, icp, iv, ik_bz)      ! d_b^*(c', v)
                 !
                 ! Numerator from article: d_a^* · phon · phon · d_b^*-conjugated.
                 ! Equivalently: dip_rot(a,c,v) * g_M1 * conjg(dip_rot(b,c',v))
                 num  = dip_in * g_M1 * conjg(dip_out)
                 ares = conjg(num)
                 !
                 do ip=1,4
                   do iw=1,RAMAN_n_omega
                     T_4(iw,ip,iq_bz,il_idx,jl_idx,a,b) = &
&                      T_4(iw,ip,iq_bz,il_idx,jl_idx,a,b) &
&                      + num  * D_outer_S_w(iw)      * D_outer_Spp_w(iw,ip)      * D_inner_Sp_w(iw,ip) &
&                      + ares * D_outer_S_ares_w(iw) * D_outer_Spp_ares_w(iw,ip) * D_inner_Sp_ares_w(iw,ip)
                   enddo
                 enddo
                 !
               enddo
             enddo
             !
           enddo  ! icp (M1)
           !
           ! ============================================================
           ! M2 — HOLE-HOLE  (Eqs. E3 / E7 / E11 first term)
           ! ============================================================
           !   sum_{v'} d_b^*(k, c, v') · g^l_{vv'}(k-q, q)* · g^λ_{v'v}(k, -q)*
           !            · d_a(k, c, v)
           !
           ! In Lumen GKKP indexing:
           !   g^l_{vv'}(k-q, q)  = <v, k|dV(il, q)|v', k-q>
           !                      = dVc_q( il, iv, ivp, K_io_map(ik_minus_q))
           !   g^λ_{v'v}(k, -q)   = <v', k-q|dV(jl, -q)|v, k>
           !                      = dVc_mq(jl, ivp, iv, K_io_map(ik_bz))
           !
           ! Bands:   IN vertex at (c, v)  at k     ← (ic, iv)
           !          OUT vertex at (c, v') at k    ← (ic, ivp)  [v'=ivp band index]
           !          Outer-S″   at (c, v') at k
           !          Inner-S′   at (c, v') at k-q  (band index ivp at k-q)
           !          Outer-S    at (c, v) at k     (same as IN; already done above)
           ! ============================================================
           do ivp=elph_bands(1),elph_bands(2)
             ! intermediate ivp must be a valence band at BOTH k and k-q
             if (E%f(ivp,ik_mq_ibz,1) < 0.5_SP) cycle
             if (E%f(ivp,ik_ibz,   1) < 0.5_SP) cycle
             !
             g_q  = dVc_q( il, iv,  ivp, K_io_map(ik_minus_q), 1) * inv_norm_q_il
             g_mq = dVc_mq(jl, ivp, iv,  K_io_map(ik_bz),      1) * inv_norm_mq_jl
             g_M2 = conjg(g_q) * conjg(g_mq)
             !
             ! Outer-S″ uses (ic, ivp) at k: dE = E(c, k) − E(v', k)
             dE_outer_Spp_M2 = E%E(ic,ik_ibz,1) - E%E(ivp,ik_ibz,1)
             ! Inner-S′ uses (ic at k, ivp at k-q): dE = E(c, k) − E(v', k-q)
             dE_inner_Sp_M2  = E%E(ic,ik_ibz,1) - E%E(ivp,ik_mq_ibz,1)
             !
             do ip=1,4
               do iw=1,RAMAN_n_omega
                 D_outer_Spp_w(iw,ip)      = 1.0_SP / &
&                  (RAMAN_omega_grid(iw) - dE_outer_Spp_M2 - ph_sum(ip) + gamma_c)
                 D_outer_Spp_ares_w(iw,ip) = 1.0_SP / &
&                  (RAMAN_omega_grid(iw) + dE_outer_Spp_M2 + ph_sum(ip) - gamma_c)
                 D_inner_Sp_w(iw,ip)       = 1.0_SP / &
&                  (RAMAN_omega_grid(iw) - dE_inner_Sp_M2  - one_ph(ip) + gamma_c)
                 D_inner_Sp_ares_w(iw,ip)  = 1.0_SP / &
&                  (RAMAN_omega_grid(iw) + dE_inner_Sp_M2  + one_ph(ip) - gamma_c)
               enddo
             enddo
             !
             do a=1,RAMAN_npol
               dip_in  = dip_rot(a, ic, iv,  ik_bz)        ! d_a^*(c, v)
               do b=1,RAMAN_npol
                 dip_out = dip_rot(b, ic, ivp, ik_bz)      ! d_b^*(c, v')
                 !
                 num  = dip_in * g_M2 * conjg(dip_out)
                 ares = conjg(num)
                 !
                 do ip=1,4
                   do iw=1,RAMAN_n_omega
                     T_4(iw,ip,iq_bz,il_idx,jl_idx,a,b) = &
&                      T_4(iw,ip,iq_bz,il_idx,jl_idx,a,b) &
&                      + num  * D_outer_S_w(iw)      * D_outer_Spp_w(iw,ip)      * D_inner_Sp_w(iw,ip) &
&                      + ares * D_outer_S_ares_w(iw) * D_outer_Spp_ares_w(iw,ip) * D_inner_Sp_ares_w(iw,ip)
                   enddo
                 enddo
                 !
               enddo
             enddo
             !
           enddo  ! ivp (M2)
           !
           ! ============================================================
           ! M3 — ELECTRON-HOLE CROSS  (Eqs. E4 / E8 / E12 first terms)
           ! ============================================================
           !   −sum_{c',v'} d_b^*(k+q, c', v') · g^l_{vv'}(k, q)* · g^λ_{cc'}(k+q, -q)*
           !                · d_a(k, c, v)
           !
           ! Lumen GKKP indexing:
           !   g^l_{vv'}(k, q)    = <v, k+q|dV(il, q)|v', k>
           !                      = dVc_q( il, iv, ivp, K_io_map(ik_bz))
           !   g^λ_{cc'}(k+q,-q)  = <c, k|dV(jl, -q)|c', k+q>
           !                      = dVc_mq(jl, ic, icp, K_io_map(ik_plus_q))
           !
           ! Bands:   IN vertex:  (c, v)   at k     ← (ic,  iv)
           !          OUT vertex: (c', v') at k+q   ← (icp, ivp) at ik_plus_q
           !          Outer-S″   at k+q (c', v')   → dE = E(c',k+q) − E(v',k+q)
           !          Inner-S′   c' at k+q, v at k → dE = E(c',k+q) − E(v, k)
           !          Outer-S    (c, v) at k        (already done)
           !
           ! SIGN:    M3 enters with a NEGATIVE sign (cross diagram).
           ! ============================================================
           do icp=elph_bands(1),elph_bands(2)
             if (E%f(icp,ik_pq_ibz,1) > 0.5_SP) cycle   ! c' must be conduction at k+q
             do ivp=elph_bands(1),elph_bands(2)
               if (E%f(ivp,ik_pq_ibz,1) < 0.5_SP) cycle ! v' must be valence at k+q
               !
               g_q  = dVc_q( il, iv, ivp, K_io_map(ik_bz),     1) * inv_norm_q_il
               g_mq = dVc_mq(jl, ic, icp, K_io_map(ik_plus_q), 1) * inv_norm_mq_jl
               g_M2 = conjg(g_q) * conjg(g_mq)   ! reuse g_M2 scalar slot for M3
               !
               ! Outer-S″ at k+q with bands (c', v')
               dE_outer_Spp_M2 = E%E(icp,ik_pq_ibz,1) - E%E(ivp,ik_pq_ibz,1)
               ! Inner-S′ with c' at k+q, v at k
               dE_inner_Sp_M2  = E%E(icp,ik_pq_ibz,1) - E%E(iv, ik_ibz,1)
               !
               do ip=1,4
                 do iw=1,RAMAN_n_omega
                   D_outer_Spp_w(iw,ip)      = 1.0_SP / &
&                    (RAMAN_omega_grid(iw) - dE_outer_Spp_M2 - ph_sum(ip) + gamma_c)
                   D_outer_Spp_ares_w(iw,ip) = 1.0_SP / &
&                    (RAMAN_omega_grid(iw) + dE_outer_Spp_M2 + ph_sum(ip) - gamma_c)
                   D_inner_Sp_w(iw,ip)       = 1.0_SP / &
&                    (RAMAN_omega_grid(iw) - dE_inner_Sp_M2  - one_ph(ip) + gamma_c)
                   D_inner_Sp_ares_w(iw,ip)  = 1.0_SP / &
&                    (RAMAN_omega_grid(iw) + dE_inner_Sp_M2  + one_ph(ip) - gamma_c)
                 enddo
               enddo
               !
               do a=1,RAMAN_npol
                 dip_in  = dip_rot(a, ic, iv, ik_bz)               ! d_a^*(c, v) at k
                 do b=1,RAMAN_npol
                   dip_out = dip_rot(b, icp, ivp, ik_plus_q)       ! d_b^*(c', v') at k+q
                   !
                   num  = dip_in * g_M2 * conjg(dip_out)
                   ares = conjg(num)
                   !
                   do ip=1,4
                     do iw=1,RAMAN_n_omega
                       T_4(iw,ip,iq_bz,il_idx,jl_idx,a,b) = &
&                        T_4(iw,ip,iq_bz,il_idx,jl_idx,a,b) &
&                        - num  * D_outer_S_w(iw)      * D_outer_Spp_w(iw,ip)      * D_inner_Sp_w(iw,ip) &
&                        - ares * D_outer_S_ares_w(iw) * D_outer_Spp_ares_w(iw,ip) * D_inner_Sp_ares_w(iw,ip)
                     enddo
                   enddo
                   !
                 enddo
               enddo
               !
             enddo  ! ivp (M3)
           enddo  ! icp (M3)
           !
           ! ============================================================
           ! M4 — HOLE-ELECTRON CROSS  (Eqs. E5 / E9 / E13 first terms)
           ! ============================================================
           !   −sum_{c',v'} d_b^*(k-q, c', v') · g^l_{cc'}(k-q, q)* · g^λ_{vv'}(k, -q)*
           !                · d_a(k, c, v)
           !
           ! Lumen GKKP indexing:
           !   g^l_{cc'}(k-q, q)  = <c, k|dV(il, q)|c', k-q>
           !                      = dVc_q( il, ic, icp, K_io_map(ik_minus_q))
           !   g^λ_{vv'}(k, -q)   = <v, k-q|dV(jl, -q)|v', k>
           !                      = dVc_mq(jl, iv, ivp, K_io_map(ik_bz))
           !
           ! Bands:   IN vertex:  (c, v)   at k     ← (ic,  iv)
           !          OUT vertex: (c', v') at k-q   ← (icp, ivp) at ik_minus_q
           !          Outer-S″   at k-q (c', v')   → dE = E(c',k-q) − E(v',k-q)
           !          Inner-S′   c at k, v' at k-q → dE = E(c,k) − E(v',k-q)
           !          Outer-S    (c, v) at k        (already done)
           !
           ! SIGN:    M4 enters with a NEGATIVE sign (cross diagram).
           ! ============================================================
           do icp=elph_bands(1),elph_bands(2)
             if (E%f(icp,ik_mq_ibz,1) > 0.5_SP) cycle   ! c' must be conduction at k-q
             do ivp=elph_bands(1),elph_bands(2)
               if (E%f(ivp,ik_mq_ibz,1) < 0.5_SP) cycle ! v' must be valence at k-q
               !
               g_q  = dVc_q( il, ic, icp, K_io_map(ik_minus_q), 1) * inv_norm_q_il
               g_mq = dVc_mq(jl, iv, ivp, K_io_map(ik_bz),      1) * inv_norm_mq_jl
               g_M2 = conjg(g_q) * conjg(g_mq)   ! reuse g_M2 scalar slot for M4
               !
               ! Outer-S″ at k-q with bands (c', v')
               dE_outer_Spp_M2 = E%E(icp,ik_mq_ibz,1) - E%E(ivp,ik_mq_ibz,1)
               ! Inner-S′ with c at k, v' at k-q
               dE_inner_Sp_M2  = E%E(ic, ik_ibz,1)   - E%E(ivp,ik_mq_ibz,1)
               !
               do ip=1,4
                 do iw=1,RAMAN_n_omega
                   D_outer_Spp_w(iw,ip)      = 1.0_SP / &
&                    (RAMAN_omega_grid(iw) - dE_outer_Spp_M2 - ph_sum(ip) + gamma_c)
                   D_outer_Spp_ares_w(iw,ip) = 1.0_SP / &
&                    (RAMAN_omega_grid(iw) + dE_outer_Spp_M2 + ph_sum(ip) - gamma_c)
                   D_inner_Sp_w(iw,ip)       = 1.0_SP / &
&                    (RAMAN_omega_grid(iw) - dE_inner_Sp_M2  - one_ph(ip) + gamma_c)
                   D_inner_Sp_ares_w(iw,ip)  = 1.0_SP / &
&                    (RAMAN_omega_grid(iw) + dE_inner_Sp_M2  + one_ph(ip) - gamma_c)
                 enddo
               enddo
               !
               do a=1,RAMAN_npol
                 dip_in  = dip_rot(a, ic, iv, ik_bz)               ! d_a^*(c, v) at k
                 do b=1,RAMAN_npol
                   dip_out = dip_rot(b, icp, ivp, ik_minus_q)      ! d_b^*(c', v') at k-q
                   !
                   num  = dip_in * g_M2 * conjg(dip_out)
                   ares = conjg(num)
                   !
                   do ip=1,4
                     do iw=1,RAMAN_n_omega
                       T_4(iw,ip,iq_bz,il_idx,jl_idx,a,b) = &
&                        T_4(iw,ip,iq_bz,il_idx,jl_idx,a,b) &
&                        - num  * D_outer_S_w(iw)      * D_outer_Spp_w(iw,ip)      * D_inner_Sp_w(iw,ip) &
&                        - ares * D_outer_S_ares_w(iw) * D_outer_Spp_ares_w(iw,ip) * D_inner_Sp_ares_w(iw,ip)
                     enddo
                   enddo
                   !
                 enddo
               enddo
               !
             enddo  ! ivp (M4)
           enddo  ! icp (M4)
           !
         enddo  ! iv
       enddo  ! ic
     enddo  ! ik_bz
     !
     call live_timing(steps=1)
     !
   enddo  ! iq_bz
 enddo  ! mode pair
 !
 call live_timing()
 call PP_indexes_reset(px)
 !
 ! ==========================================================================
 ! [5] MPI REDUCE — flatten 7-D tensor into a 1-D buffer for PP_redux_wait
 ! ==========================================================================
 call reduce_T_4(T_4)
 !
 ! ==========================================================================
 ! [6] POST-LOOP Q-SYMMETRIZATION  (Python lines 563-575)
 ! ==========================================================================
 ! For AA and EE: T[p, q, il, jl] += T[p, -q, jl, il]
 ! For AE←AE+EA:  T[AE, q, il, jl] += T[EA, -q, jl, il]
 ! Then drop EA.
 !
 call q_symmetrize(T_4, i_minus_q, nq, nmodes)
 !
 ! ==========================================================================
 ! [7] STOKES PREFACTOR  +  COPY T_4 → RAMAN_tensor_2ph (3 final slots)
 ! ==========================================================================
 ! Output mapping: 1=EE, 2=AA, 3=AE  (matches existing RAMAN_output.F)
 ! Source slots:   AA=1, EE=2, AE=3 in T_4
 !
 do iq_bz=1,nq
   do il_idx=1,nmodes
     do jl_idx=1,nmodes
       il = elph_branches(1) + il_idx - 1
       jl = elph_branches(1) + jl_idx - 1
       iq_db       = Q_io_map(iq_bz)
       iq_minus_db = Q_io_map(i_minus_q(iq_bz))
       ph_E_q_il   = sqrt(abs(ph_freqs_sq(iq_db,      il)))
       ph_E_q_jl   = sqrt(abs(ph_freqs_sq(iq_db,      jl)))
       ph_E_mq_il  = sqrt(abs(ph_freqs_sq(iq_minus_db,il)))
       ph_E_mq_jl  = sqrt(abs(ph_freqs_sq(iq_minus_db,jl)))
       !
       do iw=1,RAMAN_n_omega
         ! EE: omega_out = omega_L − ω_q,jl − ω_mq,il
         stokes_fac = sqrt(abs(RAMAN_omega_grid(iw) - ph_E_q_jl - ph_E_mq_il)/RAMAN_omega_grid(iw)) * ram_fac
         RAMAN_tensor_2ph(iw,1,iq_bz,il_idx,jl_idx,:,:) = stokes_fac * T_4(iw,2,iq_bz,il_idx,jl_idx,:,:)
         ! AA: omega_out = omega_L + ω_q,il + ω_mq,jl
         stokes_fac = sqrt(abs(RAMAN_omega_grid(iw) + ph_E_q_il + ph_E_mq_jl)/RAMAN_omega_grid(iw)) * ram_fac
         RAMAN_tensor_2ph(iw,2,iq_bz,il_idx,jl_idx,:,:) = stokes_fac * T_4(iw,1,iq_bz,il_idx,jl_idx,:,:)
         ! AE: omega_out = omega_L + ω_q,il − ω_q,jl  (uses AE process value, already merged with EA)
         stokes_fac = sqrt(abs(RAMAN_omega_grid(iw) + ph_E_q_il - ph_E_q_jl)/RAMAN_omega_grid(iw)) * ram_fac
         RAMAN_tensor_2ph(iw,3,iq_bz,il_idx,jl_idx,:,:) = stokes_fac * T_4(iw,3,iq_bz,il_idx,jl_idx,:,:)
       enddo
     enddo
   enddo
 enddo
 !
 ! ==========================================================================
 ! [8] CLEANUP
 ! ==========================================================================
 YAMBO_FREE(dip_rot)
 YAMBO_FREE(dVc_q)
 YAMBO_FREE(dVc_mq)
 YAMBO_FREE(D_outer_S_w)
 YAMBO_FREE(D_outer_S_ares_w)
 YAMBO_FREE(D_outer_Spp_w)
 YAMBO_FREE(D_outer_Spp_ares_w)
 YAMBO_FREE(D_inner_Sp_w)
 YAMBO_FREE(D_inner_Sp_ares_w)
 YAMBO_FREE(i_minus_q)
 YAMBO_FREE(T_4)
 !
contains
 !
 ! -------------------------------------------------------------------
 subroutine find_minus_q(qs,iq,iq_m)
   use vec_operate, ONLY:rlu_v_is_zero,c2a
   implicit none
   type(bz_samp), intent(in)  :: qs
   integer,       intent(in)  :: iq
   integer,       intent(out) :: iq_m
   integer  :: jq
   real(SP) :: v_diff(3)
   iq_m = iq
   do jq=1,qs%nbz
     v_diff = qs%ptbz(iq,:) + qs%ptbz(jq,:)
     call c2a(v_in=v_diff,mode='ki2a')
     if (rlu_v_is_zero(v_diff)) then
       iq_m = jq
       return
     endif
   enddo
 end subroutine find_minus_q
 !
 ! -------------------------------------------------------------------
 subroutine q_symmetrize(T, imq, nq_in, nm_in)
   complex(SP), intent(inout) :: T(:,:,:,:,:,:,:)
   integer,     intent(in)    :: imq(:), nq_in, nm_in
   integer :: iq_, il_, jl_
   complex(SP), allocatable :: tmp(:,:,:,:,:,:)
   YAMBO_ALLOC(tmp,(size(T,1),nq_in,nm_in,nm_in,3,3))
   !
   ! AA self-symmetrize:  T[1, q, il, jl] += T[1, -q, jl, il]
   do iq_=1,nq_in
     do il_=1,nm_in
       do jl_=1,nm_in
         tmp(:,iq_,il_,jl_,:,:) = T(:,1,imq(iq_),jl_,il_,:,:)
       enddo
     enddo
   enddo
   T(:,1,:,:,:,:,:) = T(:,1,:,:,:,:,:) + tmp
   !
   ! EE self-symmetrize:  T[2, q, il, jl] += T[2, -q, jl, il]
   do iq_=1,nq_in
     do il_=1,nm_in
       do jl_=1,nm_in
         tmp(:,iq_,il_,jl_,:,:) = T(:,2,imq(iq_),jl_,il_,:,:)
       enddo
     enddo
   enddo
   T(:,2,:,:,:,:,:) = T(:,2,:,:,:,:,:) + tmp
   !
   ! AE += EA[-q, jl<->il] :   T[3, q, il, jl] += T[4, -q, jl, il]
   do iq_=1,nq_in
     do il_=1,nm_in
       do jl_=1,nm_in
         tmp(:,iq_,il_,jl_,:,:) = T(:,4,imq(iq_),jl_,il_,:,:)
       enddo
     enddo
   enddo
   T(:,3,:,:,:,:,:) = T(:,3,:,:,:,:,:) + tmp
   !
   YAMBO_FREE(tmp)
 end subroutine q_symmetrize
 !
 ! -------------------------------------------------------------------
 subroutine reduce_T_4(T)
   complex(SP), intent(inout) :: T(:,:,:,:,:,:,:)
   complex(SP), allocatable :: flat(:)
   integer :: ntot
   ntot = size(T)
   YAMBO_ALLOC(flat,(ntot))
   flat = reshape(T, (/ntot/))
   call PP_redux_wait(flat)
   T = reshape(flat, shape(T))
   YAMBO_FREE(flat)
 end subroutine reduce_T_4
 !
end subroutine RAMAN_twoph_ip
