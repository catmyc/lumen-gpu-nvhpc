!
! License-Identifier: GPL
!
! Copyright (C) 2006 The Yambo Team
!
! Authors (see AUTHORS file for details): AM DS AF
!
! headers
!
#include<dev_defs.h>
#include<y_memory.h>
!
!> Build the BSE kernel in the e-h transition space.
!>
!> \f[ K = \langle 2\bar v - W\rangle \quad (n_{\rm spin}=1), \qquad K=\langle \bar v - W\rangle \quad (n_{\rm spin}>1) \f]
!> The routine loops over the kernel blocks (`BS_blk`, created by `K_blocks`) and fills them with
!> \f[ K^{\rm x}_{(vck)(v'c'k')} = \frac{4\pi}{V\,N_q}\sum_{G}\frac{\rho^*_{vck}(G)\,\rho_{v'c'k'}(G)}{|q+G|^2},\qquad
!>     K^{\rm c}_{(vck)(v'c'k')} = -\frac{4\pi}{V\,N_q}\sum_{GG'} \rho^*_{cc'}(k-k',G)\, W_{GG'}(k-k')\,\rho_{vv'}(k-k',G') \f]
!> (prefactor `Co`), where \f$\rho\f$ are the oscillators and \f$W\f$ the static screened interaction
!> (`K_screened_interaction`). The \f$G\f$-sums are performed by the exchange and correlation kernels
!> (`K_exchange_kernel`, `K_correlation_kernel_*`), or by the
!> TDDFT/ALDA kernel when `BS_K_is_ALDA` is set.
!>
!> Evaluation of the matrix elements of a block
!>
!> By default the exchange, the G-space ALDA and the correlation matrix elements of a block are
!> computed for the whole block at once with a single matrix product (`K_kernel_batched`, i.e.
!> `K_exchange_batched`, `K_tddft_batched` or `K_correlation_batched`) and then stored in the block
!> (`K_block_assemble`). The input flag `KernelNoBatch` selects instead the evaluation element by
!> element (`K_kernel_default`). The batched evaluation is not used for the ALDA kernel when
!> `n_sp_pol=2` or when the G-space sums are not requested, and not for the correlation kernel of the
!> magnons.
!>
!> Correlation: algorithm and degenerate sub-spaces
!>
!> The correlation oscillators are built with the standard algorithm (`K_correlation_collisions_std`)
!> unless the direct one is requested with the input flag `ImposeDirAlg` (`K_correlation_collisions_dir`).
!> With the standard algorithm the oscillators are evaluated in the degenerate sub-spaces of the bands
!> using the phase matrices computed by `K_WF_phases`, which are applied in the batched
!> kernel by summing the terms of a degenerate group into the oscillator columns before the
!> contraction with \f$W\f$, and in the element-by-element kernel term by term.
!> The input flag `SkipPhases` discards the phase matrices (`WF_phase=-99`): the oscillators are then
!> evaluated directly with the symmetry S' of each pair. It is a diagnostic switch, and does not
!> select a faster or a more accurate evaluation.
!>
!> The kernel can be computed in memory, written to / read from disk (`BSK_IO_mode`, `l_BSE_restart`)
!> and restarted when only a partial kernel is found. A cutoff `BS_K_cutoff` may be applied to the matrix elements.
!> The resonant, coupling and anti-resonant blocks are controlled by `BS_res_K_*`/`BS_cpl_K_*`.
!>
!> @param[in]    iq    Index of the transferred momentum.
!> @param[in]    Ken   Energy levels.
!> @param[in]    Xk    Brillouin-zone sampling.
!> @param[in]    q     Transferred-momentum sampling.
!> @param[inout] X     Static screening (\f$\epsilon^{-1}\f$) used to build \f$W\f$.
!> @param[in]    Xw    Frequency descriptor of the screening.
!> @param[inout] W_bss Frequency grid of the BSE spectra.
subroutine K_kernel(iq,Ken,Xk,q,X,Xw,W_bss)
 !
 ! K = <2V-W> for n_spin=1; K=<V-W> for n_spin>1
 !
 use pars,          ONLY:SP,schlen,pi,cZERO,cI
 use LOGO,          ONLY:pickup_a_random
 use drivers,       ONLY:l_bs_fxc,l_tddft,l_rim_w
 use frequency,     ONLY:w_samp
 use electrons,     ONLY:levels,spin_occ,spin,n_spin,n_spinor,n_sp_pol
 use FFT_m,         ONLY:fft_size
 use gpu_m,         ONLY:have_gpu
 use interfaces,    ONLY:WF_load,WF_free,eval_G_minus_G,TDDFT_ALDA_eh_space_R_kernel
 use D_lattice,     ONLY:nsym,DL_vol,S_contains_TR,i_space_inv,sop_inv,sop_tab,&
&                        non_symmorphic_syms
 use R_lattice,     ONLY:qindx_X,bz_samp,rl_sop,&
&                        qindx_B,qindx_B_max,RIM_W,RIM_W_d,&
&                        RIM_ng,RIM_W_is_diagonal,RIM_W_ng
 use vec_operate,   ONLY:c2a
 use com,           ONLY:msg
 use stderr,        ONLY:intc
 use LIVE_t,        ONLY:live_timing
 use X_m,           ONLY:X_t
 use interfaces,    ONLY:el_density_and_current
 use QP_m,          ONLY:QP_ng_Vxc
 use BS_solvers,    ONLY:BSS_kernel_last_stored_block,load_Diago
 use BS,            ONLY:BS_bands,BS_res_K_corr,BS_W,BS_W_is_diagonal,BS_ID,&
&                        BS_res_K_exchange,BS_Block_size,l_BSE_kernel_full,BS_n_g_W,&
&                        O_ng,BS_n_g_exch,BS_n_g_fxc,BS_identifier,BS_LiveTiming_steps,&
&                        BS_K_dim,BS_K_is_ALDA,BS_K_coupling,BS_cpl_K_exchange,&
&                        BS_cpl_K_corr,K_EXCH_collision,K_CORR_collision,&
&                        WF_phase,WF_phase_mat,WF_phase_grp,WF_phase_idG,WF_phase_dG_list,WF_phase_dG_map,DEV_VAR(WF_phase_dG_map),n_BS_blks,BS_blk,BS_T_grp,BSK_IO_mode,BSK_IO_sum_value,&
&                        BS_nT_grps,BS_n_eh_spaces,BS_K_has_been_calculated_loaded,&
&                        l_BSE_minimize_memory,l_BSE_restart,l_BSE_kernel_complete,&
&                        BS_perturbative_SOC,BS_K_cutoff,BS_max_val,l_BS_magnons,&
&                        l_BS_ares_from_res
 use collision_el,  ONLY:elemental_collision_free
 use IO_int,        ONLY:io_control
 use IO_m,          ONLY:REP,OP_WR,RD,WR,WR_CL,OP_APP,io_BS_K,deliver_IO_error_message
 use TDDFT,         ONLY:FXC_K_diagonal,F_xc_gspace,FXC_n_g_corr,io_BS_Fxc, &
&                        FXC_mode,tddft_wf_t,l_Fxc_from_Vxc
 use xc_functionals,ONLY:V_xc,F_xc,F_xc_mat,DEV_VAR(F_xc_mat),magn,XC_potential_driver
 use global_XC,     ONLY:WF_xc_functional,WF_kind,WF_exx_fraction
 use wave_func,     ONLY:WF,rho_map,rho_map_thresh,rho_map_size
 use openmp,        ONLY:OPENMP_update,master_thread
 use timing_m,      ONLY:timing
 use parallel_m,    ONLY:myid,ncpu,PAR_K_scheme,PARALLEL_default_mode,&
 &                       master_cpu,mpi_comm_world
 use parallel_int,  ONLY:PP_redux_wait
 use MAGNONS,       ONLY:BSS_MAGN_free
 use PHOTOLUM,      ONLY:BSS_PL_free
 use parser_m,      ONLY:parser
 use mpi
 ! Using the following line instead of the general use mpi
 ! Gives compilation error with impi due to MPI_Get and MPI_Win_create
 !use mpi,           ONLY:MPI_INTEGER,MPI_ADDRESS_KIND,MPI_Win_create,MPI_Win_fence,MPI_Get,&
 !&                       MPI_Info_create,MPI_Info_set,MPI_info_free
 use y_memory_alloc
 !
 implicit none
 !
 type(levels)  ::Ken 
 type(bz_samp) ::Xk,q
 type(X_t)     ::X
 type(w_samp)  ::Xw,W_bss
 integer       ::iq
 !
 ! Work Space ...
 !
 type(tddft_wf_t), target  :: tddft_wf
 character(schlen) :: section_title
 character(1)      :: mode_now
 !
 ! GPU: matrix elements of the exchange and G-space ALDA kernels for the whole block
 logical           :: l_batched,l_no_batched,l_iHxc_batched
 !
 ! ... Kernel loop
 !
 integer ::     i_Tgrp_k,i_Tgrp_p,I_Tgrp_k_st,I_Tgrp_p_st,H_pos_start(2)
 !
 integer ::     i_block,O_ng_shift,O_ng_exch,O_ng_tddft,iHxc,NG(2),NK(2),bands_to_load(2)
 !
 complex(SP) :: Co
 !
 real(SP),    allocatable :: BS_max_val_CPU(:),rho(:)
 !
 external :: K_kernel_batched,K_correlation_batched_free,K_WF_phases_load_groups
 !
 interface
   subroutine K_kernel_default(iq,Xk,q,iHxc,i_block,i_Tgrp_k,i_Tgrp_p,H_pos_start,Co,mode_now,&
&                              l_matrix_init,l_write_kernel,l_tddft_gsum,l_tddft_rsum,l_std_alg,l_dir_alg,&
&                              win1_ID,win2_ID,tddft_wf)
     use pars,         ONLY:SP
     use R_lattice,    ONLY:bz_samp
     use TDDFT,        ONLY:tddft_wf_t
     integer,          intent(in)    :: iq,iHxc,i_block,i_Tgrp_k,i_Tgrp_p,H_pos_start(2)
     type(bz_samp),    intent(in)    :: Xk,q
     complex(SP),      intent(in)    :: Co
     character(1),     intent(in)    :: mode_now
     logical,          intent(in)    :: l_matrix_init,l_write_kernel,l_tddft_gsum,l_tddft_rsum,l_std_alg,l_dir_alg
     integer,          intent(in)    :: win1_ID,win2_ID
     type(tddft_wf_t), target, intent(inout) :: tddft_wf
   end subroutine K_kernel_default
 end interface
 !
 logical    :: l_bs_exch,l_bs_corr,l_bs_exch_wf_in_loop,l_bs_tddft_wf_in_loop,l_matrix_init,BS_blk_todo,l_tddft_comp,&
 &             l_load_kernel,l_write_kernel,l_write_kernel_step,l_skip_phases,l_std_alg,l_dir_alg,l_tddft_gsum,l_tddft_rsum
 !
 ! I/O
 !
 integer           ::io_X_err,io_BS_Fxc_err,io_BS_err,ID,ID_head,ID_compr,io_QINDX_err
 integer, external ::io_BS,io_BS_header
 integer, external ::io_BS_PAR_init
 !
 ! MPI window
 !
 integer(kind=MPI_ADDRESS_KIND) :: mpi_size
 integer  :: mpi_info_nolocks
 integer  :: mpi_err
 integer  :: win1_ID,win2_ID
 integer  :: N2
 !
 ! Timing and restart
 !
 logical :: BS_blk_done(n_BS_blks),l_partial_kernel_loaded
 integer :: n_steps,m_steps,i_steps
 !
 ! Constants & Setup
 !==================
 !
 if(.not.BS_perturbative_SOC) Co=4._SP*real(spin_occ)*pi/DL_vol/real(q%nbz,SP)
 if(     BS_perturbative_SOC) Co=4._SP               *pi/DL_vol/real(q%nbz,SP)
 io_BS_err    =-1
 io_BS_Fxc_err=-1
 !
 call elemental_collision_free(K_CORR_collision)
 call elemental_collision_free(K_EXCH_collision)
 !
 ! K/S Table
 !
 call k_build_up_BZ_tables(Xk)
 !
 if (load_Diago) then
   call msg('s','[BSE] Kernel calculation skipped, trying to load ndb.BS_diago directly ')
   return
 endif
 !
 ! Titles
 !========
 !
 if (l_bs_fxc) then
   section_title="BSE Kernel -> xc-kernel"
 else
   if (BS_K_is_ALDA) then
     section_title="TDDFT Kernel"
   else
     section_title="BSE Kernel"
   endif
   section_title=trim(section_title)//" @q"//trim(intc(iq))
   !
   if (BS_res_K_corr.or.BS_res_K_exchange)     section_title=trim(section_title)//" (Resonant"
   if (BS_K_is_ALDA     )                      section_title=trim(section_title)//" ALDA"
   if (BS_res_K_corr    )                      section_title=trim(section_title)//" CORRELATION"
   if (BS_res_K_exchange)                      section_title=trim(section_title)//" EXCHANGE"
   if (BS_res_K_corr.or.BS_res_K_exchange)     section_title=trim(section_title)//")"
   !
   if (BS_cpl_K_corr.or.BS_cpl_K_exchange)     section_title=trim(section_title)//" (Coupling"
   if (BS_K_is_ALDA.and.BS_cpl_K_exchange)     section_title=trim(section_title)//" ALDA"
   if (BS_cpl_K_corr    )                      section_title=trim(section_title)//" CORRELATION"
   if (BS_cpl_K_exchange)                      section_title=trim(section_title)//" EXCHANGE"
   if (BS_cpl_K_corr.or.BS_cpl_K_exchange)     section_title=trim(section_title)//")"
   !
 endif
 !
 call section('=',trim(section_title))
 !
 l_bs_exch=(any((/BS_res_K_exchange,BS_cpl_K_exchange/)).or.l_bs_fxc).and..not.(l_BS_magnons.and.n_sp_pol==2)
 l_bs_corr=(any((/BS_res_K_corr,BS_cpl_K_corr/)) .and. .not.l_bs_fxc)
 !
 ! Oscillators Setup
 !===================
 !
 if (l_bs_exch) then
   O_ng_exch =maxval(qindx_X(iq,:,2))
   ! I load the WFs for exachange in a loop in two cases
   ! - q=0 and more than one k-point.
   !   In this case it is the default, unless I specify workload in the parallel mode
   ! - q/=0
   !   In this case it is activated only if I specify KQmemory in the parallel mode
   !   The code would work fine also in this case, however it would require continuous loading and unloading of WFs.
   !   To avoid this one would need to move the loop over i_star in K_Transitions_setup outside the
   !   loop over ic and iv (see related comment in K_Transiontion_setup.F) 
   l_bs_exch_wf_in_loop= ((iq==1) .and. (Xk%nbz>=1).and..not.trim(PARALLEL_default_mode)=="workload") .or. &
   &                     ((iq> 1) .and.                      trim(PARALLEL_default_mode)=="KQmemory")
   call msg('r','[BSE] Exchange components ',BS_n_g_exch)
 endif
 !
 if (BS_K_is_ALDA) then
   O_ng_tddft =maxval(qindx_X(iq,:,2))
   l_tddft_gsum=(index(FXC_mode,"G-")>0)
   l_tddft_rsum=(index(FXC_mode,"R-")>0)
   if( .not.(l_tddft_gsum.or.l_tddft_rsum) ) call error("Wrong FXC_mode:"//trim(FXC_mode))
   if(index(FXC_mode,"cut_GmGp")>0) then
     FXC_n_g_corr=BS_n_g_fxc
     if (BS_n_g_fxc/= eval_G_minus_G(BS_n_g_fxc,0) ) then
       BS_n_g_fxc   = eval_G_minus_G(BS_n_g_fxc,0)
       call msg('s','[TDDFT] Fxc cutoff is forced by symmetry to be ',BS_n_g_fxc)
     endif
   endif
   l_bs_tddft_wf_in_loop= ((iq==1) .and. (Xk%nbz>=1).and.(.not.trim(PARALLEL_default_mode)=="workload") ) .or. &
   &                      ((iq> 1) .and.                       trim(PARALLEL_default_mode)=="KQmemory" )
   call msg('r','[BSE] ALDA     components ',BS_n_g_fxc)
 endif
 !
 if (l_bs_corr) then
   O_ng_shift=qindx_B_max
   ! Default is standard algorithm (also with non-symmorphic symmetries),
   ! unless the direct one is imposed from input
   call parser('ImposeDirAlg',l_dir_alg)
   l_std_alg=.not.l_dir_alg
   call parser('SkipPhases',l_skip_phases)
   call msg('r','[BSE] Correlation components ',(/BS_n_g_W,O_ng/))
 endif
 !
 call K_restart(iq,X,BS_ID(1),BS_ID(2),BS_ID(3),l_partial_kernel_loaded)
 ID_head =BS_ID(1)
 ID      =BS_ID(2)
 ID_compr=BS_ID(3)
 !
 if( l_BSE_kernel_complete) return
 !
 ! Screened interaction
 !======================
 !
 !Check if RIM_W is diagonal
 call parser('RIM_W_diag',RIM_W_is_diagonal)
 if(l_rim_w .and. RIM_W_ng == 0) RIM_W_ng = RIM_ng
 if (l_rim_w) call QP_interpolate_W(X,Xw,q,'BSE')
 !
 io_X_err=0
 if (l_bs_corr) call K_screened_interaction(X,Xw,q,io_X_err)
 !
 if (io_X_err<0) then
   call deliver_IO_error_message(io_X_err,'PP/Em1s')
   call warning('Bethe Salpter section skipped. Impossible to build the kernel.')
   call warning('Error reading the PP/Em1s database.')
   n_BS_blks=0
   call BS_blks_free(1)
   call BSS_MAGN_free( )
   call BSS_PL_free( )
   !
   YAMBO_FREE_GPU(BS_W)
   YAMBO_FREE(BS_W)
   !
   YAMBO_FREE_GPU(DEV_VAR(RIM_W))
   YAMBO_FREE(RIM_W)
   !
   return
   !
 endif
 !
 call timing('BSE Kernel',OPR='start')
 !
 ! TDDFT xc-kernel Setup
 !======================
 if (l_bs_fxc) then
   !  
   !if (iq==1) here put dipoles I/O
   if (iq==1) stop
   !
   ! Allocation
   !-----------
   YAMBO_ALLOC(FXC_K_diagonal,(BS_K_dim(1)))
   YAMBO_ALLOC(F_xc_gspace,(FXC_n_g_corr,FXC_n_g_corr,W_bss%n_freqs))
   FXC_K_diagonal=0._SP
   F_xc_gspace=cZERO
   !
 endif
 !
 ! DB identifier 
 !===============
 BS_identifier=pickup_a_random(10000._SP)
 !
 ! BS DB description section I/O
 !===============================
 !
 call section('=','Main kernel loop')
 !
 if(BS_K_cutoff>0._SP) then
   YAMBO_ALLOC(BS_max_val_CPU,(ncpu))
   BS_max_val_CPU=0._SP
 endif
 !
#if defined _PAR_IO
 !
 call io_control(ACTION=OP_APP,COM=REP,ID=ID_head)
 io_BS_err=io_BS_header(iq,X,ID_head,"full")
 !
 call io_control(ACTION=OP_APP,COM=REP,ID=ID,DO_IT=.TRUE.)
 io_BS_err=io_BS_PAR_init(iq,ID,"full")
 !
#else
 call io_control(ACTION=OP_WR,COM=REP,SEC=(/1/),ID=ID)
 io_BS_err=io_BS(iq,X,ID)
#endif
 !
 ! This loop is on the exchange and correlation of the BSE
 ! iHxc=1 --> K_H=v
 ! iHxc=2 --> K_TDDFT=fxc
 ! iHxc=3 --> K_c=W
 !
 l_matrix_init=.true.
 l_load_kernel=.true.
 l_write_kernel=.false.
#if defined _MPI
 l_write_kernel_step= index(BSK_IO_mode,"write_all_steps")/=0
#endif
 !
 if (l_write_kernel_step) then
   call warning("Experimental mode, IO at every step. Restart not possible")
 else
   BSS_kernel_last_stored_block=n_BS_blks
 endif
 !
 BS_blk_done=.false.
 !
 ! Evaluate the exchange and the G-space ALDA matrix elements of a whole block with a single
 ! GEMM, instead of one by one. This is the default, the input flag KernelNoBatch switches it off.
 call parser('KernelNoBatch',l_no_batched)
 l_batched=.not.l_no_batched
 !
 do iHxc=1,3
 !
 ! Is the kernel of this iHxc evaluated in batched mode?
 l_iHxc_batched=.false.
 if (iHxc==1) l_iHxc_batched=l_batched
 if (iHxc==2) l_iHxc_batched=l_batched.and.l_tddft_gsum.and.n_sp_pol==1
 if (iHxc==3) l_iHxc_batched=l_batched.and..not.l_BS_magnons
   !
 if ((.not.l_bs_exch).and.iHxc==1) cycle
 !
 if ((.not.BS_K_is_ALDA).and.iHxc==2) cycle
 !
 if ((.not.l_bs_corr).and.iHxc==3) cycle
 !
 section_title='-BSK-'//trim(intc(iHxc))
 if (l_bs_fxc) section_title='-BSK->Fxc-'//trim(intc(iHxc))
 !
 if (iHxc==1) NG=(/BS_n_g_exch,O_ng_exch/)
 if (iHxc==2) NG=(/BS_n_g_fxc ,O_ng_tddft/)
 if (iHxc==3) NG=(/O_ng       ,O_ng_shift/)
 !
 ! ALDA
 !======
 if (iHxc==2) then
   !
   call WF_load(WF,NG(1),NG(2),(/1,Ken%nbm/),(/1,Xk%nibz/),space='R',title="-TDDFT",keep_states_to_load=.true.)
   !
   ! This part could be done just by the master bypassing the PAR_IND_WF_linear ...
   !
   if(rho_map_thresh>0._SP) then
     YAMBO_ALLOC(rho,(fft_size))
     call el_density_and_current(Ken,Xk,rho=rho)
     call compute_rho_map(rho)
     YAMBO_FREE(rho)
   endif
   !
   YAMBO_ALLOC(F_xc,(fft_size,n_spin,n_spin))
   if(l_BS_magnons .or. n_spinor==2 .or. l_Fxc_from_Vxc) then
     YAMBO_ALLOC(V_xc,(fft_size,n_spin))
     V_xc=0._SP
   endif
   !
   if(n_spin>1) then
     YAMBO_ALLOC(magn,(fft_size,3))
   endif
   !
   ! In principle here there is a factor 4 between the energy cutoff on the potential and the one of the kernel
   ! The following line, or something similar, should be used here and before
   !QP_nG=G_index_energy_factor(BS_n_g_fxc,0.25_SP)
   ! However in practice the one on the kernel is never set 4 the potential, i.e. 16 times the one onf the WFs
   !
   QP_ng_Vxc=BS_n_g_fxc
   call XC_potential_driver(Ken,Xk,WF_kind,WF_xc_functional,2)
   !
   YAMBO_ALLOC(F_xc_mat,(fft_size,n_spin,n_spin,n_spin,n_spin))
   call Build_F_xc_mat(V_xc,F_xc,F_xc_mat)
   YAMBO_FREE(F_xc)
#if defined _GPU
   if (have_gpu) then
     YAMBO_ALLOC_GPU_SOURCE(DEV_VAR(F_xc_mat),F_xc_mat)
   endif
#endif
   if(l_BS_magnons .or. n_spinor==2 .or. l_Fxc_from_Vxc) then
     YAMBO_FREE(V_xc)
   endif
   if(n_spin>1) then
     YAMBO_FREE(magn)
   endif
   !
   call TDDFT_ALDA_lower_cutoff(FXC_mode)
   !
   call WF_free(WF,keep_states_to_load=.true.)
   !
 endif
 !
 if(iHxc==3 .and. trim(PARALLEL_default_mode)=="KQmemory") then
   !
   call msg("s","Buffering qindx_B in memory via MPI_Win_create ")
   !
   call MPI_Info_create(mpi_info_nolocks, mpi_err)
   call MPI_Info_set(mpi_info_nolocks, "no_locks",  "true", mpi_err)  ! Disable locking
   call MPI_Info_set(mpi_info_nolocks, "read_only", "true", mpi_err)  ! Read_only_mode
   !
   ! MPI_Win_create will duplicate in memory qindx_B
   ! If I want to avoid this, I need to use MPI_Win_Alloc ...
   mpi_size=size(qindx_B(:,:,1))
   N2=sizeof(qindx_B(1,1,1))
   call MPI_Win_create(qindx_B(:,:,1), mpi_size*N2, N2, mpi_info_nolocks, mpi_comm_world, win1_ID, mpi_err)
   call MPI_Win_create(qindx_B(:,:,2), mpi_size*N2, N2, mpi_info_nolocks, mpi_comm_world, win2_ID, mpi_err)
   call MPI_Win_fence(0, win1_ID, mpi_err)
   call MPI_Win_fence(0, win2_ID, mpi_err)
   !
   ! Free the MPI_Info object as it's no longer needed
   call MPI_Info_free(mpi_info_nolocks, mpi_err)
   !
 endif
 !
 ! Timing
 !========
 !
 if (BS_LiveTiming_steps>= 0) n_steps=BS_LiveTiming_steps
 if (BS_LiveTiming_steps==-1) n_steps=n_BS_blks
 !
 m_steps=n_steps
 !
 ! First load previously computed matrix elements.
 !=================================================
 !
#ifdef _PAR_IO
 if (l_BSE_restart.and.l_load_kernel) then
   !
   if (m_steps>0) call live_timing("Loading partial kernel",m_steps)
   !
   do i_block=1,n_BS_blks
     !
     if (.not. allocated(BS_blk(i_block)%mat) ) call K_block_alloc(i_block,"all")
     !
     ! Read BS_blk to check if the transition was already computed
     !
     if (.not.l_partial_kernel_loaded) then
       call io_control(ACTION=RD,ID=ID)
       call io_BS_PAR_block(iq,i_block,ID,"full")
     endif
     !
     if (BS_LiveTiming_steps>= 0) i_steps=BS_Block_size(i_block)
     if (BS_LiveTiming_steps==-1) i_steps=1
     !
     i_Tgrp_k=BS_blk(i_block)%iT_k
     i_Tgrp_p=BS_blk(i_block)%iT_p
     !
     ! check if this block need to be done
     ! skip this block if already done
     !
     BS_blk_done(i_block)=all((/BS_blk(i_block)%done=="t"/))
     BS_blk_todo         =all((/BS_blk(i_block)%done=="f"/))
     !
     if (BS_blk_done(i_block)) m_steps=m_steps-i_steps
     !
     if ( (.not.l_partial_kernel_loaded) .and. io_BS_K .and. l_write_kernel_step) then
       !
       if (BS_blk_done(i_block) .or. BS_blk_todo) call K_block_free(i_block,"all")
       !
     endif
     !
     call live_timing(steps=i_steps)
     !
   enddo
   !
   if (m_steps>0) call live_timing()
   !
   call msg("s","Kernel loaded percentual ",real(n_steps-m_steps,SP)/real(n_steps,SP)*100._SP,'[%]')
   !
   l_load_kernel=.false.
   !
 endif
#endif
 !
 if ( (iHxc==1 .and. l_bs_exch_wf_in_loop) .or. (iHxc==2.and.l_bs_tddft_wf_in_loop.and.l_tddft_gsum)) then
   ! DS this is used only for iq==1
   call fft_setup(NG(1),NG(2),.true.)
 else
   !
   ! The WFs of the degenerate groups are needed by K_WF_phases
   if (iHxc==3.and.l_std_alg) call K_WF_phases_load_groups(Ken,Xk)
   !
   call WF_load(WF,NG(1),NG(2),BS_bands,(/1,Xk%nibz/),space='R',&
   &            title=trim(section_title),keep_states_to_load=.true.)
   !
   ! Wave Functions Phases
   !=======================
   if (iHxc==3.and.l_std_alg) then
     call K_WF_phases(Xk,Ken)
     if (l_skip_phases) then
       WF_phase=-99._SP
       call msg('r','[BSE] WF phases ignored as imposed in input')
     endif
   endif
   !
 endif
 !
 if (.not.l_bs_fxc) section_title='Kernel'
 if (     l_bs_fxc) section_title='Kernel->Fxc'
 !
 if (iHxc==1) section_title=trim(section_title)//' exch'
 if (iHxc==2) section_title=trim(section_title)//' tddft'
 if (iHxc==3) section_title=trim(section_title)//' corr'
 !
 if (m_steps>0) call live_timing(trim(section_title),m_steps)
 !
 !------------------
 ! LOOP over blocks
 !------------------
 !
 block_loop:&
 do i_block=1,n_BS_blks
   !
   ! BS_blk(i_block)%mode can have 4 values: "R", "C", "A", "Q"
   ! - The resonant block "R" is always computed
   ! - The coupling block "C":
   !   (i)  It is computed using the indexes of the resonant block when BS_n_eh_space=1
   !        In this case some relations are used, which holds at q=0 only and 
   !        if l_BS_ares_from_res=.true.
   !   (ii) It is directly computed using the indexes of the coupling block BS_n_eh_space=2
   !        In this case the code switches to mode_now="F"(ull) and standard relations are used
   ! - The anti-resonant "A" and anti-coupling "Q" blocks are expliciltly needed only when l_BS_ares_from_res=.false.
   !   also in this case the code switches to mode_now="F"(ull) and standard relations are used
   !
   call timing(trim(section_title)//' init',OPR='start')
   !
   mode_now=BS_blk(i_block)%mode
   if (BS_n_eh_spaces==2) mode_now="F"
   !
   if (iHxc==1) l_write_kernel=.not.(BS_K_is_ALDA.or.l_bs_corr)
   if (iHxc==2) l_write_kernel=.not. l_bs_corr
   if (iHxc==3) l_write_kernel=.true.
   !
   if (BS_blk_done(i_block)) then
#if defined _PAR_IO
     if(l_partial_kernel_loaded.and.l_write_kernel) then
       call io_control(ACTION=WR,ID=ID)
       call io_BS_PAR_block(iq,i_block,ID,"full")
       if (io_BS_K.and.l_write_kernel_step) call K_block_free(i_block,"all")
     endif
#endif
     cycle
   endif
   !
   if (l_write_kernel_step) then
     if (iHxc==1) BSK_IO_sum_value=.false.
     if (iHxc==2) BSK_IO_sum_value=l_bs_exch
     if (iHxc==3) BSK_IO_sum_value=l_bs_exch.or.BS_K_is_ALDA
   endif
   !
   if (.not. allocated(BS_blk(i_block)%mat) ) call K_block_alloc(i_block,"all")
   !
   ! Read BS_blk to check if the transition was already computed
   !
   if (BS_LiveTiming_steps>= 0) i_steps=BS_Block_size(i_block)
   if (BS_LiveTiming_steps==-1) i_steps=1
   !
   ! Nothing to do, just write the kernel to disk
   if (trim(BS_blk(i_block)%mode)=="C" .and. iHxc==3 .and. .not.BS_cpl_K_corr) then
     BS_blk(i_block)%done(:,:)="t"
     if(BS_K_cutoff>0._SP) BS_max_val_CPU(myid+1)=maxval( (/BS_max_val_CPU(myid+1),abs(BS_blk(i_block)%mat(:,:))/) )
     call timing(trim(section_title)//' init',OPR='stop')
     goto 100
   endif
   !
   i_Tgrp_k   =BS_blk(i_block)%iT_k
   i_Tgrp_p   =BS_blk(i_block)%iT_p
   i_Tgrp_k_st=BS_blk(i_block)%iT_k_st
   i_Tgrp_p_st=BS_blk(i_block)%iT_p_st
   !
   H_pos_start(1) = sum(BS_T_grp(I_Tgrp_k_st:I_Tgrp_k-1)%size)
   H_pos_start(2) = sum(BS_T_grp(I_Tgrp_p_st:I_Tgrp_p-1)%size)
   !
   if (.not.l_BS_ares_from_res) then
     H_pos_start(1) = H_pos_start(1)+(BS_T_grp(I_Tgrp_k)%i_res_ares-1)*BS_K_dim(1) 
     H_pos_start(2) = H_pos_start(2)+(BS_T_grp(I_Tgrp_p)%i_res_ares-1)*BS_K_dim(1)
   endif
   !
   ! Exchange oscillators
   !----------------------
   if(iHxc==1) then
     if (.not.allocated( BS_T_grp(i_Tgrp_k)%O_x) ) then
       call BS_exchange_oscillators_alloc(i_Tgrp_k)
       call K_exchange_collisions(iq,Xk,i_Tgrp_k,NG,l_bs_exch_wf_in_loop)
     endif
     if (.not.allocated( BS_T_grp(i_Tgrp_p)%O_x) ) then
       call BS_exchange_oscillators_alloc(i_Tgrp_p)
       call K_exchange_collisions(iq,Xk,i_Tgrp_p,NG,l_bs_exch_wf_in_loop)
     endif
   endif
   !
   ! TDDFT oscillators
   !----------------------
   if(iHxc==2 .and. l_tddft_gsum) then
     !
     l_tddft_comp = .not.(allocated(BS_T_grp(i_Tgrp_k)%O_tddft_L).and.allocated(BS_T_grp(i_Tgrp_p)%O_tddft_R))
     !
     if (l_tddft_comp) then
       YAMBO_ALLOC(tddft_wf%WF_symm1,(rho_map_size,n_spinor))
       YAMBO_ALLOC(tddft_wf%WF_symm2,(rho_map_size,n_spinor))
       YAMBO_ALLOC(tddft_wf%rhotwr_DP,(fft_size))
       if (have_gpu) then
         YAMBO_ALLOC_GPU(DEV_VAR(tddft_wf%WF_symm1),(rho_map_size,n_spinor))
         YAMBO_ALLOC_GPU(DEV_VAR(tddft_wf%WF_symm2),(rho_map_size,n_spinor))
         YAMBO_ALLOC_GPU(DEV_VAR(tddft_wf%rhotwr_DP),(fft_size))
       endif
     endif
     !
     if (.not.allocated( BS_T_grp(i_Tgrp_k)%O_tddft_L) ) then
       call TDDFT_oscillators_alloc_L(i_Tgrp_k)
       call TDDFT_ALDA_eh_space_G_collisions_L(iq,Xk,i_Tgrp_k,NG,l_bs_tddft_wf_in_loop,tddft_wf,mode_now)
     endif
     if (.not.allocated( BS_T_grp(i_Tgrp_p)%O_tddft_R) ) then
       call TDDFT_oscillators_alloc_R(i_Tgrp_p)
       call TDDFT_ALDA_eh_space_G_collisions_R(iq,Xk,i_Tgrp_p,NG,l_bs_tddft_wf_in_loop,tddft_wf,mode_now)
     endif
     !
     if (l_tddft_comp) then
       if (have_gpu) then
         YAMBO_FREE_GPU(DEV_VAR(tddft_wf%WF_symm1))
         YAMBO_FREE_GPU(DEV_VAR(tddft_wf%WF_symm2))
         YAMBO_FREE_GPU(DEV_VAR(tddft_wf%rhotwr_DP))
       endif
       YAMBO_FREE(tddft_wf%WF_symm1)
       YAMBO_FREE(tddft_wf%WF_symm2)
       YAMBO_FREE(tddft_wf%rhotwr_DP)
     endif
     !
   endif
   !
   call timing(trim(section_title)//' init',OPR='stop')
   !
   ! Correlation oscillators
   !----------------------
   if(iHxc==3) then
     if (l_std_alg) call K_correlation_collisions_std(iq,i_block,win1_ID,win2_ID,Xk,q)
     if (l_dir_alg) call K_correlation_collisions_dir(iq,i_block,win1_ID,win2_ID,Xk,q)
   endif
   !
   call timing(trim(section_title)//' sum',OPR='start')
   !
   ! Matrix elements of the block: batched (whole block with a single GEMM) or one by one
   !
   if (l_iHxc_batched) then
     call K_kernel_batched(iq,Xk,q,iHxc,i_block,i_Tgrp_k,i_Tgrp_p,H_pos_start,Co,mode_now,&
&                          l_matrix_init,l_write_kernel,l_std_alg,win1_ID,win2_ID)
   else
     call K_kernel_default(iq,Xk,q,iHxc,i_block,i_Tgrp_k,i_Tgrp_p,H_pos_start,Co,mode_now,&
&                          l_matrix_init,l_write_kernel,l_tddft_gsum,l_tddft_rsum,l_std_alg,l_dir_alg,&
&                          win1_ID,win2_ID,tddft_wf)
   endif
   !
   call timing(trim(section_title)//' sum',OPR='stop')
   !
   if(BS_K_cutoff>0._SP.and.l_write_kernel) &
&     BS_max_val_CPU(myid+1)=maxval( (/BS_max_val_CPU(myid+1),abs(BS_blk(i_block)%mat(:,:))/) )
   !
   if(l_BSE_minimize_memory.and.iHxc==1) then
     call BS_exchange_oscillators_free(i_Tgrp_k)
     call BS_exchange_oscillators_free(i_Tgrp_p)
   endif
   !
   if(l_BSE_minimize_memory.and.iHxc==2.and.l_tddft_gsum) then
     call TDDFT_oscillators_free_L(i_Tgrp_k)
     call TDDFT_oscillators_free_R(i_Tgrp_p)
   endif
   !
   if(iHxc==3) call BS_correlation_oscillators_free(i_block,l_std_alg)
   !
100 if(l_write_kernel.or.l_write_kernel_step) then
     call timing(trim(section_title)//' IO',OPR='start')
#if defined _PAR_IO
     call io_control(ACTION=WR,ID=ID)
     call io_BS_PAR_block(iq,i_block,ID,"full")
#else
     call io_control(ACTION=WR,COM=REP,SEC=(/i_block+1/),ID=ID)
     io_BS_err=io_BS(iq,X,ID)
#endif
     if (io_BS_K.and.l_write_kernel_step) call K_block_free(i_block,"all")
     call timing(trim(section_title)//' IO',OPR='stop')
   endif
   !
   call live_timing(steps=i_steps)
   !
   !
 enddo block_loop
 !
 if (m_steps>0) call live_timing( )
 !
 ! GLOBAL CLEANING 
 !=================
 !
 if(iHxc==1) call BS_exchange_oscillators_free(BS_nT_grps)
 !
 if(iHxc==2) then
   !
   if (l_tddft_gsum) then
     call TDDFT_oscillators_free_L(BS_nT_grps)
     call TDDFT_oscillators_free_R(BS_nT_grps)
   endif
   !
   if(rho_map_thresh>0._SP) deallocate(rho_map)
   !
   if (l_bs_fxc) then
     YAMBO_FREE(F_xc_gspace)
     YAMBO_FREE(FXC_K_diagonal)
   else if (BS_K_is_ALDA) then
     if (have_gpu) then
       YAMBO_FREE_GPU(DEV_VAR(F_xc_mat))
     endif
     YAMBO_FREE(F_xc_mat)
   endif
   !
 endif
 !
 if(iHxc==3) then
   if (l_std_alg) then
     YAMBO_FREE(WF_phase)
     YAMBO_FREE(WF_phase_mat)
     YAMBO_FREE(WF_phase_idG)
     YAMBO_FREE(WF_phase_dG_list)
     YAMBO_FREE_GPU(DEV_VAR(WF_phase_dG_map))
     YAMBO_FREE(WF_phase_dG_map)
   endif
   YAMBO_FREE(WF_phase_grp)
   !
   if(trim(PARALLEL_default_mode)=="KQmemory") then
     ! Free the window
     call MPI_Win_free(win1_ID, mpi_err)
     call MPI_Win_free(win2_ID, mpi_err)
   endif
   !
   YAMBO_FREE_GPU(BS_W)
   YAMBO_FREE(BS_W)
   !
   YAMBO_FREE_GPU(DEV_VAR(RIM_W)) 
   YAMBO_FREE(RIM_W)
   call K_correlation_batched_free()
 endif
 !
 if ( (iHxc==1 .and. l_bs_exch_wf_in_loop) .or. (iHxc==2.and.l_bs_tddft_wf_in_loop.and.l_tddft_gsum)) then
   call fft_free()
 else
   call WF_free(WF,keep_states_to_load=l_write_kernel)
 endif
 !
 l_matrix_init=.false.
 !
 enddo ! iHxc loop
 !
#if defined _PAR_IO
 if(BS_K_cutoff>0._SP) then
   call PP_redux_wait(BS_max_val_CPU)
   BS_max_val=maxval(BS_max_val_CPU)
   call K_compress(iq,ID_compr)
   call K_compressed_IO(iq,io_BS_err,"write")
 endif
 !
 call io_control(ACTION=WR_CL,COM=REP,ID=ID_head)
 call io_control(ACTION=WR_CL,COM=REP,ID=ID)
 call io_BS_PAR_free(ID_head,ID,"full",.true.)
 ! In this mode the blocks are written to disk after each step and the memory is freed
 if (io_BS_K.and.l_write_kernel_step) BS_K_has_been_calculated_loaded=.false.
#else
 call io_control(ACTION=WR_CL,COM=REP,SEC=(/n_BS_blks+2/),ID=ID)
 io_BS_err=io_BS(iq,X,ID)
#endif
 !
 call timing('BSE Kernel',OPR='stop')
 !
end subroutine K_kernel
