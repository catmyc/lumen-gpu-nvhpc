!
! License-Identifier: GPL
!
! Copyright (C) 2026 The Yambo Team
!
! Authors (see AUTHORS file for details): AM DS
!
! headers
!
#include<dev_defs.h>
#include<y_memory.h>
!
! Setup and cleanup of the three terms of the kernel (exchange, ALDA, correlation) evaluated by K_kernel.
!
!> @brief Setup of the ALDA term of the kernel.
!>
!> Loads the occupied WFs, builds the density map, the F_xc (and, if needed, V_xc) on the real-space
!> grid and applies the lower cutoff. Called by K_kernel before the loop over the blocks.
!>
!> @param[in] Ken  band energies
!> @param[in] Xk   k-points
!> @param[in] NG   G-vectors range and oscillators range of the term
subroutine K_kernel_tddft_setup(Ken,Xk,NG)
 !
 use pars,          ONLY:SP
 use electrons,     ONLY:levels,n_spin,n_spinor
 use R_lattice,     ONLY:bz_samp
 use FFT_m,         ONLY:fft_size
 use gpu_m,         ONLY:have_gpu
 use interfaces,    ONLY:WF_load,WF_free,el_density_and_current
 use BS,            ONLY:BS_n_g_fxc,l_BS_magnons
 use TDDFT,         ONLY:FXC_mode,l_Fxc_from_Vxc
 use QP_m,          ONLY:QP_ng_Vxc
 use xc_functionals,ONLY:V_xc,F_xc,F_xc_mat,DEV_VAR(F_xc_mat),magn,XC_potential_driver
 use global_XC,     ONLY:WF_kind,WF_xc_functional
 use wave_func,     ONLY:WF,rho_map_thresh
 use y_memory_alloc
 !
 implicit none
 !
 type(levels),  intent(in) :: Ken
 type(bz_samp), intent(in) :: Xk
 integer,       intent(in) :: NG(2)
 !
 real(SP), allocatable :: rho(:)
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
end subroutine K_kernel_tddft_setup
!
!
!> @brief Setup of the correlation term: windows on qindx_B ("KQmemory" parallel mode only).
!>
!> @param[out] win1_ID,win2_ID  MPI windows on qindx_B(:,:,1) and qindx_B(:,:,2)
subroutine K_kernel_corr_setup(win1_ID,win2_ID)
 !
 use R_lattice,     ONLY:qindx_B
 use parallel_m,    ONLY:PARALLEL_default_mode,mpi_comm_world
 use com,           ONLY:msg
 use mpi
 !
 implicit none
 !
 integer, intent(out) :: win1_ID,win2_ID
 !
 integer(kind=MPI_ADDRESS_KIND) :: mpi_size
 integer  :: mpi_info_nolocks
 integer  :: mpi_err
 integer  :: N2
 !
 if (trim(PARALLEL_default_mode)/="KQmemory") return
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
end subroutine K_kernel_corr_setup
!
!
!> @brief Global cleaning after the exchange term.
subroutine K_kernel_exch_clean()
 !
 use BS,            ONLY:BS_nT_grps
 !
 implicit none
 !
 call BS_exchange_oscillators_free(BS_nT_grps)
 !
end subroutine K_kernel_exch_clean
!
!
!> @brief Global cleaning after the ALDA term.
!>
!> @param[in] l_tddft_gsum  the G-space oscillators were used
subroutine K_kernel_tddft_clean(l_tddft_gsum)
 !
 use pars,          ONLY:SP
 use drivers,       ONLY:l_bs_fxc
 use gpu_m,         ONLY:have_gpu
 use BS,            ONLY:BS_nT_grps,BS_K_is_ALDA
 use TDDFT,         ONLY:F_xc_gspace,FXC_K_diagonal
 use xc_functionals,ONLY:F_xc_mat,DEV_VAR(F_xc_mat)
 use wave_func,     ONLY:rho_map,rho_map_thresh
 use y_memory_alloc
 !
 implicit none
 !
 logical, intent(in) :: l_tddft_gsum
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
end subroutine K_kernel_tddft_clean
!
!
!> @brief Global cleaning after the correlation term.
!>
!> Frees the WF phases, the screened interaction, the RIM-W and the batched work space,
!> and the MPI windows on qindx_B ("KQmemory" parallel mode).
!>
!> @param[in]    l_std_alg      the standard algorithm was used (WF phases allocated)
!> @param[inout] win1_ID,win2_ID  MPI windows on qindx_B (freed)
subroutine K_kernel_corr_clean(l_std_alg,win1_ID,win2_ID)
 !
 use R_lattice,     ONLY:RIM_W,DEV_VAR(RIM_W)
 use BS,            ONLY:WF_phase,WF_phase_mat,WF_phase_grp,WF_phase_idG,WF_phase_dG_list,&
&                        WF_phase_dG_map,DEV_VAR(WF_phase_dG_map),BS_W
 use parallel_m,    ONLY:PARALLEL_default_mode
 use mpi
 use y_memory_alloc
 !
 implicit none
 !
 logical, intent(in) :: l_std_alg
 integer, intent(inout) :: win1_ID,win2_ID
 !
 integer :: mpi_err
 !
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
 !
end subroutine K_kernel_corr_clean
