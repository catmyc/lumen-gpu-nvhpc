!
! License-Identifier: GPL
!
! Copyright (C) 2015 The Yambo Team
!
! Authors (see AUTHORS file for details): AM DS
!
! SC contributions to INIT_ypp.
! They are plugged in via the YPP_ext_* procedure pointers of the YPPm module.
!
subroutine YPP_SC_hooks_set()
 !
 use YPPm,    ONLY:YPP_ext_load,YPP_ext_databases,YPP_ext_command_line,YPP_ext_cmdline_activate,&
&                  YPP_ext_runlevels,YPP_ext_activate,YPP_ext_load_i,YPP_ext_command_line_i,YPP_ext_void_i
 !
 implicit none
 !
 procedure(YPP_ext_load_i)         :: INIT_ypp_load_sc
 procedure(YPP_ext_command_line_i) :: YPP_SC_command_line
 procedure(YPP_ext_void_i)         :: YPP_SC_databases,YPP_SC_cmdline_activate,YPP_SC_runlevels,YPP_SC_activate
 !
 YPP_ext_load             => INIT_ypp_load_sc
 YPP_ext_databases        => YPP_SC_databases
 YPP_ext_command_line     => YPP_SC_command_line
 YPP_ext_cmdline_activate => YPP_SC_cmdline_activate
 YPP_ext_runlevels        => YPP_SC_runlevels
 YPP_ext_activate         => YPP_SC_activate
 !
end subroutine
!
!
subroutine YPP_SC_databases()
 !
 use electrons,      ONLY:levels,E_reset
 use QP_m,           ONLY:QP_nb
 use SC,             ONLY:SC_bands
 use IO_int,         ONLY:io_control
 use IO_m,           ONLY:OP_RD_CL,DUMP,NONE
 !
 implicit none
 !
 type(levels)     ::E_dummy
 integer, external::io_SC_components
 integer          ::io_SC_err,ID
 !
 call E_reset(E_dummy) 
 !
 call io_control(ACTION=OP_RD_CL,COM=NONE,MODE=DUMP,SEC=(/1/),ID=ID) ! Current response
 io_SC_err=io_SC_components('WF' ,E_dummy,ID)
 if (io_SC_err==0) QP_nb=SC_bands(2)
 !
end subroutine
!
!
subroutine YPP_SC_command_line(rstr_piece,i1)
 !
 use YPPm,           ONLY:l_angular_momentum,l_position
 use stderr,         ONLY:STRING_match
 !
 implicit none
 !
 character(*)  :: rstr_piece(:)
 integer       :: i1
 !
 if ( trim(rstr_piece(i1)) == 'electrons') then
   l_angular_momentum =STRING_match(rstr_piece(i1+1),'l')
   l_position         =STRING_match(rstr_piece(i1+1),'p')
 endif
 !
end subroutine
!
!
subroutine YPP_SC_cmdline_activate()
 !
 use YPPm,           ONLY:l_angular_momentum,l_position
 !
 implicit none
 !
 if (l_angular_momentum) call initactivate(1,'angular_m')
 if (l_position)         call initactivate(1,'position')
 !
end subroutine
!
!
subroutine YPP_SC_runlevels()
 !
 use it_tools,       ONLY:runlevel_is_on
 use YPPm,           ONLY:l_angular_momentum,l_position,l_sc_rotate_wfs,l_mean_potential,l_ext_plot
 !
 implicit none
 !
 l_sc_rotate_wfs =runlevel_is_on('fixwfs')
 l_mean_potential=runlevel_is_on('MeanPot')
 if (l_mean_potential) then
   call initactivate(1,'plot')
   call initactivate(1,'electrons')
 endif
 l_angular_momentum = runlevel_is_on('angular_m').and.runlevel_is_on('electrons')
 l_position         = runlevel_is_on('position').and.runlevel_is_on('electrons')
 !
 l_ext_plot=runlevel_is_on('MeanPot')
 !
end subroutine
!
!
subroutine YPP_SC_activate()
 !
 use YPPm,           ONLY:l_angular_momentum,l_position,l_mean_potential,l_current,l_electrons,l_ext_init_QP
 !
 implicit none
 !
 if (l_mean_potential) call initactivate(1,"PotValue")
 if (l_angular_momentum.or.l_position) call initactivate(1,"FFTGvecs")
 if (l_current) call initactivate(1,'PhaseTrick')
 !
 l_ext_init_QP=(l_electrons.and.l_mean_potential).or.l_angular_momentum.or.l_position
 !
end subroutine
