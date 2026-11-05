!
! License-Identifier: GPL
!
! Copyright (C) 2006 The Yambo Team
!
! Authors (see AUTHORS file for details): AM
!
integer function INIT_fl(en,q,k,X,Xw,Dip,instr,lnstr,CLOSE_Gs,FINALIZE)
 !
 ! Same as INIT, with the FL specific part given by the hook INIT_hook_fl.
 !
 use electrons,      ONLY:levels
 use R_lattice,      ONLY:bz_samp
 use X_m,            ONLY:X_t
 use frequency,      ONLY:w_samp
 use DIPOLES,        ONLY:DIPOLE_t
 !
 implicit none
 !
 type(levels)    ::en
 type(bz_samp)   ::q,k
 type(X_t)       ::X(5)
 type(DIPOLE_t)  ::Dip
 type(w_samp)    ::Xw(5)
 integer         ::lnstr
 character(lnstr)::instr
 logical         ::CLOSE_Gs,FINALIZE
 !
 integer, external :: INIT_driver
 external          :: INIT_hook_fl
 !
 INIT_fl=INIT_driver(en,q,k,X,Xw,Dip,instr,lnstr,CLOSE_Gs,FINALIZE,INIT_hook_fl)
 !
end function
!
subroutine INIT_hook_fl(stage,w,en,q,k,X,Xw,Dip,instr,lnstr,INIT_status)
 !
 use electrons,      ONLY:levels
 use R_lattice,      ONLY:bz_samp
 use X_m,            ONLY:X_t
 use frequency,      ONLY:w_samp
 use DIPOLES,        ONLY:DIPOLE_t
 use INIT_hook_m,    ONLY:INIT_work_t
 use drivers,        ONLY:l_fl_optics,l_eval_collisions
 use parser_m,       ONLY:parser
 use nl_optics,      ONLY:NL_bands
#if defined _OPENMP
 use openmp,         ONLY:n_threads_FL
#endif
 !
 implicit none
 !
 character(*)     ::stage
 type(INIT_work_t)::w
 type(levels)     ::en
 type(bz_samp)    ::q,k
 type(X_t)        ::X(5)
 type(w_samp)     ::Xw(5)
 type(DIPOLE_t)   ::Dip
 integer          ::lnstr
 character(lnstr) ::instr
 integer          ::INIT_status
 integer          ::io_SC_E_err
 logical          ::l_dip_appr_from_user
 !
 select case(stage)
   case('read_command_line')
     call INIT_read_command_line_fl(instr,INIT_status)
   case('check_databases')
     io_SC_E_err=-1
     call INIT_check_databases_rt(X,w%Xbsk,w%qp,w%Xxcw,Xw,q,k,en,w%en_sc,Dip,lnstr,instr,INIT_status,&
&                                  w%io_X_err,w%io_BS_err,w%io_BS_Fxc_err,w%io_QINDX_err,io_SC_E_err)
     if (any(NL_bands(:)==0)) NL_bands=(/1,en%nb/)
   case('activate')
     call INIT_activate_fl()
   case('load')
     call INIT_load_fl(w%defs,en,q,k,X,Xw,Dip)
   case('q_points')
     call INIT_q_points()
   case('dipole_bands')
     if (l_fl_optics) then
       !
       ! In FL I always force the use of covariant dipoles
       ! because they have a coerent phase, while normal dipole don't
       ! this can be see in a districtive interference in the polarization
       ! perpendicular to the field direction
       ! I expect that dipole covariant decently reproduce non-linear response
       !
       l_dip_appr_from_user=.false.
       call parser("DipApproach",l_dip_appr_from_user)
       if (.not.l_dip_appr_from_user) then
         Dip%approach="Covariant"
         Dip%ib(1)   =1
       endif
     endif
   case('setup_before_input_IO')
#if defined _OPENMP
     if (l_eval_collisions) n_threads_FL=0
#endif
 end select
 !
end subroutine
