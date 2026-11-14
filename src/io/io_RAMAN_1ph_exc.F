!
! License-Identifier: GPL
!
! Copyright (C) 2025-2026 the Lumen team
!              https://www.lumen-code.org
!
! Authors (see AUTHORS file for details): PMI
!
! headers
!
#include<y_memory.h>
!
integer function io_RAMAN_1ph_exc(ID)
 !! **io_RAMAN_1ph_exc - Read/write ndb.raman_1ph_exc database**
 !!
 !! Stores the 1-phonon excitonic (BSE) Raman tensor computed by
 !! RAMAN_oneph_exc, so that a later RamanIPExc run can reuse it instead of
 !! repeating the expensive BSE pass.
 !!
 !! Database layout:
 !!   Section 1 (header, checked in VERIFY mode):
 !!     lattice/k-points, phonon branches, exciton ranges (S and S'),
 !!     polarizations, omega_L grid (range + npoints), phonon threshold,
 !!     damping ramp (RAMAN_dr, RAMAN_der)
 !!   Section 2 (data):
 !!     BSE_BANDS                 - BS_bands of the BSE run (2)      [set on read]
 !!     RAMAN_TENSOR_1PH_EXC      - (2, n_omega, nmodes, 3, 3) complex
 !!
 !! RAMAN_tensor_1ph_vs_omega must be allocated by the caller before reading.
 !! RAMAN_dr/RAMAN_der must hold their effective values (RAMAN_damping_setup).
 !!
 use pars,           ONLY:SP,schlen
 use units,          ONLY:HA2EV
 use IO_m,           ONLY:io_sec,io_status
 use IO_int,         ONLY:io_connect,io_disconnect,io_elemental,io_bulk,io_header
 use ELPH,           ONLY:elph_branches
 use EXCPH,          ONLY:EXCPH_states,EXCPH_sum
 use BS,             ONLY:BS_bands
 use RAMAN,          ONLY:RAMAN_n_omega,RAMAN_omega_range,RAMAN_npol,RAMAN_dr,RAMAN_der, &
&                         RAMAN_ph_freq_threshold,RAMAN_tensor_1ph_vs_omega
 use timing_m,       ONLY:timing
 !
 use y_memory_alloc
 !
 implicit none
 !
 integer      ::ID
 !
 ! Work Space
 !
 integer                :: nmodes
 character(schlen)      :: db_name
 !
 call timing('io_RAMAN_1ph_exc',OPR='start')
 !
 db_name='raman_1ph_exc'
 nmodes =elph_branches(2)-elph_branches(1)+1
 !
 io_RAMAN_1ph_exc=io_connect(desc=trim(db_name),type=2,ID=ID)
 if (io_RAMAN_1ph_exc/=0) goto 1
 !
 if (any((/io_sec(ID,:)==1/))) then
   !
   io_RAMAN_1ph_exc=io_header(ID,R_LATT=.true.,KPTS=.true.)
   if (io_RAMAN_1ph_exc/=0) goto 1
   !
   call io_elemental(ID,VAR="PARS",VAR_SZ=15,MENU=0)
   !
   call io_elemental(ID,&
&       VAR=" Phonon branches          :",I1=elph_branches,CHECK=.true.,OP=(/"==","=="/))
   call io_elemental(ID,&
&       VAR=" Exciton states           :",I1=EXCPH_states,CHECK=.true.,OP=(/"==","=="/))
   call io_elemental(ID,&
&       VAR=" Exciton sum (scattered)  :",I1=EXCPH_sum,CHECK=.true.,OP=(/"==","=="/))
   call io_elemental(ID,&
&       VAR=" Polarizations            :",I0=RAMAN_npol,CHECK=.true.,OP=(/"=="/))
   call io_elemental(ID,&
&       VAR=" Omega_L points           :",I0=RAMAN_n_omega,CHECK=.true.,OP=(/"=="/))
   call io_elemental(ID,&
&       VAR=" Omega_L range       [eV] :",R1=RAMAN_omega_range(1:2),CHECK=.true.,OP=(/"==","=="/))
   call io_elemental(ID,&
&       VAR=" Phonon threshold    [eV] :",R0=RAMAN_ph_freq_threshold,CHECK=.true.,OP=(/"=="/),UNIT=HA2EV)
   call io_elemental(ID,&
&       VAR=" Damping FWHM E1,E2  [eV] :",R1=RAMAN_dr,CHECK=.true.,OP=(/"==","=="/),UNIT=HA2EV)
   call io_elemental(ID,&
&       VAR=" Damping ramp E1,E2  [eV] :",R1=RAMAN_der,CHECK=.true.,OP=(/"==","=="/),UNIT=HA2EV)
   !
   call io_elemental(ID,VAR="",VAR_SZ=0,MENU=1)
   !
   io_RAMAN_1ph_exc=io_status(ID)
   if (io_RAMAN_1ph_exc/=0) goto 1
   !
 endif
 !
 if (any((/io_sec(ID,:)==2/))) then
   !
   call io_bulk(ID,VAR="BSE_BANDS",VAR_SZ=(/2/))
   call io_bulk(ID,I1=BS_bands)
   !
   call io_bulk(ID,VAR="RAMAN_TENSOR_1PH_EXC",VAR_SZ=(/2,RAMAN_n_omega,nmodes,3,3/))
   call io_bulk(ID,C4=RAMAN_tensor_1ph_vs_omega)
   !
   io_RAMAN_1ph_exc=io_status(ID)
   !
 endif
 !
1 call io_disconnect(ID=ID)
 !
 call timing('io_RAMAN_1ph_exc',OPR='stop')
 !
end function io_RAMAN_1ph_exc
