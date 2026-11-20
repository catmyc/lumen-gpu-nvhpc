!
! License-Identifier: GPL
!
! Copyright (C) 2006 The Yambo Team
!
! Authors (see AUTHORS file for details): AM
!
integer function INIT_sc(en,q,k,X,Xw,Dip,instr,lnstr,CLOSE_Gs,FINALIZE)
 !
 ! Same as INIT, with the SC specific part given by the hook INIT_hook_sc.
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
 external          :: INIT_hook_sc
 !
 INIT_sc=INIT_driver(en,q,k,X,Xw,Dip,instr,lnstr,CLOSE_Gs,FINALIZE,INIT_hook_sc)
 !
end function
!
subroutine INIT_hook_sc(stage,w,en,q,k,X,Xw,Dip,instr,lnstr,INIT_status)
 !
 use electrons,      ONLY:levels
 use R_lattice,      ONLY:bz_samp
 use X_m,            ONLY:X_t
 use frequency,      ONLY:w_samp
 use DIPOLES,        ONLY:DIPOLE_t
 use INIT_hook_m,    ONLY:INIT_work_t
 use drivers,        ONLY:l_sc_run,l_sc_magnetic,l_sc_electric,l_eval_collisions
 use QP_m,           ONLY:QP_ng_Sx
 use SC,             ONLY:SC_ng_Sx,SC_X_bands,SC_X_size
#if defined _OPENMP
 use openmp,         ONLY:n_threads_SE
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
 integer, save    ::io_SC_E_err
 !
 select case(stage)
   case('preset')
     io_SC_E_err=-1
   case('read_command_line')
     call INIT_read_command_line_sc(instr,INIT_status)
   case('check_databases')
     call INIT_check_databases_sc(X,w%Xbsk,w%qp,w%Xxcw,Xw,q,k,en,w%en_sc,Dip,lnstr,instr,INIT_status,&
&                                  w%io_X_err,w%io_BS_err,w%io_BS_Fxc_err,w%io_QINDX_err,io_SC_E_err)
   case('activate')
     call INIT_activate_sc()
   case('load')
     call INIT_load_sc(w%defs,en,q,k,X,Xw,Dip)
   case('q_points')
     call INIT_q_points()
   case('setup_before_input_IO')
     if (l_sc_magnetic) call initactivate(1,'potential')
     if (l_sc_run.and.io_SC_E_err==0) then
       QP_ng_Sx=SC_ng_Sx
       X(2)%ib=SC_X_bands
       X(2)%ng=SC_X_size
     endif
     if (l_sc_electric) call initactivate(1,'dipoles')
#if defined _OPENMP
     if (l_eval_collisions) n_threads_SE=0
#endif
 end select
 !
end subroutine
