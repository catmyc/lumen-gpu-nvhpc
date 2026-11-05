!
! License-Identifier: GPL
!
! Copyright (C) 2006 The Yambo Team
!
! Authors (see AUTHORS file for details): AM
!
integer function INIT_ph(en,q,k,X,Xw,Dip,instr,lnstr,CLOSE_Gs,FINALIZE)
 !
 ! Same as INIT, with the PH specific part given by the hook INIT_hook_ph.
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
 external          :: INIT_hook_ph
 !
 INIT_ph=INIT_driver(en,q,k,X,Xw,Dip,instr,lnstr,CLOSE_Gs,FINALIZE,INIT_hook_ph)
 !
end function
!
subroutine INIT_hook_ph(stage,w,en,q,k,X,Xw,Dip,instr,lnstr,INIT_status)
 !
 use electrons,      ONLY:levels
 use R_lattice,      ONLY:bz_samp
 use X_m,            ONLY:X_t
 use frequency,      ONLY:w_samp
 use DIPOLES,        ONLY:DIPOLE_t
 use INIT_hook_m,    ONLY:INIT_work_t
 use drivers,        ONLY:l_EXCPH_optics,l_EXCPH_lifetime,l_EXCPH_gkkp
 use it_tools,       ONLY:switch_off_runlevel
 use ELPH,           ONLY:elph_nQ,elph_nQ_used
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
 integer, save    ::io_ELPH_err(2)
 !
 select case(stage)
   case('preset')
     io_ELPH_err=-1
   case('read_command_line')
     call INIT_read_command_line_ph(instr,INIT_status)
   case('check_databases')
     call INIT_check_databases_ph(X,w%Xbsk,w%qp,w%Xxcw,Xw,q,k,en,w%en_sc,Dip,lnstr,instr,INIT_status,&
&                                  w%io_X_err,w%io_BS_err,w%io_BS_Fxc_err,w%io_QINDX_err,io_ELPH_err)
   case('activate')
     call INIT_activate_ph()
   case('load')
     call INIT_load_ph(w%defs,en,q,k,X,Xw,Dip)
   case('q_points')
     call INIT_q_points_ph()
   case('setup_before_input_IO')
     elph_nQ_used=elph_nQ
     if (l_EXCPH_optics.or.l_EXCPH_lifetime) then
       l_EXCPH_gkkp=.true.
       call initactivate(1,'ExcGkkp')
     endif
     if (l_EXCPH_optics)   call initactivate(1,'ExcPhOptics')
     if (l_EXCPH_lifetime) call initactivate(1,'ExcPhLifeT')
   case('scatt_and_correlation')
     if (io_ELPH_err(1)<0.and.io_ELPH_err(2)<0) call switch_off_runlevel('el_ph_corr ph_el_corr',except=' ')
     if (io_ELPH_err(2)<0                     ) call switch_off_runlevel('el_ph_scatt ph_el_scatt',except=' ')
 end select
 !
end subroutine
