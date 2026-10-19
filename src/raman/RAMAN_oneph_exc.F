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
 use pars,           ONLY:SP,cZERO,cONE, cI
 use units,          ONLY:HA2EV
 use electrons,      ONLY:levels,n_sp_pol
 use R_lattice,      ONLY:bz_samp
 use D_lattice,      ONLY:DL_vol
 use X_m,            ONLY:X_t, global_gauge
 use DIPOLES,        ONLY:DIP_v
 use BS_solvers,     ONLY:BSS_n_eig,BSS_alloc,BSS_free,BS_mat,BSS_eh_table
 use BS,             ONLY:BS_H_dim
 use ELPH,           ONLY:ph_freqs_sq,elph_branches,ph_modes,Q_io_map
 use EXCPH,          ONLY:EXCPH_states,EXCPH_sum,BS_E, &
&                          BSE_alloc,BSE_free,EXCPH_Gkkp,EXCPH_gkkp_free, &
&                          l_EXCPH_Gamma_only
 use RAMAN,          ONLY:RAMAN_omega_grid,RAMAN_n_omega,RAMAN_broadening, &
&                          RAMAN_dr,RAMAN_der,RAMAN_damping,RAMAN_damping_setup,RAMAN_dm_flat, &
&                          RAMAN_ph_freq_threshold,RAMAN_npol, &
&                          RAMAN_tensor_1ph_vs_omega_alloc, &
&                          RAMAN_tensor_1ph_vs_omega
 use IO_m,           ONLY:OP_RD_CL,OP_RD,RD_CL,OP_WR_CL,REP,VERIFY,DUMP,NONE
 use IO_int,         ONLY:io_control
 use LIVE_t,         ONLY:live_timing
 use parallel_m,     ONLY:PP_indexes,myid,PP_indexes_reset,master_cpu
 use parallel_int,   ONLY:PP_redux_wait,PARALLEL_index
 use com,            ONLY:msg
 use wrapper,        ONLY:M_by_M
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
 integer, external     :: io_RAMAN_1ph_exc
 integer  :: ID_exc_gkkp,ID_elph,ID_raman,io_err
 integer  :: elph_branches_save(2)
 integer  :: iw,il,i_alpha,i_beta,i_H,i_S, i
 integer  :: il_idx,nmodes,iq_db
 integer  :: ik_bz,iv,ic,i_sp
 integer  :: i_exc_lo,i_exc_hi
 type(PP_indexes) :: px
 real(SP) :: ph_E,ram_fac
 complex(SP), allocatable :: dip_mat(:,:)           ! (3, BS_H_dim) — transposed dipoles
 complex(SP), allocatable :: EXC_dip(:,:)           ! (3, i_exc_lo:i_exc_hi)
 !
 ! S,S' double sum 
 !
 complex(SP), allocatable :: Kmat(:,:)              ! (N_S,  N_Sp)  conjg(g_{S,S'}) for mode il
 complex(SP), allocatable :: P_res(:,:),P_ares(:,:) ! (N_S,  np)    S-side  dipole x denominator
 complex(SP), allocatable :: Q_res(:,:),Q_ares(:,:) ! (N_Sp, np)    S'-side dipole x denominator
 complex(SP), allocatable :: T_res(:,:),T_ares(:,:) ! (N_S,  np)    Kmat . Q intermediate
 complex(SP) :: M_res(3,3),M_ares(3,3)              ! per-(mode,omega) 3x3 tensor blocks
 complex(SP) :: o_res,o_ares,i_res,i_ares,dES,dESp  ! scalar denominators
 integer     :: N_S,N_Sp,np,a_idx,b_idx,ip
 !
 ! Energy dependent damping: one half-width per exciton (see RAMAN_damping)
 !
 real(SP),    allocatable :: eta_S(:),eta_Sp(:)     ! (N_S) , (N_Sp)
 complex(SP), allocatable :: dES_arr(:),dESp_arr(:) ! (N_S) , (N_Sp)  E - i*eta
 integer     :: n_below,n_ramp,n_above
 !
 call section('=','1-phonon Excitonic Raman')
 !
 ! ===================================
 ! Step 0: ensure the exc-ph DB exists
 ! ===================================
 !
 ! If ndb.excph_gkkp is missing, compute it at Gamma with the standard
 ! exc-ph driver (single code path with the all-q runlevel). The driver
 ! is called BEFORE any Raman allocation on purpose: it is fully
 ! self-contained (it allocates, writes the Gamma fragment to disk and
 ! frees all its memory). The fragment is read back in Step 2 below.
 !
 call io_control(ACTION=OP_RD_CL,COM=REP,SEC=(/1/),MODE=VERIFY,ID=ID_exc_gkkp)
 io_err=io_EXCPH_gkkp(ID_exc_gkkp)
 if (io_err/=0) then
   call msg('sr','[RAMAN] EXCPH_Gkkp DB not found: computing it at Gamma via EXCPH_gkkp_driver')
   l_EXCPH_Gamma_only=.true.
   call EXCPH_gkkp_driver(E,k,q,X)
   l_EXCPH_Gamma_only=.false.
 endif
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
 ! Section 2: data for q=Gamma (EXCPH_Gkkp allocated automatically on read).
 ! The header was verified in Step 0 (and written by the driver if the DB
 ! was computed there).
 !
 call io_control(ACTION=OP_RD_CL,COM=NONE,SEC=(/2/),MODE=DUMP,ID=ID_exc_gkkp)
 io_err=io_EXCPH_gkkp(ID_exc_gkkp)
 if (io_err/=0) then
   call warning('[RAMAN] Error reading exciton-phonon data at Gamma.')
   call BSS_free()
   call BSE_free()
   return
 endif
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
   !Account for both gauges 
   call DIPOLE_rotate(ic,iv,ik_bz,i_sp,"DIP_iR",k,dip_mat(:,i_H))
   call live_timing(steps=1)
 enddo
 call live_timing()
 !
 ! Step 2: EXC_dip(3, N_S) = dip_mat(3, H) * BS_mat(H, N_S).
 EXC_dip = matmul(dip_mat, BS_mat(:,i_exc_lo:i_exc_hi))
 ! Velocity gauge rescaling is applied after RAMAN_damping_setup (Step 4)
 YAMBO_FREE(dip_mat)
 !
 i_S = EXCPH_states(1)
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
 ! Damping parameters (flat RamanBroad fallback + validation)
 !
 call RAMAN_damping_setup()
 ! PHYSICAL REVIEW B 95, 155203 (2017)
 ! https://arxiv.org/abs/1701.06326
 ! Velocity gauge exciton dipoles
 !  constant damping (RamanBroad) :  Eq. 61,  -i x E
 !  adaptive damping (RamanDmRange): Eq. 55,  -i x (E-i*eta) on the creation vertex (conj(EXC_dip) slots),
 !                                   its conjugate (E+i*eta) on the destruction vertex (EXC_dip slots)
 !
 if (trim(global_gauge)=='velocity') then
   do i=1,3
     if (RAMAN_dm_flat) then
       EXC_dip(i,:) = -cI* EXC_dip(i,:) * real(BS_E(i_exc_lo:i_exc_hi),SP)
     else
       EXC_dip(i,:) = -cI* EXC_dip(i,:) * cmplx(real(BS_E(i_exc_lo:i_exc_hi),SP), &
&                     RAMAN_damping(real(BS_E(i_exc_lo:i_exc_hi),SP)),SP)
     endif
   enddo
 endif
 !
 ram_fac = 1.0_SP / real(k%nbz,SP) / sqrt(DL_vol)
 !
 call msg('sr','Number of phonon modes    :',nmodes)
 call msg('sr','Number of omega_L points  :',RAMAN_n_omega)
 !
 ! Allocate output tensor
 call RAMAN_tensor_1ph_vs_omega_alloc(RAMAN_n_omega,nmodes)
 !
 ! Allocate GEMM work matrices.
 !   N_S  = number of incoming  exciton states S  [EXCPH_states]
 !   N_Sp = number of scattered exciton states S' [EXCPH_sum]
 !   np   = number of polarization directions
 !
 N_S  = EXCPH_states(2) - EXCPH_states(1) + 1
 N_Sp = EXCPH_sum(2)    - EXCPH_sum(1)    + 1
 np   = RAMAN_npol
 YAMBO_ALLOC(Kmat,(N_S,N_Sp))
 YAMBO_ALLOC(P_res,(N_S,np))
 YAMBO_ALLOC(P_ares,(N_S,np))
 YAMBO_ALLOC(Q_res,(N_Sp,np))
 YAMBO_ALLOC(Q_ares,(N_Sp,np))
 YAMBO_ALLOC(T_res,(N_S,np))
 YAMBO_ALLOC(T_ares,(N_S,np))
 !
 YAMBO_ALLOC(eta_S,(N_S))
 YAMBO_ALLOC(eta_Sp,(N_Sp))
 YAMBO_ALLOC(dES_arr,(N_S))
 YAMBO_ALLOC(dESp_arr,(N_Sp))
 !
 eta_S (:)=RAMAN_damping(real(BS_E(EXCPH_states(1):EXCPH_states(2)),SP))
 eta_Sp(:)=RAMAN_damping(real(BS_E(EXCPH_sum(1)   :EXCPH_sum(2)   ),SP))
 !
 dES_arr (:)=cmplx(real(BS_E(EXCPH_states(1):EXCPH_states(2)),SP),-eta_S (:),SP)
 dESp_arr(:)=cmplx(real(BS_E(EXCPH_sum(1)   :EXCPH_sum(2)   ),SP),-eta_Sp(:),SP)
 !
 n_below=count(real(BS_E(i_exc_lo:i_exc_hi),SP)<=RAMAN_der(1))
 n_above=count(real(BS_E(i_exc_lo:i_exc_hi),SP)>=RAMAN_der(2))
 n_ramp =(i_exc_hi-i_exc_lo+1)-n_below-n_above
 !
 call msg('sr','Damping ramp E1,E2   [eV] :',RAMAN_der*HA2EV)
 call msg('sr','Damping FWHM E1,E2   [eV] :',RAMAN_dr*HA2EV)
 call msg('sr','Damping HWHM min,max [eV] :',&
&  (/min(minval(eta_S),minval(eta_Sp)),max(maxval(eta_S),maxval(eta_Sp))/)*HA2EV)
 call msg('sr','Excitons below/in/above   :',(/n_below,n_ramp,n_above/))
 !
 ! ===================================
 ! Step 5: Main computation loop
 ! ===================================
 !
 ! Loop order: modes (outer, MPI-parallel) -> build Kmat -> omega.
 ! The S,S' double sum is evaluated per (mode,omega) as the matrix
 ! sandwich  M = P^T K Q  via GEMM (see raman_exc_gemm_plan.md).
 !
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
   ! ---------------------------------------------------------------
   ! GEMM form of the S,S' double sum (see raman_exc_gemm_plan.md).
   !
   ! Build the contiguous per-mode matrix  Kmat(S,S') = conjg(g_{S,S'})
   ! [same element as the old scalar EXCPH_Gkkp(il,i_alpha,i_beta)], then
   ! for each omega assemble the (state x pol) factor matrices and evaluate
   !     M_res  = P_res^T  ( Kmat        . Q_res  )
   !     M_ares = P_ares^T ( conjg(Kmat) . Q_ares )
   ! The antiresonant K = conjg(Kmat) is applied without a second copy via
   ! the identity  conjg(Kmat).Q = conjg( Kmat . conjg(Q) ).
   ! ---------------------------------------------------------------
   !
   do b_idx=1,N_Sp
     i_beta = EXCPH_sum(1) + b_idx - 1
     do a_idx=1,N_S
       i_alpha = EXCPH_states(1) + a_idx - 1
       Kmat(a_idx,b_idx) = conjg(EXCPH_Gkkp(il,i_alpha,i_beta))
     enddo
   enddo
   !
   do iw=1,RAMAN_n_omega
     !
     ! S-side factors:
     !   P_res(S,a)  = conjg(d_a(S)) / (w - E_S + i*eta)
     !   P_ares(S,a) =       d_a(S)  / (w + E_S - i*eta)
     !
     do a_idx=1,N_S
       i_alpha = EXCPH_states(1) + a_idx - 1
       dES    = dES_arr(a_idx)
       o_res  = 1.0_SP / (RAMAN_omega_grid(iw) - dES)
       o_ares = 1.0_SP / (RAMAN_omega_grid(iw) + dES)
       do ip=1,np
         P_res(a_idx,ip)  = conjg(EXC_dip(ip,i_alpha)) * o_res
         P_ares(a_idx,ip) =       EXC_dip(ip,i_alpha)  * o_ares
       enddo
     enddo
     !
     ! S'-side factors:
     !   Q_res(S',b)  =       d_b(S')  / (w - E_S' - w_ph + i*eta)
     !   Q_ares(S',b) = conjg(d_b(S')) / (w + E_S' - w_ph - i*eta)
     !
     do b_idx=1,N_Sp
       i_beta = EXCPH_sum(1) + b_idx - 1
       dESp   = dESp_arr(b_idx)
       i_res  = 1.0_SP / (RAMAN_omega_grid(iw) - dESp - ph_E)
       i_ares = 1.0_SP / (RAMAN_omega_grid(iw) + dESp - ph_E)
       do ip=1,np
         Q_res(b_idx,ip)  =       EXC_dip(ip,i_beta)  * i_res
         Q_ares(b_idx,ip) = conjg(EXC_dip(ip,i_beta)) * i_ares
       enddo
     enddo
     !
     ! Resonant:  T_res = Kmat . Q_res ;  M_res = P_res^T . T_res
     !
     call M_by_M('N','N',N_S,np,N_Sp,cONE,Kmat, N_S,Q_res,N_Sp,cZERO,T_res,N_S)
     call M_by_M('T','N',np, np,N_S, cONE,P_res,N_S,T_res,N_S, cZERO,M_res,3)
     !
     ! Antiresonant: conjg(Kmat).Q_ares = conjg( Kmat . conjg(Q_ares) )
     !
     Q_ares = conjg(Q_ares)
     call M_by_M('N','N',N_S,np,N_Sp,cONE,Kmat,  N_S,Q_ares,N_Sp,cZERO,T_ares,N_S)
     T_ares = conjg(T_ares)
     call M_by_M('T','N',np, np,N_S, cONE,P_ares,N_S,T_ares,N_S, cZERO,M_ares,3)
     !
     RAMAN_tensor_1ph_vs_omega(iw,il_idx,1:np,1:np) =            &
&      RAMAN_tensor_1ph_vs_omega(iw,il_idx,1:np,1:np)            &
&      + M_res(1:np,1:np) + M_ares(1:np,1:np)
     !
   enddo
   !
   ! Apply Stokes factor and prefactor (per mode, sweep omega)
   !
   if (trim(global_gauge)=='length') then
   do iw=1,RAMAN_n_omega
     RAMAN_tensor_1ph_vs_omega(iw,il_idx,:,:) = &
&      RAMAN_tensor_1ph_vs_omega(iw,il_idx,:,:) &
&      * sqrt(abs(RAMAN_omega_grid(iw) - ph_E)*RAMAN_omega_grid(iw)) * abs(RAMAN_omega_grid(iw) - ph_E)*RAMAN_omega_grid(iw)  * ram_fac
   !\omega_D*\omega_L^3 of Yang Hao (length)
   enddo
   else if (trim(global_gauge)=='velocity'.and.RAMAN_dm_flat) then
   do iw=1,RAMAN_n_omega
     RAMAN_tensor_1ph_vs_omega(iw,il_idx,:,:) = &
&      RAMAN_tensor_1ph_vs_omega(iw,il_idx,:,:) &
&      * sqrt(abs(cmplx(RAMAN_omega_grid(iw) - ph_E,RAMAN_broadening/2._SP,SP)) &
&            /abs(cmplx(RAMAN_omega_grid(iw)       ,RAMAN_broadening/2._SP,SP))) * ram_fac
   !frac{|\omega_D+i\eta|}{|\omega_L+i\eta|}, constant damping
   enddo
   else if (trim(global_gauge)=='velocity') then
   do iw=1,RAMAN_n_omega
     RAMAN_tensor_1ph_vs_omega(iw,il_idx,:,:) = &
&      RAMAN_tensor_1ph_vs_omega(iw,il_idx,:,:) &
&      * sqrt(abs(RAMAN_omega_grid(iw) - ph_E)/RAMAN_omega_grid(iw)) * ram_fac
   !frac{\omega_D}{\omega_L}, adaptive damping
   enddo
   endif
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
 ! Store the tensor (+ BS_bands) in ndb.raman_1ph_exc so that a later
 ! RamanIPExc run can skip this BSE pass (see RAMAN_oneph_ipexc)
 !
 if (master_cpu) then
   call io_control(ACTION=OP_WR_CL,COM=REP,SEC=(/1,2/),ID=ID_raman)
   io_err=io_RAMAN_1ph_exc(ID_raman)
   if (io_err/=0) call warning('[RAMAN] Error writing ndb.raman_1ph_exc')
 endif
 !
 YAMBO_FREE(Kmat)
 YAMBO_FREE(P_res)
 YAMBO_FREE(P_ares)
 YAMBO_FREE(Q_res)
 YAMBO_FREE(Q_ares)
 YAMBO_FREE(T_res)
 YAMBO_FREE(T_ares)
 YAMBO_FREE(eta_S)
 YAMBO_FREE(eta_Sp)
 YAMBO_FREE(dES_arr)
 YAMBO_FREE(dESp_arr)
 YAMBO_FREE(EXC_dip)
 !
 call EXCPH_gkkp_free()
 call BSS_free()
 call BSE_free()
 !
end subroutine RAMAN_oneph_exc
