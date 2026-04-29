!
! License-Identifier: GPL
!
! Copyright (C) 2025-2026 the Lumen team
!              https://www.lumen-code.org 
!
! Authors (see AUTHORS file for details): PMI
!
! Raman tensor driver
!
! headers
!
#include<y_memory.h>
!
subroutine RAMAN_driver(E,k,q,X, Dip)
 !! **RAMAN_driver - Resonant Raman Tensor Calculation**
 !!
 !! Computes the resonant Raman scattering tensor using third-order
 !! perturbation theory. Supports both independent-particle (IP)
 !! and excitonic (BSE) intermediate states, as well as 1-phonon
 !! and 2-phonon processes.
 !!
 !! **Physical Formula (1-phonon excitonic)**:
 !!
 !! R_{ab}(\nu) = \sum_{S,S'} <0|v_b|S'><S'|g_\nu|S><S|v_a|0>
 !!               / [(omega_L - E_S)(omega_L - E_{S'} - omega_\nu)]
 !!               + anti-resonant terms
 !!
 !! **Physical Formula (1-phonon IP)**:
 !! Uses electron-phonon matrix elements g_{cc'} and g_{vv'} with
 !! electronic dipoles <c|v|v> for the transitions.
 !!
 !! **References**:
 !!   - Reichardt et al., Sci. Adv. 6, eabb5915 (2020)
 !!
 use pars,           ONLY:SP,cZERO,rZERO,schlen
 use units,          ONLY:HA2EV
 use electrons,      ONLY:levels
 use R_lattice,      ONLY:bz_samp
 use D_lattice,      ONLY:DL_vol
 use parser_m,       ONLY:parser
 use X_m,            ONLY:X_t
 use DIPOLES,         ONLY:DIPOLE_t,DIP_v
 use drivers,        ONLY:l_raman_1ph,l_raman_2ph,l_raman_exc
 use ELPH,           ONLY:elph_branches,l_GKKP_expanded_DB_exists
 use IO_m,           ONLY:NONE,OP_RD_CL,DUMP,OP_RD,REP,VERIFY
 use IO_int,         ONLY:io_control
 use RAMAN,          ONLY:RAMAN_omega_range,RAMAN_broadening,RAMAN_ph_freq_threshold, &
&                          RAMAN_npol,RAMAN_n_omega,RAMAN_omega_grid, &
&                          RAMAN_omega_grid_alloc,RAMAN_omega_grid_free, &
&                          RAMAN_tensor_1ph_vs_omega_alloc,RAMAN_tensor_1ph_vs_omega_free, &
&                          RAMAN_tensor_1ph_vs_omega, &
&                          RAMAN_tensor_2ph_free
 use EXCPH,          ONLY:EXCPH_states,EXCPH_sum,L_kind_in,L_kind_out, &
&                          BSE_alloc,BSE_free
 use LIVE_t,         ONLY:live_timing
 use timing_m,       ONLY:timing
 use com,            ONLY:msg
 !
 use y_memory_alloc
 !
 implicit none
 !
 type(levels)      ::E
 type(bz_samp)     ::k,q
 type(X_t)         ::X
 type(DIPOLE_t)       :: Dip
 !
 ! Work Space
 !
 integer, external     :: io_ELPH
 integer  :: ID_gkkp,io_err,io_ID,iw
 integer  :: elph_branches_save(2)
 real(SP) :: omega_step
 !
 call section('*','Raman Tensor')
 !=============================
 !
 call timing('Raman',OPR='start')
 !
 ! Parse sub-flags
 !
 call parser('Raman1Ph', l_raman_1ph)
 call parser('Raman2Ph', l_raman_2ph)
 call parser('RamanExc', l_raman_exc)
 !
 ! Default: if no sub-flag, compute 1-phonon
 if (.not.l_raman_1ph .and. .not.l_raman_2ph) l_raman_1ph=.true.
 !
 call msg('sr','Raman 1-phonon    :',l_raman_1ph)
 call msg('sr','Raman 2-phonon    :',l_raman_2ph)
 call msg('sr','Raman excitonic   :',l_raman_exc)
 call msg('sr','Broadening    [eV]:',RAMAN_broadening*HA2EV)
 call msg('sr','Omega range   [eV]:',RAMAN_omega_range(1:2))
 call msg('sr','Polarizations     :',RAMAN_npol)
 !
 ! Build omega grid
 !
 RAMAN_n_omega=nint(RAMAN_omega_range(3))
 if (RAMAN_n_omega<1) RAMAN_n_omega=1
 call RAMAN_omega_grid_alloc()
 !
 if (RAMAN_n_omega==1) then
   RAMAN_omega_grid(1)=RAMAN_omega_range(1)/HA2EV  ! convert eV to Ha
 else
   omega_step=(RAMAN_omega_range(2)-RAMAN_omega_range(1))/real(RAMAN_n_omega-1,SP)
   do iw=1,RAMAN_n_omega
     RAMAN_omega_grid(iw)=(RAMAN_omega_range(1)+real(iw-1,SP)*omega_step)/HA2EV
   enddo
 endif
 !
 ! Load el-ph database (gkkp_expanded)
 !
 elph_branches_save=elph_branches
 call io_control(ACTION=OP_RD_CL,COM=REP,MODE=DUMP,SEC=(/1/),ID=ID_gkkp)
 io_err=io_ELPH(ID_gkkp,'gkkp_expanded')
 elph_branches=elph_branches_save
 !
 if (io_err/=0) then
   call warning('[RAMAN] gkkp_expanded database not found')
   call timing('Raman',OPR='stop')
   call RAMAN_omega_grid_free()
   return
 endif
 !
 l_GKKP_expanded_DB_exists=.true.
 call ELPH_databases_grids_map(k,q)
 !
 ! Build BZ tables
 !
 call k_build_up_BZ_tables(k)
 call k_build_up_BZ_tables(q)
 !
 ! Load dipoles from ndb.dipoles database
 ! (DIPOLE_driver computed them but deallocated DIP_v after writing)
 ! Needed for both IP (direct use) and excitonic (to build exciton dipoles)
 !
 call DIPOLE_IO(k,E,Dip,'read',io_err,'Kdef')
 if (io_err/=0) then
   call warning('[RAMAN] Error reading dipoles database')
   call timing('Raman',OPR='stop')
   call RAMAN_omega_grid_free()
   return
 endif
 call msg('sr','[RAMAN] DIP_v loaded  :',allocated(DIP_v))
 if (allocated(DIP_v)) then
   call msg('sr','[RAMAN] DIP_v shape   :',shape(DIP_v))
   call msg('sr','[RAMAN] max|DIP_v|    :',maxval(abs(DIP_v)))
 endif
 !
 ! Route to appropriate calculation
 !
 if (l_raman_exc) then
   !
   ! === Excitonic Raman ===
   !
   if (l_raman_1ph) then
     call msg('sr','Computing 1-phonon excitonic Raman tensor...')
     call RAMAN_oneph_exc(E,k,q,X)
   endif
   !
   if (l_raman_2ph) then
     !call msg('sr','Computing 2-phonon excitonic Raman tensor...')
     call warning('2-phonon excitonic Raman is not implemented. Check in newer Lumen version.')
     !call RAMAN_twoph_exc(E,k,q,X)
   endif
   !
 else
   !
   ! === Independent-Particle Raman ===
   !
   if (l_raman_1ph) then
     call msg('sr','Computing 1-phonon IP Raman tensor...')
     call RAMAN_oneph_ip(E,k,q,X)
   endif
   !
   if (l_raman_2ph) then
     !call msg('sr','Computing 2-phonon IP Raman tensor...')
     call warning('2-phonon IP Raman is not implemented. Check in newer Lumen version.')
     !call RAMAN_twoph_ip(E,k,q,X)
   endif
   !
 endif
 !
 ! Output
 !
 call RAMAN_output(q)
 !
 ! Cleanup
 !
 call RAMAN_omega_grid_free()
 call RAMAN_tensor_1ph_vs_omega_free()
 call RAMAN_tensor_2ph_free()
 !
 call timing('Raman',OPR='stop')
 !
end subroutine RAMAN_driver
