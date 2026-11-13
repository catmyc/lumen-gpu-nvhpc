!
! License-Identifier: GPL
!
! Copyright (C) 2015 The Yambo Team
!
! Authors (see AUTHORS file for details): AM DS
!
! Non-linear optics contributions to INIT_ypp.
! They are plugged in via the YPP_ext_* procedure pointers of the YPPm module.
!
subroutine YPP_NL_hooks_set()
 !
 use YPPm,    ONLY:YPP_ext_load,YPP_ext_databases,YPP_ext_command_line,YPP_ext_cmdline_activate,&
&                  YPP_ext_runlevels,YPP_ext_activate,YPP_ext_load_i,YPP_ext_command_line_i,YPP_ext_void_i
 !
 implicit none
 !
 procedure(YPP_ext_load_i)         :: INIT_ypp_load_nl
 procedure(YPP_ext_command_line_i) :: YPP_NL_command_line
 procedure(YPP_ext_void_i)         :: YPP_NL_databases,YPP_NL_cmdline_activate,YPP_NL_runlevels,YPP_NL_activate
 !
 YPP_ext_load             => INIT_ypp_load_nl
 YPP_ext_databases        => YPP_NL_databases
 YPP_ext_command_line     => YPP_NL_command_line
 YPP_ext_cmdline_activate => YPP_NL_cmdline_activate
 YPP_ext_runlevels        => YPP_NL_runlevels
 YPP_ext_activate         => YPP_NL_activate
 !
end subroutine
!
!
subroutine YPP_NL_databases()
 !
 use pars,           ONLY:SP
 use units,          ONLY:FS2AUT
 use nl_optics,      ONLY:NL_damping,DephMult
 use YPP_real_time,  ONLY:RT_conf
 use IO_int,         ONLY:io_control
 use IO_m,           ONLY:OP_RD_CL,DUMP,NONE
 !
 implicit none
 !
 integer, external::io_NL
 integer          ::io_Nonlinear,ID
 !
 call io_control(ACTION=OP_RD_CL,COM=NONE,SEC=(/1/),MODE=DUMP,ID=ID)
 io_Nonlinear=io_NL("Nonlinear",ID)
 !
 if(io_Nonlinear==0) then
   if(NL_damping/=0._SP) RT_conf%T_range(:)  =(/2._SP/NL_damping*DephMult,-real(FS2AUT,SP)/)
 endif
 !
end subroutine
!
!
subroutine YPP_NL_command_line(rstr_piece,i1)
 !
 use YPP_real_time,  ONLY:l_NL_X
 !
 implicit none
 !
 character(*)  :: rstr_piece(:)
 integer       :: i1
 !
 if (trim(rstr_piece(i1))=='nonlinear') l_NL_X=.TRUE.
 !
end subroutine
!
!
subroutine YPP_NL_cmdline_activate()
 !
 use YPP_real_time,  ONLY:l_NL_X
 !
 implicit none
 !
 if (l_NL_X) call initactivate(1,'nonlinear')
 !
end subroutine
!
!
subroutine YPP_NL_runlevels()
 !
 use it_tools,       ONLY:runlevel_is_on
 use YPP_real_time,  ONLY:l_NL_X
 !
 implicit none
 !
 l_NL_X=runlevel_is_on('nonlinear')
 !
end subroutine
!
!
subroutine YPP_NL_activate()
 !
 use YPP_real_time,  ONLY:l_NL_X,l_NL_exc
 !
 implicit none
 !
 if(l_NL_X)   call initactivate(1,"Xorder TimeRange ETStpsRt EnRngeRt DampMode DampFactor PrtPwrSpec PumpPATH")
 if(l_NL_exc) call initactivate(1,"Xorder PrintExc")
 !
end subroutine
