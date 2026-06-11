!
! License-Identifier: GPL
!
! Copyright (C) 2025-2026 the YAMBO team
!          https://www.lumen-code.org/ 
!
! Authors (see AUTHORS file for details): PMi
!
! Raman tensor module
!
! headers
!
#include<y_memory.h>
!
module RAMAN
 !
 use pars,           ONLY:SP,schlen,lchlen,cZERO,rZERO
 use y_memory_alloc
 !
 implicit none
 !
 ! Raman control parameters
 !=========================
 !
 real(SP)    :: RAMAN_omega_light        ! Incident light energy (Ha)
 real(SP)    :: RAMAN_broadening         ! Lorentzian broadening (Ha)
 real(SP)    :: RAMAN_ph_freq_threshold  ! Phonon frequency threshold (Ha, converted from eV in input)
 integer     :: RAMAN_npol               ! Number of polarization directions (1-3)
 integer     :: RAMAN_bands(2)           ! Band range for el-ph Raman loops
 !
 ! Broadened 1-phonon spectrum (RamanSpect) control
 !
 real(SP)    :: RAMAN_spect_range(3)     ! Stokes axis: min, max [cm-1], npts (all 0 = auto)
 real(SP)    :: RAMAN_spect_broad        ! FWHM of the peak broadening [cm-1]
 character(schlen) :: RAMAN_spect_shape  ! Peak shape: 'lorentzian' or 'gaussian'
 !
 ! Raman tensor arrays
 !====================
 !
 ! 1-phonon Raman tensor: (nmodes, 3, 3)
 complex(SP), allocatable :: RAMAN_tensor_1ph(:,:,:)
 !
 ! 2-phonon Raman tensor: (n_omega, 3_processes, nq, nmodes, nmodes, 3, 3)
 ! Process 1: Stokes EE (emit both), 2: anti-Stokes AA (absorb both), 3: AE/EA (mixed)
 complex(SP), allocatable :: RAMAN_tensor_2ph(:,:,:,:,:,:,:)
 !
 ! Frequency grid for omega_light scan
 real(SP)    :: RAMAN_omega_range(3)          ! min, max, npoints (eV)
 real(SP), allocatable :: RAMAN_omega_grid(:) ! omega_light values (Ha)
 integer     :: RAMAN_n_omega                 ! number of omega points
 !
 ! Multi-omega 1ph tensor: (n_omega, nmodes, 3, 3)
 complex(SP), allocatable :: RAMAN_tensor_1ph_vs_omega(:,:,:,:)
 !
 contains
   !
   subroutine RAMAN_tensor_1ph_alloc(nmodes)
     implicit none
     integer, intent(in) :: nmodes
     YAMBO_ALLOC(RAMAN_tensor_1ph,(nmodes,3,3))
     RAMAN_tensor_1ph=cZERO
   end subroutine RAMAN_tensor_1ph_alloc
   !
   subroutine RAMAN_tensor_1ph_free()
     implicit none
     YAMBO_FREE(RAMAN_tensor_1ph)
   end subroutine RAMAN_tensor_1ph_free
   !
   subroutine RAMAN_tensor_1ph_vs_omega_alloc(n_omega,nmodes)
     implicit none
     integer, intent(in) :: n_omega,nmodes
     YAMBO_ALLOC(RAMAN_tensor_1ph_vs_omega,(n_omega,nmodes,3,3))
     RAMAN_tensor_1ph_vs_omega=cZERO
   end subroutine RAMAN_tensor_1ph_vs_omega_alloc
   !
   subroutine RAMAN_tensor_1ph_vs_omega_free()
     implicit none
     YAMBO_FREE(RAMAN_tensor_1ph_vs_omega)
   end subroutine RAMAN_tensor_1ph_vs_omega_free
   !
   subroutine RAMAN_tensor_2ph_alloc(n_omega,nq,nmodes)
     implicit none
     integer, intent(in) :: n_omega,nq,nmodes
     allocate(RAMAN_tensor_2ph(n_omega,3,nq,nmodes,nmodes,3,3))
     !Merge with develop/bug-fixes that has 7 rank tensors
     !DAMBO_ALLOC(RAMAN_tensor_2ph,(n_omega,3,nq,nmodes,nmodes,3,3))
     RAMAN_tensor_2ph=cZERO
   end subroutine RAMAN_tensor_2ph_alloc
   !
   subroutine RAMAN_tensor_2ph_free()
     implicit none
     YAMBO_FREE(RAMAN_tensor_2ph)
   end subroutine RAMAN_tensor_2ph_free
   !
   subroutine RAMAN_omega_grid_alloc()
     implicit none
     YAMBO_ALLOC(RAMAN_omega_grid,(RAMAN_n_omega))
   end subroutine RAMAN_omega_grid_alloc
   !
   subroutine RAMAN_omega_grid_free()
     implicit none
     YAMBO_FREE(RAMAN_omega_grid)
   end subroutine RAMAN_omega_grid_free
   !
end module RAMAN
