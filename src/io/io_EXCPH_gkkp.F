!
!        Copyright (C) 2025-2026 the Lumen team
!              https://www.lumen-code.org/
!
! Authors (see AUTHORS file for details): AM, PMI
!
! headers
!
#include<y_memory.h>
!
! This file is distributed under the terms of the GNU
! General Public License. You can redistribute it and/or
! modify it under the terms of the GNU General Public
! License as published by the Free Software Foundation;
! either version 2, or (at your option) any later version.
!
! This program is distributed in the hope that it will
! be useful, but WITHOUT ANY WARRANTY; without even the
! implied warranty of MERCHANTABILITY or FITNESS FOR A
! PARTICULAR PURPOSE.  See the GNU General Public License
! for more details.
!
! You should have received a copy of the GNU General Public
! License along with this program; if not, write to the Free
! Software Foundation, Inc., 59 Temple Place - Suite 330,Boston,
! MA 02111-1307, USA or visit http://www.gnu.org/copyleft/gpl.txt.
!
integer function io_EXCPH_gkkp(ID)
 !! **io_EXCPH_gkkp - Read/write ndb.excph_gkkp database**
 !!
 !! Handles I/O for the excitonic electron-phonon coupling database,
 !! which stores the matrix elements of the lattice perturbation dV
 !! in the basis of BSE exciton states:
 !!
 !!   EXCPH_gkkp(nu, S', S)    = <S'| dV_nu(q) |S>    complex(SP)
 !!
 !! where nu is the phonon mode, S is the initial exciton state (1..EXCPH_states(2)),
 !! and S' is the scattered exciton state (1..EXCPH_sum(2)).
 !!
 !! Database layout (fragmented by q-point iq):
 !!   Section 1 (header): nqbz, EXCPH_states, EXCPH_sum, ph_modes, L_kind_in, L_kind_out
 !!   Section iq+1 (fragment iq):
 !!     EXCPH_Q{iq}                   - q-point coordinates (3)          [write only]
 !!     EXCITON_PH_GKKP_Q{iq}         - EXCPH_gkkp  (2, ph_modes, S', S) complex
 !!
 !! The header also checks consistency of L_kind_in/L_kind_out to ensure the
 !! BSE L matrices used during writing match those used when reading.
 !!
 use pars,           ONLY:SP,schlen
 use IO_m,           ONLY:io_sec,read_is_on,write_is_on,frag_ELPH,io_status
 use parallel_m,     ONLY:master_cpu
 use IO_int,         ONLY:io_connect,io_disconnect,io_elemental,io_bulk,io_header,&
&                         def_variable_bulk,io_variable_bulk,io_fragment
 use EXCPH,          ONLY:EXCPH_Gkkp,EXCPH_sum,EXCPH_states,&
&                         BS_EXCPH_E,ph_EXCPH_E,EXCPH_q,L_kind_in,L_kind_out,Sat_alloc, &
&                         EXCPH_gkkp_alloc,EXCPH_states_db,EXCPH_sum_db
 use IO_int,         ONLY:io_variable_elemental,def_variable_elemental
 use ELPH,           ONLY:ph_modes
 use stderr,         ONLY:intc
 use R_lattice,      ONLY:nqbz
 use timing_m,       ONLY:timing
 !
 use y_memory_alloc
 !
 implicit none
 !
 integer      ::ID
 !
 !Work Space
 !
 integer                :: iq,ierr,VAR_size(4),ID_frag
 character(schlen)      :: db_name,VAR_name,dim_names(4)
 !
 call timing('io_EXCPH_gkkp',OPR='start')
 !
 ID_frag=0
 io_EXCPH_gkkp=0
 !
 ! DB name
 !
 db_name='excph_gkkp'
 !
 io_EXCPH_gkkp=io_connect(desc=trim(db_name),type=2,ID=ID,FORCE_READ_MODE=(.not.any((/io_sec(ID,:)==1/))).and.frag_ELPH)
 if (io_EXCPH_gkkp/=0) goto 2
 !
 if (any((/io_sec(ID,:)==1/))) then
   !
   io_EXCPH_gkkp=io_header(ID,R_LATT=.true.,KPTS=.true.,FRAG=frag_ELPH)
   !
   call io_elemental(ID,VAR="PARS",VAR_SZ=7,MENU=0)
   !
   call io_elemental(ID,&
&       VAR=" Number of qpoints (BZ)   :",I0=nqbz,CHECK=.true.,OP=(/"=="/))
   !
   ! The DB ranges must contain the input ones (input >= db(1), input <= db(2)).
   ! DB_I1 always returns the DB value regardless of IO mode; I1 (the user range)
   ! is preserved in VERIFY mode and is what the OP-based subset check operates on.
   ! The header must therefore be read in VERIFY mode for the check to be enforced.
   !
   call io_elemental(ID,&
&       VAR=" Exciton states           :",I1=EXCPH_states,DB_I1=EXCPH_states_db,&
&       CHECK=.true.,OP=(/">=","<="/))
   !
   call io_elemental(ID,&
&       VAR=" Exciton sum (scattered)  :",I1=EXCPH_sum,DB_I1=EXCPH_sum_db,&
&       CHECK=.true.,OP=(/">=","<="/))
   !
   call io_elemental(ID,&
&       VAR=" Phonon modes            :",I0=ph_modes,CHECK=.true.,OP=(/"=="/))
   !
   call io_elemental(ID,VAR="",VAR_SZ=0,MENU=1)
   !
   io_EXCPH_gkkp=io_status(ID)
   if (io_EXCPH_gkkp/=0) goto 1
   !
   ! Write only: on read these would overwrite the input ranges with the DB ones.
   ! (ph_modes is not duplicated here: it is already stored and checked above)
   if (write_is_on(ID)) then
     call io_bulk(ID,VAR="EXCITON_STATES",VAR_SZ=(/2/))
     call io_bulk(ID,I1=EXCPH_states)
     !
     call io_bulk(ID,VAR="EXCITON_SUM",VAR_SZ=(/2/))
     call io_bulk(ID,I1=EXCPH_sum)
   endif
   !
   call def_variable_elemental(ID,"L_kind_in",1,0,0)
   call io_variable_elemental(ID,VAR="[K] L_kind in",CH0=L_kind_in,CHECK=.true.,OP=(/"=="/))
   !
   call def_variable_elemental(ID,"L_kind_out",1,0,0)
   call io_variable_elemental(ID,VAR="[K] L_kind out",CH0=L_kind_out,CHECK=.true.,OP=(/"=="/))
   !
 endif
 !
 io_EXCPH_gkkp=io_status(ID)
 !
 iq=maxval(io_sec(ID,:))-1
 if (iq<=0) goto 2
 !
 ! Fragmentation
 !
 call io_fragment(ID,ID_frag,i_fragment=iq,ierr=ierr)
 if (ierr<0.and.read_is_on(ID)) goto 1
 !
 ! When the DB is fragmented I allow a partial reading checking
 ! if the fragment exists or not.
 ! If the fragment does not exist (ierr<0) I return an error code
 !
 if (ierr<0.and.read_is_on(ID)) then
   io_EXCPH_gkkp=-1
   goto 1
 endif
 !
 ! Excitonic Gkkp (and SE) fragments
 !=========================
 !
 if (read_is_on(ID).and..not.allocated(EXCPH_gkkp)) call EXCPH_gkkp_alloc()
 !
 if (.not. read_is_on(ID)) then
   VAR_name="EXCPH_Q"//trim(intc(iq))
   call def_variable_bulk(ID_frag,trim(VAR_name),1,(/3/),SP)
   ! Written by the master only: with _PAR_IO all tasks pass through here,
   ! and in the serial streamed-gather the master is the only caller anyway
   if (master_cpu) call io_variable_bulk(ID_frag,1,R1=EXCPH_q(iq,:))
 endif
 !
 ! The on-disk variable keeps the FULL dimensions on write and read, and
 ! its indices are the absolute state indices (EXCPH_Gkkp is allocated
 ! with absolute bounds), so write and read use the same origin.
 ! On write, EXCPH_Gkkp may hold only a beta slice (its lower bound in
 ! dim 2 is the first beta state of the slab): the data write puts that
 ! slab at the corresponding offset of the on-disk variable.
 !  - with _PAR_IO: every task writes its own slab (definitions are
 !    collective, data writes are independent)
 !  - without _PAR_IO: the master calls this routine once per slab
 !    (its own, then each received one: the streamed gather in the
 !    driver); def_variable_bulk reuses the on-disk variable on the
 !    subsequent calls
 !
 VAR_name="EXCITON_PH_GKKP_Q"//trim(intc(iq))
 VAR_size=(/2,ph_modes,EXCPH_sum(2),EXCPH_states(2)/)
 dim_names = [character(schlen) :: 'complex','PH_modes','N_exc_sum','N_exc_states']
#if defined _PAR_IO
 call def_variable_bulk(ID_frag,trim(VAR_name),1,VAR_size,SP,dim_names,par_io_kind='independent')
#else
 call def_variable_bulk(ID_frag,trim(VAR_name),1,VAR_size,SP,dim_names)
#endif
 if (write_is_on(ID).and.size(EXCPH_Gkkp,2)>0) then
   call io_variable_bulk(ID_frag,1,C3=EXCPH_gkkp,&
&                        IPOS=(/1,1,lbound(EXCPH_Gkkp,2),EXCPH_states(1)/))
 endif
 ! On read only the requested (S',S) window is taken from the (possibly larger) DB
 if (read_is_on(ID)) call io_variable_bulk(ID_frag,1,C3=EXCPH_gkkp,&
&                                          IPOS=(/1,1,EXCPH_sum(1),EXCPH_states(1)/))
 !
 io_EXCPH_gkkp=io_status(ID)
 !
1 call io_fragment_disconnect(ID,ID_frag)
 !
2 call io_disconnect(ID=ID)
 !
 call timing('io_EXCPH_gkkp',OPR='stop')
 !
end function
