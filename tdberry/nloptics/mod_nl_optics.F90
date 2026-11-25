! 
! License-Identifier: GPL
!
! Copyright (C) 2016 The Yambo Team
!
! Authors (see AUTHORS file for details): MG AC
!
! headers
!
#include<y_memory.h>
!
module nl_optics
 !
 use descriptors,     ONLY:IO_desc
 use pars,            ONLY:SP,DP,LP,schlen,lchlen
 use electrons,       ONLY:levels
 use real_time,       ONLY:NE_steps,dG_lesser
 use fields,          ONLY:gauge_field_DP
 use y_memory_alloc
 !
 implicit none
 !
 ! Long range correction field
 !
 real(SP)          :: NL_LRC_alpha
 !
 ! Time steps and step length defined in module real_time.F
 ! --------------------------------------------------------
 !
 ! MIXED PRECISION
 ! ---------------
 ! The time-dependent valence bands (real_time V_bands), the propagated
 ! Hamiltonian (NL_Ho_plus_Sigma), the integrator, the external field, the
 ! polarization and the current are in double precision (DP).
 ! The correlation part (Hartree/TDDFT, TD-SEX/HF collisions, LSEX/LHF oscillators)
 ! is computed in single precision (SP) from the *variation* of the density matrix
 ! (dG_lesser, delta rho, delta V_bands) so that the SP round-off is relative to the
 ! (small) induced quantities and not to the equilibrium ones.
 !
 ! Polarization 
 ! ------------
 ! Calculated from the string-averaged discretized geometric phase
 ! see ref. PRB 47, 1651 (1993), or from DIPOLES
 !
 complex(DP)    :: NL_P(6)  ! NL_P(1:3) Berry Pol, NL_P(4:6) Dip Pol
 complex(DP)    :: NL_initial_P(6) ! in principle it can be different from zero
 !
 ! Current
 !
 complex(DP)    :: NL_J(6)
 complex(DP)    :: NL_initial_J(6)
 !
 ! Diagonal (QP) and off-diagonal (Phase) relaxation time
 !
 real(SP)    :: NL_damping
 !
 ! Initial Energies and Damping
 !------------
 complex(DP), allocatable :: I_relax(:,:,:,:)
 !
 ! Time-dependent Hamiltonian (double precision) used by the integrator
 complex(DP), allocatable :: NL_Ho_plus_Sigma(:,:,:,:)
 !
 ! External and total vector potential in double precision
 type(gauge_field_DP)     :: NL_A_ext,NL_A_tot
 real(SP),    allocatable :: E_full(:,:,:)
 !
 ! For TDDFT, V_xc_0 stores the V_xc at equilibrium
 !
 real(SP), allocatable    :: V_xc_0(:,:)
 !
 ! TDDFT in double precision (LDA functionals): equilibrium V_xc and its variation
 logical                  :: l_NL_xc_DP=.FALSE.
 real(DP), allocatable    :: NL_V_xc_0(:),NL_dV_xc(:)
 !
 ! For JGM E_xc_0 for the microscopic part of the functional
 !
 complex(SP) :: E_xc_0(3)
 complex(DP) :: NL_E_xc_0(3) ! double precision copy used by tdberry (mixed precision)
 !
 ! WFs and Density
 ! 
 ! Time-dependent Valence bands in real-space
 complex(SP), allocatable :: VAL_BANDS(:,:,:,:)
 !
 real(SP),    allocatable :: full_rho(:)       ! density of all bands from 1:SC_bands(2)
 !
 ! Sigma sex at equilibrium (for oscillators)
 complex(SP), allocatable :: Sigma_SEX_EQ(:,:,:,:)
 !
 ! Integrator Variables
 !
 integer, parameter :: EULER    = 1
 integer, parameter :: EULEREXP = 2
 integer, parameter :: RK2      = 3
 integer, parameter :: RK4      = 4
 integer, parameter :: RK2EXP   = 5
 integer, parameter :: RK4EXP   = 6
 integer, parameter :: HEUN     = 7
 integer, parameter :: INVINT   = 8
 integer, parameter :: CRANK_NICOLSON = 9
 !
 integer                      :: Integrator
 !
 ! Verbosity
 !
 integer, parameter :: VERB_HIGH = 1
 integer, parameter :: VERB_LOW  = 2
 !
 integer :: NL_verbosity
 character(schlen)            :: NL_verb_name
 !
 ! Correlation
 !
 character(schlen)            :: NL_correlation
 integer                      :: Correlation
 !
 integer, parameter :: IPA    = 1
 integer, parameter :: HARTREE= 2
 integer, parameter :: TDDFT  = 3
 integer, parameter :: LRC    = 4
 integer, parameter :: JGM    = 5
 integer, parameter :: LRCW   = 6
 integer, parameter :: HF     = 7
 integer, parameter :: SEX    = 8
 integer, parameter :: LSEX   = 9
 integer, parameter :: LHF    = 10
 !
 logical :: eval_COLLISIONS
 logical :: eval_OSCLL
 logical :: eval_dG
 !
 ! Non-linear spectra parameters
 !
 real(SP) :: NL_er(2)
 real(SP) :: NL_estep
 real(SP) :: NL_ang_step
 integer  :: NL_bands(2)
 integer  :: NL_nbands
 integer  :: n_angles
 real(SP) :: max_angle
 real(SP) :: NL_rot_axis(3)
 real(SP) :: NL_initial_versor(3)
 integer  :: n_frequencies
 integer  :: n_runs_todo
 integer  :: n_runs
 !
 logical  :: Loop_on_frequencies
 logical  :: Loop_on_angles
 !
 character(schlen)       :: NL_bands_frozen_ch
 integer(LP), allocatable:: NL_bands_frozen(:)
 !
 ! Velocity gauge in indepdent particle
 !     
 logical :: l_velocity_IPA=.FALSE.
 ! 
 !
 ! Pump and probe
 !
 logical :: l_pump_and_probe=.FALSE.
 ! 
 ! Dephasing time (in units of NL_damping) 
 !
 integer, parameter :: DephMult=6 
 !
 ! Databases input/output
 !
 integer                  :: ID(3)
 !
 ! Other
 !
 logical  :: l_use_DIPOLES   ! Use standard dipoles (valid only for linear response)
 logical  :: l_eval_CURRENT  ! Evaluate current using the commutator v=[H,r] and the IP formulation
 logical  :: l_Berry_current_new ! Length-gauge current with the k-derivative on H (Berry_current_from_H_derivative)
 !
 ! Non-local part of the time-dependent Hamiltonian (TD-SEX/HF collisions, LSEX/LHF) on all the IBZ
 ! k-points, needed by Berry_current_from_H_derivative for the i[Sigma,r] term of the velocity.
 ! Allocated only if the current is evaluated with the new Berry current (default) and Sigma is non-local.
 complex(DP), allocatable :: NL_Sigma_nl(:,:,:,:)
 !
 ! Correlation in double precision arithmetic (mixed precision):
 ! NL_dG       variation of the density matrix (used by collisions and damping)
 ! NL_Vnl_xc   non-local potential from the collisions (TD-SEX/HF)
 ! NL_V_hartree Hartree potential of delta_rho
 complex(DP), allocatable :: NL_dG(:,:,:,:)
 complex(DP), allocatable :: NL_Vnl_xc(:,:,:,:)
 real(DP),    allocatable :: NL_V_hartree(:)
 logical  :: l_test_OSCLL    ! Test collisions built using OSCLLs vs standard Collisions
 !
 ! IO variables
 !
 real(DP),     allocatable :: NL_P_t(:,:)
 real(DP),     allocatable :: NL_J_t(:,:)
 complex(DP),  allocatable :: E_tot_t(:,:),E_ext_t(:,:), E_ks_t(:,:)
 complex(SP),  allocatable :: V_bands_t(:,:,:,:,:)
 complex(DP)               :: E_tot(3),E_ext(3),E_ks(3)
 logical,      allocatable :: runs_done(:)
 type(IO_desc)             :: NL_desc
 !
 contains
   !
   subroutine NL_alloc(en)
     !
     use pars,           ONLY:SP
     use FFT_m,          ONLY:fft_size
     use electrons,      ONLY:levels,n_spin,n_sp_pol
     use hamiltonian,    ONLY:H_alloc
     use real_time,      ONLY:rho_reference,RT_Vnl_xc,V_bands
     use R_lattice,      ONLY:nXkbz
     use QP_m,           ONLY:QP_nk
     use electric,       ONLY:ELECTRIC_alloc
     use drivers,        ONLY:l_use_Hxc_collisions
     !
     implicit none
     !
     type(levels), intent(in) :: en
     !
     call H_alloc(en,.true.,.false.)
     !
     !
     YAMBO_ALLOC(V_bands,(NL_bands(2),maxval(en%nbf),QP_nk,n_sp_pol))
     if (fft_size>0) then
       YAMBO_ALLOC(rho_reference,(fft_size))
       YAMBO_ALLOC(full_rho,(fft_size))
       YAMBO_ALLOC(NL_V_hartree,(fft_size))
       NL_V_hartree=0._DP
     endif
     !
     if(Correlation==TDDFT.or.Correlation==JGM) then
       YAMBO_ALLOC(V_xc_0,(fft_size,n_spin))
       YAMBO_ALLOC(NL_V_xc_0,(fft_size))
       YAMBO_ALLOC(NL_dV_xc,(fft_size))
       NL_V_xc_0=0._DP
       NL_dV_xc =0._DP
     endif
     !
     if(l_use_Hxc_collisions) then
       YAMBO_ALLOC(RT_Vnl_xc,(NL_bands(1):NL_bands(2),NL_bands(1):NL_bands(2),QP_nk,n_sp_pol))
       YAMBO_ALLOC(NL_Vnl_xc,(NL_bands(1):NL_bands(2),NL_bands(1):NL_bands(2),QP_nk,n_sp_pol))
       NL_Vnl_xc=(0._DP,0._DP)
     endif          
     !
     if(eval_dG) then
       YAMBO_ALLOC(dG_lesser,(NL_bands(1):NL_bands(2),NL_bands(1):NL_bands(2),QP_nk,n_sp_pol,1))
       YAMBO_ALLOC(NL_dG,(NL_bands(1):NL_bands(2),NL_bands(1):NL_bands(2),QP_nk,n_sp_pol))
       NL_dG=(0._DP,0._DP)
     endif
     !
     ! Reference energies
     !
     YAMBO_ALLOC(E_full,(1:NL_bands(2),QP_nk,n_sp_pol))
     !
     if(.not.l_use_DIPOLES) then
       call  ELECTRIC_alloc(en)
     endif
     !
     ! Non-local Sigma for the current (only if the current is required)
     !
     ! (l_use_DIPOLES is forced to .true. in the velocity gauge: here only the length gauge)
     if(l_eval_CURRENT.and.l_Berry_current_new.and..not.l_use_DIPOLES.and. &
&       (l_use_Hxc_collisions.or.Correlation==LSEX.or.Correlation==LHF)) then
       YAMBO_ALLOC(NL_Sigma_nl,(NL_bands(1):NL_bands(2),NL_bands(1):NL_bands(2),QP_nk,n_sp_pol))
       NL_Sigma_nl=(0._DP,0._DP)
     endif
     !
     YAMBO_ALLOC(NL_P_t,(NE_steps,3))
     YAMBO_ALLOC(NL_J_t,(NE_steps,6))
     YAMBO_ALLOC(E_tot_t,(NE_steps,3))
     YAMBO_ALLOC(E_ext_t,(NE_steps,3))
     YAMBO_ALLOC(E_ks_t,(NE_steps,3))
     !
   end subroutine NL_alloc
   !
   subroutine NL_alloc_k_distributed(en)
     !  
     use parallel_m,     ONLY:PAR_Xk_nibz,PAR_Xk_ibz_index
     use pars,           ONLY:SP
     use electrons,      ONLY:levels,n_spin,n_sp_pol
         use R_lattice,      ONLY:nXkbz
     use QP_m,           ONLY:QP_nk
     use FFT_m,          ONLY:fft_size
     !
     implicit none
     !
     type(levels),  intent(in) :: en
     !
     ! Valence bands in fft space
     !
     if(fft_size>0) then
       YAMBO_ALLOC(VAL_BANDS,(fft_size,maxval(en%nbf),PAR_Xk_nibz,n_sp_pol))
     endif
     YAMBO_ALLOC(I_relax,(NL_bands(1):NL_bands(2),NL_bands(1):NL_bands(2),PAR_Xk_nibz,n_sp_pol))
     YAMBO_ALLOC(NL_Ho_plus_Sigma,(NL_bands(1):NL_bands(2),NL_bands(1):NL_bands(2),PAR_Xk_nibz,n_sp_pol))
     !
     if(Correlation==LSEX.or.Correlation==LHF) then
       YAMBO_ALLOC(Sigma_SEX_EQ,(NL_bands(1):NL_bands(2),NL_bands(1):NL_bands(2),n_sp_pol,PAR_Xk_nibz))
     endif          
     !  
   end subroutine NL_alloc_k_distributed
   !
   subroutine NL_free
     !
     use hamiltonian,    ONLY:H_free
     use real_time,      ONLY:rho_reference,RT_Vnl_xc,V_bands
     use electric,       ONLY:ELECTRIC_free
     use drivers,        ONLY:l_use_Hxc_collisions
     !
     implicit none
     !
     call H_free()
     !
     YAMBO_FREE(NL_Ho_plus_Sigma)
     YAMBO_FREE(I_relax)
     YAMBO_FREE(V_bands)
     !
     YAMBO_FREE(rho_reference)
     YAMBO_FREE(full_rho)
     YAMBO_FREE(NL_V_hartree)
     YAMBO_FREE(E_full)
     YAMBO_FREE(V_xc_0)
     YAMBO_FREE(NL_V_xc_0)
     YAMBO_FREE(NL_dV_xc)
     YAMBO_FREE(VAL_BANDS)
     !
     if(.not.l_use_DIPOLES) call ELECTRIC_free()
     !
     YAMBO_FREE(NL_P_t)
     YAMBO_FREE(NL_J_t)
     YAMBO_FREE(E_tot_t)
     YAMBO_FREE(E_ext_t)
     YAMBO_FREE(E_ks_t)
     !	
     if(l_use_Hxc_collisions) then
       YAMBO_FREE(RT_Vnl_xc)
       YAMBO_FREE(NL_Vnl_xc)
     endif
     if(eval_dG) then
       YAMBO_FREE(dG_lesser)
       YAMBO_FREE(NL_dG)
     endif
     !
     if(Correlation==LSEX.or.Correlation==LHF) then
       YAMBO_FREE(Sigma_SEX_EQ)
     endif
     !
     if(allocated(NL_Sigma_nl)) then
       YAMBO_FREE(NL_Sigma_nl)
     endif
     !  
   end subroutine NL_free
   !
   real function Alpha_ED(en,omega)
   !
   real(SP) :: Egap,beta,omega
   type(levels) :: en
     !	
     Egap = sum(en%E(en%nbf(1)+1,:,1)-en%E(en%nbf(1),:,1))/real(en%nk,SP)
     beta = NL_LRC_alpha/Egap**2
     Alpha_ED = NL_LRC_alpha + beta*omega**2
   end function
   !
end module
