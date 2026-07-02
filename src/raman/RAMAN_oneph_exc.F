!
! License-Identifier: GPL
!
! Copyright (C) 2025-2026 the Lumen team
!           https://www.lumen-code.org/
!
! Authors (see AUTHORS file for details): PMI, NM 
!
! 1-phonon Raman tensor with excitonic (BSE) intermediate states
! Reichardt and Wirtz, Sci. Adv. 2020; 6 : eabb5915 ! 
! DOI: 10.1126/sciadv.abb5915 
! Appendix
!
! headers
!
#include<y_memory.h>
!
subroutine RAMAN_oneph_exc(E,k,q,X)
 !! TODO introduce separation by intra/inter-exciton scattering element
 !! TODO check other way of parallelizaiton, mb around omega
 !! **RAMAN_oneph_exc - 1-Phonon Excitonic Raman Tensor**
 !!
 !! Computes the 1-phonon Stokes Raman tensor using excitonic
 !! intermediate states from the BSE solution.
 !!
 !! \tilde{M}^{\lambda}_{\mu\nu}(\omega_\lambda, \omega_L - \omega_\lambda)=
 !!\sum_{S,S'}\frac{d_S^\mu \left(g^{\lambda}_{S,S'}\right)^* \left(d_{S'}^\nu\right)^*}{
 !!(\hbar \omega_L - E_S + i\gamma)\,(\hbar \omega_L - \hbar \omega_\lambda - E_{S'} + i\gamma)}
 !!+\sum_{S,S'}\frac{\left(d_S^\mu\right)^* g^{\lambda}_{S,S'} d_{S'}^\nu}{
 !!(\hbar \omega_L + E_S - i\gamma)\,(\hbar \omega_L - \hbar \omega_\lambda + E_{S'} - i\gamma)}
 !!
 !! Eq. (3) from cited paper 
 !!
 !! where d_S^\mu  
 !! are exciton dipoles (Eq. (4) from cited paper)
 !! g^{\lambda}_{S,S'} are exciton-phonon matrix elements (Eq. (5) from cited paper). 
 !! and E_S are exciton energies.
 !!
 !! The anti-resonant term has conjugated products and reversed
 !! energy signs in the denominators.
 !!
 use pars,           ONLY:SP,cZERO,rZERO
 use units,          ONLY:HA2EV
 use electrons,      ONLY:levels,n_sp_pol
 use R_lattice,      ONLY:bz_samp
 use D_lattice,      ONLY:DL_vol
 use X_m,            ONLY:X_t
 use DIPOLES,        ONLY:DIP_v
 use BS_solvers,     ONLY:BSS_n_eig,BSS_alloc,BSS_free,BS_mat,BSS_eh_table,BSS_eh_table_m1
 use BS,             ONLY:BS_H_dim
 use ELPH,           ONLY:ph_freqs_sq,elph_branches,ph_modes,Q_io_map
 use EXCPH,          ONLY:EXCPH_states,EXCPH_sum,BS_E, &
&                          BSE_alloc,BSE_free,EXCPH_Gkkp,EXCPH_Gkkp_sq,EXCPH_gkkp_free, &
&                          EXCPH_gkkp_alloc,BS_mat_in,BS_mat_out,BSS_eh_table_in, &
&                          BSS_eh_table_m1_in,n_exc_in,n_exc_out, &
&                          BSE_in_alloc,BSE_out_alloc,BSE_in_free, &
&                          k_plus_q_table,l_const_elph,l_abs_elph,l_abs_exc, &
&                          l_elec_only,l_hole_only,EXCPH_kthresh,EXCPH_q
 use RAMAN,          ONLY:RAMAN_omega_grid,RAMAN_n_omega,RAMAN_broadening, &
&                          RAMAN_ph_freq_threshold,RAMAN_npol, &
&                          RAMAN_tensor_1ph_vs_omega_alloc, &
&                          RAMAN_tensor_1ph_vs_omega
 use IO_m,           ONLY:OP_RD_CL,OP_RD,RD_CL,OP_WR,WR_CL,REP,VERIFY,DUMP,NONE
 use IO_int,         ONLY:io_control
 use LIVE_t,         ONLY:live_timing
 use parallel_m,     ONLY:PP_indexes,myid,PP_indexes_reset
 use parallel_int,   ONLY:PP_redux_wait,PARALLEL_index
 use com,            ONLY:msg
 !
 use y_memory_alloc
 !
 implicit none
 !
 type(levels)      ::E
 type(bz_samp)     ::k,q
 type(X_t)         ::X
 !
 ! Work Space
 !
 integer, external     :: io_EXCPH_gkkp
 integer, external     :: io_ELPH
 integer  :: ID_exc_gkkp,ID_elph,ID_gkkp_inline,io_err
 integer  :: elph_branches_save(2)
 integer  :: iw,il,i_alpha,i_beta,i_pol_in,i_pol_out,i_H,i_S
 integer  :: il_idx,nmodes,iq_db
 integer  :: ik_bz,iv,ic,i_sp
 integer  :: i_exc_lo,i_exc_hi
 logical  :: l_first_Gval
 type(PP_indexes) :: px
 real(SP) :: ph_E,broading_Ha,ram_fac
 complex(SP) :: Gval,res_prod,ares_prod
 complex(SP) :: delta_E_S,delta_E_Sp
 complex(SP), allocatable :: dip_mat(:,:)           ! (3, BS_H_dim) — transposed dipoles
 complex(SP), allocatable :: EXC_dip(:,:)           ! (3, i_exc_lo:i_exc_hi)
 complex(SP), allocatable :: outer_res_w(:)         ! (n_omega)
 complex(SP), allocatable :: outer_ares_w(:)        ! (n_omega)
 complex(SP), allocatable :: inner_res_ph_w(:)      ! (n_omega)
 complex(SP), allocatable :: inner_ares_ph_w(:)     ! (n_omega)
 complex(SP), allocatable :: combined_res_w(:)      ! (n_omega) outer*inner resonant
 complex(SP), allocatable :: combined_ares_w(:)     ! (n_omega) outer*inner anti-res
 !
 call section('=','1-phonon Excitonic Raman')
 !
 ! ===================================
 ! Step 1: Load BSE eigenvectors and eigenvalues
 ! ===================================
 !
 ! 'check' reads headers, sets BSS_n_eig, BS_H_dim, L_kind_in/out
 ! BSE_alloc allocates BS_mat(BS_H_dim, BSS_n_eig), BS_E(BSS_n_eig), etc.
 ! 'load' reads eigenvectors (BS_mat), eigenvalues (BS_E), EH table (BSS_eh_table)
 ! TODO TOCHECK 
 ! Do we need Lout?
 !call EXCPH_load_L(1,X,'check','Lout')
 call EXCPH_load_L(1,X,'check','Lin')
 !
 call BSS_alloc()
 call BSE_alloc(k,q)
 call EXCPH_load_L(1,X,'load','Lin')
 !
 !TOCHECK consistency if S' here is the same as S' in the article 
 call msg('sr','BSE Hilbert space dim  :',BS_H_dim)
 call msg('sr','BSE number of eigenstates :',BSS_n_eig)
 call msg('sr','Exciton states S  (emission dipole)  :', EXCPH_states)
 call msg('sr',"Exciton states S' (adsorption dipole)   :", EXCPH_sum)
 !
 ! ===================================
 ! Step 2: Load exciton-phonon matrix elements (once, all modes at Gamma)
 ! ===================================
 !
 ! Section 1: header (checks EXCPH_states, EXCPH_sum, ph_modes, L_kind)
 ! Section 2: data for q=Gamma (EXCPH_Gkkp allocated automatically if needed)
 !
 call io_control(ACTION=OP_RD_CL,COM=REP,SEC=(/1/),MODE=VERIFY,ID=ID_exc_gkkp)
 io_err=io_EXCPH_gkkp(ID_exc_gkkp)
 if (io_err/=0) then
   call msg('sr','[RAMAN] EXCPH_Gkkp database not found. Computing at Gamma on the fly')
   !
   ! Inline Gamma-only EXCPH_Gkkp computation
   ! ==========================================
   ! Q_io_map, K_io_map and elph_branches are already populated by RAMAN_driver
   ! before this subroutine is called (via ELPH_databases_grids_map + io_ELPH).
   !
   n_exc_in  = EXCPH_states(2) - EXCPH_states(1) + 1
   n_exc_out = EXCPH_sum(2)    - EXCPH_sum(1)    + 1
   !
   ! Build inverse BSS table (required by EXCPH_gkkp_eval)
   call build_inverse_BS_eh_table_from_BSS_table(k%nbz)
   !
   ! TOCHECK
   ! Allocate and fill exciton arrays for Gamma
   call BSE_in_alloc(k)
   call BSE_out_alloc()
   !call msg('sr','--------------------------------')
   !call msg('sr','[RAMAN DBG] BS_mat(1,1) Re/Im :',(/real(BS_mat(1,1),SP),aimag(BS_mat(1,1))/))
   !call msg('sr','[RAMAN DBG] BS_mat(2,1) Re/Im :',(/real(BS_mat(2,1),SP),aimag(BS_mat(2,1))/))
   !call msg('sr','[RAMAN DBG] BS_mat(3,1) Re/Im :',(/real(BS_mat(3,1),SP),aimag(BS_mat(3,1))/))
   !call msg('sr','[RAMAN DBG] BS_mat(1,2) Re/Im :',(/real(BS_mat(1,2),SP),aimag(BS_mat(1,2))/))
   !call msg('sr','[RAMAN DBG] BSS_eh_table(1,1:3):',BSS_eh_table(1,1:3))
   !call msg('sr','[RAMAN DBG] BSS_eh_table(2,1:3):',BSS_eh_table(2,1:3))
   !call msg('sr','[RAMAN DBG] BSS_eh_table(3,1:3):',BSS_eh_table(3,1:3))
   !call msg('sr','--------------------------------')
   BS_mat_in(:, EXCPH_states(1):EXCPH_states(2)) = &
&    BS_mat(:, EXCPH_states(1):EXCPH_states(2))
   BS_mat_out(:, EXCPH_sum(1):EXCPH_sum(2))      = &
&    BS_mat(:, EXCPH_sum(1):EXCPH_sum(2))
   BSS_eh_table_in    = BSS_eh_table
   BSS_eh_table_m1_in = BSS_eh_table_m1
   !
   ! k+Gamma=k for all k: trivial k_plus_q table at iq_bz=1
   do ik_bz=1,k%nbz
     k_plus_q_table(ik_bz, 1) = ik_bz
   enddo
   !
   ! Disable all debug/override flags
   l_const_elph = .false. ; l_abs_elph  = .false. ; l_abs_exc  = .false.
   l_elec_only  = .false. ; l_hole_only = .false.
   EXCPH_kthresh = -1.0_SP
   !
   ! Allocate EXCPH_Gkkp, EXCPH_Gkkp_sq, Xi
   call EXCPH_gkkp_alloc()
   !
   ! Open gkkp_expanded and read the Gamma fragment once: it holds ALL the
   ! modes, and EXCPH_gkkp_eval no longer performs I/O internally
   elph_branches_save = elph_branches
   call io_control(ACTION=OP_RD,COM=REP,MODE=DUMP,SEC=(/1/),ID=ID_gkkp_inline)
   io_err=io_ELPH(ID_gkkp_inline,'gkkp_expanded')
   elph_branches = elph_branches_save
   if (io_err/=0) then
     call warning('[RAMAN] Cannot compute inline EXCPH_Gkkp: gkkp_expanded missing.')
     call BSE_in_free() ; YAMBO_FREE(BS_mat_out)
     call EXCPH_gkkp_free() ; call BSS_free() ; call BSE_free()
     return
   endif
   !
   call io_control(ACTION=RD_CL,SEC=(/Q_io_map(1)+1/),ID=ID_gkkp_inline)
   io_err=io_ELPH(ID_gkkp_inline,'gkkp_expanded')
   if (io_err/=0) then
     call warning('[RAMAN] Cannot compute inline EXCPH_Gkkp: error reading the Gamma gkkp fragment.')
     call BSE_in_free() ; YAMBO_FREE(BS_mat_out)
     call EXCPH_gkkp_free() ; call BSS_free() ; call BSE_free()
     return
   endif
   !
   ! Mode loop: parallel over modes, each calls EXCPH_gkkp_eval at Gamma
   ! (the full EXCPH_sum range is passed as the beta slice: modes, not
   ! exciton states, are distributed here)
   call PP_indexes_reset(px)
   call PARALLEL_index(px,uplim=elph_branches(2:2),low_range=elph_branches(1:1))
   !
   call live_timing('EXCPH Gkkp at Gamma',px%n_of_elements(myid+1))
   do il=elph_branches(1),elph_branches(2)
     if (.not.px%element_1D(il)) cycle
     call EXCPH_gkkp_eval(1,1,il,k,q,EXCPH_sum)
     call live_timing(steps=1)
   enddo
   call live_timing()
   call PP_indexes_reset(px)
   !
   call PP_redux_wait(EXCPH_Gkkp)
   call PP_redux_wait(EXCPH_Gkkp_sq)
   !
   !call msg('sr','[RAMAN] max|EXCPH_Gkkp| (inline) :',maxval(abs(EXCPH_Gkkp)))
   !
   ! Write Gamma fragment to disk so future runs skip this step
   YAMBO_ALLOC(EXCPH_q,(q%nbz,3))
   EXCPH_q = rZERO   ! Gamma is at (0,0,0)
   call io_control(ACTION=OP_WR,SEC=(/1/),ID=ID_exc_gkkp)
   io_err=io_EXCPH_gkkp(ID_exc_gkkp)
   if (io_err==0) then
     call io_control(ACTION=WR_CL,SEC=(/2/),ID=ID_exc_gkkp)
     io_err=io_EXCPH_gkkp(ID_exc_gkkp)
     call msg('sr','[RAMAN] EXCPH_Gkkp (Gamma) written to disk')
   endif
   YAMBO_FREE(EXCPH_q)
   io_err=0   ! reset so computation continues
   !
   ! Free auxiliary arrays; EXCPH_Gkkp is kept for the main Raman loop
   call BSE_in_free()
   YAMBO_FREE(BS_mat_out)
   !
 else
   !
   ! DB found on disk: read the Gamma-point data (section 2)
   call io_control(ACTION=OP_RD_CL,COM=NONE,SEC=(/2/),MODE=DUMP,ID=ID_exc_gkkp)
   io_err=io_EXCPH_gkkp(ID_exc_gkkp)
   if (io_err/=0) then
     call warning('[RAMAN] Error reading exciton-phonon data at Gamma.')
     call BSS_free()
     call BSE_free()
     return
   endif
   !
 endif
 !
 !
 call msg('sr','[RAMAN DBG] EXCPH_Gkkp allocated :',allocated(EXCPH_Gkkp))
 if (allocated(EXCPH_Gkkp)) then
   call msg('sr','[RAMAN DBG] EXCPH_Gkkp shape    :',shape(EXCPH_Gkkp))
 !  call msg('sr','[RAMAN DBG] max|EXCPH_Gkkp|     :',maxval(abs(EXCPH_Gkkp)))
 endif
 !
 ! ===================================
 ! Step 3: Compute polarization-resolved exciton dipoles
 ! ===================================
 !
 !
 ! BSS_eh_table(H, 1:5) = (ik_bz, iv, ic, isp_c, isp_v)
 !
 ! We compute for the union of EXCPH_states and EXCPH_sum ranges,
 ! since both sets of exciton states appear in the Raman formula.
 !
 !TOCHECK w murali
 !
 i_exc_lo = min(EXCPH_states(1), EXCPH_sum(1)) 
 i_exc_hi = max(EXCPH_states(2), EXCPH_sum(2))
 !
 YAMBO_ALLOC(EXC_dip,(3,i_exc_lo:i_exc_hi))
 YAMBO_ALLOC(dip_mat,(3,BS_H_dim))
 !
 ! Step 1: rotate all dipoles into dip_mat(3, BS_H_dim).
 ! Storing them contiguously lets the matmul below use stride-1 reads.
 call live_timing('Raman exciton dipoles',BS_H_dim)
 ! BSS_alloc allocates BSSdd_eh_table(BS_H_dim, 5)
 do i_H=1,BS_H_dim
   ik_bz = BSS_eh_table(i_H,1)
   iv    = BSS_eh_table(i_H,2)
   ic    = BSS_eh_table(i_H,3)
   i_sp  = BSS_eh_table(i_H,5)
   call DIPOLE_rotate(ic,iv,ik_bz,i_sp,'DIP_v',k,dip_mat(:,i_H))
   call live_timing(steps=1)
 enddo
 call live_timing()
 !
 ! Step 2: EXC_dip(3, N_S) = dip_mat(3, H) * BS_mat(H, N_S).
 ! matmul is cache-optimal and compiler-mapped to BLAS ZGEMM at -O2/-O3.
 ! Debug: print DIP_v for first H state (compare with Python dip_expanded[0,0,0,:])
 !call msg('sr','[RAMAN DBG] dip_mat(1,1) Re/Im  :',(/real(dip_mat(1,1),SP),aimag(dip_mat(1,1))/))
 !call msg('sr','[RAMAN DBG] dip_mat(2,1) Re/Im  :',(/real(dip_mat(2,1),SP),aimag(dip_mat(2,1))/))
 !call msg('sr','[RAMAN DBG] dip_mat(3,1) Re/Im  :',(/real(dip_mat(3,1),SP),aimag(dip_mat(3,1))/))
 !call msg('sr','[RAMAN DBG] BS_mat(1,S1) Re/Im  :',(/real(BS_mat(1,EXCPH_states(1)),SP),aimag(BS_mat(1,EXCPH_states(1)))/))
 !call msg('sr','[RAMAN DBG] BSS_eh_table(1,1:3) :',BSS_eh_table(1,1:3))
 EXC_dip = matmul(dip_mat, BS_mat(:,i_exc_lo:i_exc_hi))
 YAMBO_FREE(dip_mat)
 !
 !call msg('sr','[RAMAN DBG] max|EXC_dip|        :',maxval(abs(EXC_dip)))
 !call msg('sr','[RAMAN DBG] Re(BS_E(1))   [Ha]:',real(BS_E(1),SP))
 !call msg('sr','[RAMAN DBG] Re(BS_E(end)) [Ha]:',real(BS_E(BSS_n_eig),SP))
 ! Compare element-by-element with Python ex_dip[:,0]
 i_S = EXCPH_states(1)
 !call msg('sr','[RAMAN DBG] EXC_dip(1,S1) Re/Im:',(/real(EXC_dip(1,i_S),SP),aimag(EXC_dip(1,i_S))/))
 !call msg('sr','[RAMAN DBG] EXC_dip(2,S1) Re/Im:',(/real(EXC_dip(2,i_S),SP),aimag(EXC_dip(2,i_S))/))
 !call msg('sr','[RAMAN DBG] EXC_dip(3,S1) Re/Im:',(/real(EXC_dip(3,i_S),SP),aimag(EXC_dip(3,i_S))/))
 !call msg('sr','[RAMAN DBG] BS_E(S1)      [Ha]:',real(BS_E(i_S),SP))
 !call msg('sr','[RAMAN DBG] |BS_mat(1,S1)|     :',abs(BS_mat(1,i_S)))
 !call msg('sr','[RAMAN DBG] |BS_mat(2,S1)|     :',abs(BS_mat(2,i_S)))
 !call msg('sr','--------------------------------')
 !call msg('sr','[RAMAN DBG] norm BS_mat(:,1)    :',sum(abs(BS_mat(:,1))**2))
 !call msg('sr','[RAMAN DBG] BS_E(1:5)      [Ha]:',real(BS_E(1:5),SP))
 !call msg('sr','[RAMAN DBG] |EXC_dip(:,1)|     :',abs(EXC_dip(:,1)))
 !call msg('sr','[RAMAN DBG] |EXC_dip(:,2)|     :',abs(EXC_dip(:,2)))
 !call msg('sr','[RAMAN DBG] |EXC_dip(:,3)|     :',abs(EXC_dip(:,3)))
 !
 ! ===================================
 ! Step 4: Setup computation parameters
 ! ===================================
 !
 ! Read ELPH database to populate ph_freqs_sq, Q_io_map, elph_branches.
 ! This is required because RAMAN_oneph_exc may run before RAMAN_oneph_ip
 ! which is the only other place io_ELPH is called.
 ! Two-step read: section 1 = header (Q_io_map etc.),
 !                section iq_db+1 = Gamma fragment (ph_freqs_sq).
 !
 elph_branches_save = elph_branches
 ! Step 4a: header
 call io_control(ACTION=OP_RD,COM=REP,MODE=DUMP,SEC=(/1/),ID=ID_elph)
 io_err=io_ELPH(ID_elph,'gkkp_expanded')
 if (io_err/=0) call error('[RAMAN] gkkp_expanded database not found')
 elph_branches = elph_branches_save
 !
 nmodes = elph_branches(2) - elph_branches(1) + 1
 iq_db  = Q_io_map(1)   ! Gamma point in ELPH database
 !
 ! Step 4b: Gamma fragment -- populates ph_freqs_sq(iq_db,:)
 ! 'no_matrix_elements' skips the large dVc arrays (not needed here)
 call io_control(ACTION=RD_CL,SEC=(/iq_db+1/),ID=ID_elph)
 io_err=io_ELPH(ID_elph,'gkkp_expanded no_matrix_elements')
 if (io_err/=0) call error('[RAMAN] Error reading ph_freqs_sq from gkkp_expanded')
 !
 !call msg('sr','[RAMAN DBG exc] ph_freqs_sq(iq_db,1) :',ph_freqs_sq(iq_db,1))
 !call msg('sr','[RAMAN DBG exc] max|ph_freqs_sq|      :',maxval(abs(ph_freqs_sq)))
 !
 broading_Ha = RAMAN_broadening / 2.0_SP
 ram_fac = 1.0_SP / real(k%nbz,SP) / sqrt(DL_vol)
 !
 call msg('sr','Number of phonon modes    :',nmodes)
 call msg('sr','Number of omega_L points  :',RAMAN_n_omega)
 !
 ! Allocate output tensor
 call RAMAN_tensor_1ph_vs_omega_alloc(RAMAN_n_omega,nmodes)
 !
 ! Allocate omega-sized work arrays for denominator precomputation
 !
 YAMBO_ALLOC(outer_res_w,(RAMAN_n_omega))
 YAMBO_ALLOC(outer_ares_w,(RAMAN_n_omega))
 YAMBO_ALLOC(inner_res_ph_w,(RAMAN_n_omega))
 YAMBO_ALLOC(inner_ares_ph_w,(RAMAN_n_omega))
 YAMBO_ALLOC(combined_res_w,(RAMAN_n_omega))
 YAMBO_ALLOC(combined_ares_w,(RAMAN_n_omega))
 !
 ! ===================================
 ! Step 5: Main computation loop
 ! ===================================
 !
 ! Loop order: modes (outer, parallel) -> S -> S' -> omega (innermost)
 !
 ! For each (S, S', mode) combination:
 !   res_prod  = conjg(d_a(S)) * G(S',S) * d_b(S')         [omega-independent]
 !   ares_prod = conjg(res_prod)                             [exact identity]
 !
 !    \tilde{M}^{\lambda}_{\mu\nu}(iw) += res_prod  / [(omega - E_S + i*eta)(omega - E_{S'} - omega_nu + i*eta)]
 !               + ares_prod / [(omega + E_S - i*eta)(omega + E_{S'} - omega_nu - i*eta)]
 !
 l_first_Gval=.true.
 call PP_indexes_reset(px)
 call PARALLEL_index(px,uplim=elph_branches(2:2),low_range=elph_branches(1:1))
 !
 call live_timing('Raman 1ph exc',px%n_of_elements(myid+1))
 !
 do il=elph_branches(1),elph_branches(2)
   !
   if (.not.px%element_1D(il)) cycle
   !
   ph_E = sqrt(abs(ph_freqs_sq(iq_db,il)))
   il_idx = il - elph_branches(1) + 1
   !
   if (ph_E < RAMAN_ph_freq_threshold) then
     call live_timing(steps=1)
     cycle
   endif
   !
   ! Loop over incoming exciton states S (EXCPH_states range)
   !
   do i_alpha=EXCPH_states(1),EXCPH_states(2)
     !
     ! Precompute outer denominators for all omega (once per S)
     ! delta_E_S = E_S - i*eta
     !
     delta_E_S = cmplx(real(BS_E(i_alpha),SP),-broading_Ha,SP)
     !
     do iw=1,RAMAN_n_omega
       outer_res_w(iw)  = 1.0_SP / (RAMAN_omega_grid(iw) - delta_E_S)
       outer_ares_w(iw) = 1.0_SP / (RAMAN_omega_grid(iw) + delta_E_S)
     enddo
     !
     ! Loop over scattered exciton states S' (EXCPH_sum range)
     !
     do i_beta=EXCPH_sum(1),EXCPH_sum(2)
       !
       ! Precompute inner denominators for all omega (once per S')
       ! delta_E_Sp = E_{S'} - i*eta
       !
       delta_E_Sp = cmplx(real(BS_E(i_beta),SP),-broading_Ha,SP)
       !
       do iw=1,RAMAN_n_omega
         inner_res_ph_w(iw)  = 1.0_SP / (RAMAN_omega_grid(iw) - delta_E_Sp - ph_E)
         inner_ares_ph_w(iw) = 1.0_SP / (RAMAN_omega_grid(iw) + delta_E_Sp - ph_E)
       enddo
       !
       ! Exciton-phonon matrix element (omega-independent scalar)
       !
       ! EXCPH_Gkkp(il, i_beta, i_alpha) = g_{S',S} = <S'|dV|S>
       ! (i_beta=S' is bra/outer index, i_alpha=S is ket/inner index)
       !Gval = EXCPH_Gkkp(il, i_beta, i_alpha)
       !TOCHECK TODO
       Gval = EXCPH_Gkkp(il, i_alpha, i_beta)
       !
       ! Precompute combined denominators once per (i_alpha,i_beta) pair.
       ! outer_res_w * inner_res_ph_w is pol-independent; precomputing it
       ! avoids (RAMAN_npol^2 - 1) redundant products per omega point.
       do iw=1,RAMAN_n_omega
         combined_res_w(iw)  = outer_res_w(iw)  * inner_res_ph_w(iw)
         combined_ares_w(iw) = outer_ares_w(iw) * inner_ares_ph_w(iw)
       enddo
       !
       !DEBUG DBG TODELETE
       !if (l_first_Gval) then
       !  call msg('sr','[RAMAN DBG exc] first il,alpha,beta:',(/il,i_alpha,i_beta/))
       !  call msg('sr','[RAMAN DBG exc] ph_E (Ha)         :',ph_E)
       !  call msg('sr','[RAMAN DBG exc] |Gval|            :',abs(Gval))
       !  call msg('sr','[RAMAN DBG exc] |EXC_dip(1,alpha)|:',abs(EXC_dip(1,i_alpha)))
       !  call msg('sr','[RAMAN DBG exc] |EXC_dip(1,beta)| :',abs(EXC_dip(1,i_beta)))
       !  call msg('sr','[RAMAN DBG exc] |outer_res_w(1)|  :',abs(outer_res_w(1)))
       !  call msg('sr','[RAMAN DBG exc] |inner_res_w(1)|  :',abs(inner_res_ph_w(1)))
       !  l_first_Gval=.false.
       !endif
       ! Polarization loops with omega innermost
       !
       do i_pol_in=1,RAMAN_npol
         do i_pol_out=1,RAMAN_npol
           !
           ! Resonant:  conjg(d_a(S)) * conjg(g_{S,S'}) * d_b(S')
           !            Python: dipS_res[a,S] * conj(ex_ph[S',S]) * dipSp_res[b,S']
           ! Anti-res:  d_a(S) * g_{S,S'} * conjg(d_b(S')) = conjg(res_prod)
           !            Python: dipS_ares[a,S] * ex_ph[S',S] * dipSp_ares[b,S']
           !
           res_prod  = conjg(EXC_dip(i_pol_in,i_alpha)) * conjg(Gval) &
&                      * EXC_dip(i_pol_out,i_beta)
           ares_prod = conjg(res_prod)
           !
           if (i_pol_in==1.and.i_pol_out==1.and.i_alpha==EXCPH_states(1).and. &
&              i_beta==EXCPH_sum(1).and..not.l_first_Gval) then
             call msg('sr','[RAMAN DBG exc] |res_prod| (1st)  :',abs(res_prod))
             call msg('sr','[RAMAN DBG exc] |incr iw=1|        :', &
&              abs(res_prod*combined_res_w(1)+ares_prod*combined_ares_w(1)))
           endif
           !
           do iw=1,RAMAN_n_omega
             RAMAN_tensor_1ph_vs_omega(iw,il_idx,i_pol_in,i_pol_out) = &
&              RAMAN_tensor_1ph_vs_omega(iw,il_idx,i_pol_in,i_pol_out) &
&              + res_prod * combined_res_w(iw) + ares_prod * combined_ares_w(iw)
           enddo
           !
         enddo
       enddo
       !
     enddo ! i_beta (S')
     !
   enddo ! i_alpha (S)
   !
   !
   call msg('sr','[RAMAN DBG exc] il, max|tensor| before Stokes:', &
&      (/real(il,SP), maxval(abs(RAMAN_tensor_1ph_vs_omega(:,il_idx,:,:)))/)) 
   ! Apply Stokes factor and prefactor (per mode, sweep omega)
   !
   do iw=1,RAMAN_n_omega
     RAMAN_tensor_1ph_vs_omega(iw,il_idx,:,:) = &
&      RAMAN_tensor_1ph_vs_omega(iw,il_idx,:,:) &
&      * sqrt(abs(RAMAN_omega_grid(iw) - ph_E)/RAMAN_omega_grid(iw)) * ram_fac
!TOCHECK murali has division article has multiplication
!&      * sqrt(abs(RAMAN_omega_grid(iw) - ph_E)*RAMAN_omega_grid(iw)) * ram_fac
   enddo
   !
   call live_timing(steps=1)
   !
 enddo ! il (modes)
 !
 ! ===================================
 ! Step 6: Reduce and cleanup
 ! ===================================
 !
 call PP_redux_wait(RAMAN_tensor_1ph_vs_omega)
 !
 !call msg('sr','[RAMAN DBG exc] max|tensor| after reduce:', &
!&   maxval(abs(RAMAN_tensor_1ph_vs_omega)))
 call live_timing()
 !
 call PP_indexes_reset(px)
 !
 YAMBO_FREE(outer_res_w)
 YAMBO_FREE(outer_ares_w)
 YAMBO_FREE(inner_res_ph_w)
 YAMBO_FREE(inner_ares_ph_w)
 YAMBO_FREE(combined_res_w)
 YAMBO_FREE(combined_ares_w)
 YAMBO_FREE(EXC_dip)
 !
 call EXCPH_gkkp_free()
 call BSS_free()
 call BSE_free()
 !
end subroutine RAMAN_oneph_exc
