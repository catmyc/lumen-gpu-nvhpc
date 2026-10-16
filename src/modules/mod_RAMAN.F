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
 real(SP)    :: RAMAN_dr(2)              ! Damping FWHM at E1 and at E2 (Ha); (0,0) = flat RAMAN_broadening
 real(SP)    :: RAMAN_der(2)             ! Damping ramp energies: E1 (ramp start), E2 (plateau knee) (Ha)
 logical     :: RAMAN_dm_flat            ! .true. when RamanDmRange fell back to the flat RAMAN_broadening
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
   subroutine RAMAN_damping_setup()
     !
     ! Resolve the effective damping parameters used by RAMAN_damping.
     ! RamanDmRange left at zero -> fall back to the flat RamanBroad value. The
     ! ramp is then degenerate (eta1==eta2) and RAMAN_damping returns
     ! RAMAN_broadening/2 for every exciton, i.e. the previous constant damping.
     !
     implicit none
     if (all(RAMAN_dr==0._SP)) then
       RAMAN_dr =(/RAMAN_broadening,RAMAN_broadening/)
       RAMAN_der=(/0._SP,1._SP/)
       RAMAN_dm_flat=.true.
     endif
     !
     if (RAMAN_der(2)<=RAMAN_der(1)) then
       call error('[RAMAN] RamanDmERange: E2 must be larger than E1 (set it when using RamanDmRange)')
     endif
     if (any(RAMAN_dr<=0._SP)) call error('[RAMAN] RamanDmRange: damping must be positive')
   end subroutine RAMAN_damping_setup
   !
   elemental function RAMAN_damping(E) result(eta)
     !
     ! Excitation-energy dependent Lorentzian half-width: a linear ramp
     ! between E1 and E2, clamped to a constant outside that window.
     !
     !   eta(E) = eta1                               E <= E1
     !          = eta1+(eta2-eta1)*(E-E1)/(E2-E1)    E1 < E < E2
     !          = eta2                               E >= E2
     !
     ! eta_i = RAMAN_dr(i)/2 : the input is a FWHM, as for RamanBroad.
     ! E1,E2 = RAMAN_der(1:2). eta2<eta1 (decreasing ramp) is allowed.
     !
     ! The routine is elemental, hence pure, so it cannot report errors:
     ! the caller validates E2>E1 and eta_i>0 once before using it.
     !
     implicit none
     real(SP), intent(in) :: E
     real(SP) :: eta
     real(SP) :: eta1,eta2
     eta1=RAMAN_dr(1)/2._SP
     eta2=RAMAN_dr(2)/2._SP
     if      (E<=RAMAN_der(1)) then
       eta=eta1
     else if (E>=RAMAN_der(2)) then
       eta=eta2
     else
       eta=eta1+(eta2-eta1)*(E-RAMAN_der(1))/(RAMAN_der(2)-RAMAN_der(1))
     endif
   end function RAMAN_damping
   !
end module RAMAN
