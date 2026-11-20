!
! License-Identifier: GPL
!
! Copyright (C) 2015 The Yambo Team
!
! Authors (see AUTHORS file for details): AM DS
!
! Floquet contributions to INIT_ypp.
! They are plugged in via the YPP_ext_* procedure pointers of the YPPm module.
!
subroutine YPP_FL_hooks_set()
 !
 use YPPm,    ONLY:YPP_ext_load,YPP_ext_databases,YPP_ext_command_line,YPP_ext_cmdline_activate,&
&                  YPP_ext_runlevels,YPP_ext_activate,YPP_ext_load_i,YPP_ext_command_line_i,YPP_ext_void_i
 !
 implicit none
 !
 procedure(YPP_ext_load_i)         :: INIT_ypp_load_fl
 procedure(YPP_ext_command_line_i) :: YPP_FL_command_line
 procedure(YPP_ext_void_i)         :: YPP_FL_databases,YPP_FL_cmdline_activate,YPP_FL_runlevels,YPP_FL_activate
 !
 YPP_ext_load             => INIT_ypp_load_fl
 YPP_ext_databases        => YPP_FL_databases
 YPP_ext_command_line     => YPP_FL_command_line
 YPP_ext_cmdline_activate => YPP_FL_cmdline_activate
 YPP_ext_runlevels        => YPP_FL_runlevels
 YPP_ext_activate         => YPP_FL_activate
 !
end subroutine
!
!
subroutine YPP_FL_databases()
 !
 use QP_m,           ONLY:QP_nb
 use real_time,      ONLY:RT_bands
 use IO_int,         ONLY:io_control
 use IO_m,           ONLY:OP_RD_CL,DUMP,NONE
 !
 implicit none
 !
 integer, external::io_RT_components,io_FL
 integer          ::io_RT_G_err,io_RT_OBS_err,io_Floquet,ID
 !
 call io_control(ACTION=OP_RD_CL,COM=NONE,MODE=DUMP,SEC=(/1/),ID=ID) ! GF
 io_RT_G_err=io_RT_components('G_lesser_RESTART' ,ID)
 if (io_RT_G_err==0) QP_nb=RT_bands(2)
 !
 call io_control(ACTION=OP_RD_CL,COM=NONE,MODE=DUMP,SEC=(/1/),ID=ID) ! Current response
 io_RT_OBS_err=io_RT_components('OBSERVABLES' ,ID)
 if (io_RT_OBS_err==0) QP_nb=RT_bands(2)
 !
 call io_control(ACTION=OP_RD_CL,COM=NONE,SEC=(/1/),MODE=DUMP,ID=ID)
 io_Floquet=io_FL(ID)
 !
end subroutine
!
!
subroutine YPP_FL_command_line(rstr_piece,i1)
 !
 use YPP_real_time,  ONLY:l_FL_bands
 !
 implicit none
 !
 character(*)  :: rstr_piece(:)
 integer       :: i1
 !
 if (trim(rstr_piece(i1))=='floquet') l_FL_bands=.TRUE.
 !
end subroutine
!
!
subroutine YPP_FL_cmdline_activate()
 !
 use YPP_real_time,  ONLY:l_FL_bands
 !
 implicit none
 !
 if (l_FL_bands) call initactivate(1,'floquet')
 !
end subroutine
!
!
subroutine YPP_FL_runlevels()
 !
 use it_tools,       ONLY:runlevel_is_on
 use YPP_real_time,  ONLY:l_FL_bands
 !
 implicit none
 !
 l_FL_bands=runlevel_is_on('floquet')
 !
end subroutine
!
!
subroutine YPP_FL_activate()
 !
 use YPPm,           ONLY:l_ext_BANDS_kpts
 use YPP_real_time,  ONLY:l_FL_bands
 !
 implicit none
 !
 if (l_FL_bands) then
   call initactivate(1,"OutputAlat cooIn cooOut NormN NelFac")
   call initactivate(1,"CIRCUIT_E_DB_path BANDS_path BANDS_steps BANDS_built_in")
   call initactivate(1,"INTERP_mode OutputAlat cooIn cooOut NormN NelFac")
   call initactivate(1,"INTERP_Shell_Fac INTERP_NofNN")
   call initactivate(1,"FreqIndx")
 endif
 !
 l_ext_BANDS_kpts=l_FL_bands
 !
end subroutine
