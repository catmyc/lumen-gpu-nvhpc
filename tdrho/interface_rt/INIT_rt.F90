!
! License-Identifier: GPL
!
! Copyright (C) 2006 The Yambo Team
!
! Authors (see AUTHORS file for details): AM
!
integer function INIT_rt(en,q,k,X,Xw,Dip,instr,lnstr,CLOSE_Gs,FINALIZE)
 !
 ! Same as INIT, with the RT specific part given by the hook INIT_hook_rt.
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
 external          :: INIT_hook_rt
 !
 INIT_rt=INIT_driver(en,q,k,X,Xw,Dip,instr,lnstr,CLOSE_Gs,FINALIZE,INIT_hook_rt)
 !
end function
!
subroutine INIT_hook_rt(stage,w,en,q,k,X,Xw,Dip,instr,lnstr,INIT_status)
 !
 use electrons,      ONLY:levels
 use R_lattice,      ONLY:bz_samp
 use X_m,            ONLY:X_t
 use frequency,      ONLY:w_samp
 use DIPOLES,        ONLY:DIPOLE_t
 use INIT_hook_m,    ONLY:INIT_work_t
 use drivers,        ONLY:l_real_time,l_eval_collisions
 use it_tools,       ONLY:check_verbosity
#if defined _QED
 use drivers,        ONLY:l_elphoton_corr
#endif
#if defined _OPENMP
 use openmp,         ONLY:n_threads_RT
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
 character(*)     ::instr
 integer          ::INIT_status
 integer          ::io_SC_E_err
 !
 select case(stage)
   case('read_command_line')
     call INIT_read_command_line_rt(instr,INIT_status)
   case('check_databases')
     io_SC_E_err=-1
     call INIT_check_databases_rt(X,w%Xbsk,w%qp,w%Xxcw,Xw,q,k,en,w%en_sc,Dip,lnstr,instr,INIT_status,&
&                                  w%io_X_err,w%io_BS_err,w%io_BS_Fxc_err,w%io_QINDX_err,io_SC_E_err)
   case('activate')
     call INIT_activate_rt()
     if (check_verbosity("real_time").and.l_real_time) call INIT_DephMatrix()
   case('load')
     call INIT_load_rt(w%defs,en,q,k,X,Xw,Dip)
   case('q_points')
     call INIT_q_points()
   case('dipole_bands')
#if defined _QED
     if (l_elphoton_corr) Dip%bands_ordered=.false.
#endif
   case('setup_before_input_IO')
#if defined _OPENMP
     if (l_eval_collisions) n_threads_RT=0
#endif
 end select
 !
end subroutine
