!
! License-Identifier: GPL
!
! Copyright (C) 2015 The Yambo Team
!
! Authors (see AUTHORS file for details): AM DS
!
! Real-time contributions to INIT_ypp.
! They are plugged in via the YPP_ext_* procedure pointers of the YPPm module.
!
#include<y_memory.h>
!
subroutine YPP_RT_hooks_set()
 !
 use YPPm,    ONLY:YPP_ext_load,YPP_ext_databases,YPP_ext_command_line,YPP_ext_cmdline_activate,&
&                  YPP_ext_runlevels,YPP_ext_activate,YPP_ext_load_i,YPP_ext_command_line_i,YPP_ext_void_i
 !
 implicit none
 !
 procedure(YPP_ext_load_i)         :: INIT_ypp_load_rt
 procedure(YPP_ext_command_line_i) :: YPP_RT_command_line
 procedure(YPP_ext_void_i)         :: YPP_RT_databases,YPP_RT_cmdline_activate,YPP_RT_runlevels,YPP_RT_activate
 !
 YPP_ext_load             => INIT_ypp_load_rt
 YPP_ext_databases        => YPP_RT_databases
 YPP_ext_command_line     => YPP_RT_command_line
 YPP_ext_cmdline_activate => YPP_RT_cmdline_activate
 YPP_ext_runlevels        => YPP_RT_runlevels
 YPP_ext_activate         => YPP_RT_activate
 !
end subroutine
!
!
subroutine YPP_RT_databases()
 !
 use QP_m,           ONLY:QP_nb
 use real_time,      ONLY:RT_bands
 use IO_int,         ONLY:io_control
 use IO_m,           ONLY:OP_RD_CL,DUMP,NONE
 !
 implicit none
 !
 integer, external::io_RT_components
 integer          ::io_RT_G_err,io_RT_OBS_err,ID
 !
 call io_control(ACTION=OP_RD_CL,COM=NONE,MODE=DUMP,SEC=(/1/),ID=ID) ! GF
 io_RT_G_err=io_RT_components('G_lesser_RESTART' ,ID)
 if (io_RT_G_err==0) QP_nb=RT_bands(2)
 !
 call io_control(ACTION=OP_RD_CL,COM=NONE,MODE=DUMP,SEC=(/1/),ID=ID) ! Current response
 io_RT_OBS_err=io_RT_components('OBSERVABLES' ,ID)
 if (io_RT_OBS_err==0) QP_nb=RT_bands(2)
 !
end subroutine
!
!
subroutine YPP_RT_command_line(rstr_piece,i1)
 !
 use YPP_real_time,  ONLY:l_RT_dos,l_RT_abs,l_RT_bands,l_RT_density,l_RT_G_two_times,&
&                         l_RT_energy,l_RT_lifetimes,l_RT_occupations,l_RT_time,l_RT_X,l_RTpump_Fermi,&
&                         l_RTpump_energy,l_RT_pol,l_RT_fields
 use stderr,         ONLY:STRING_match
 !
 implicit none
 !
 character(*)  :: rstr_piece(:)
 integer       :: i1
 !
 logical, save :: l_rtplot=.FALSE.,l_rtmode=.FALSE.
 !
 if ( trim(rstr_piece(i1)) == 'RTDBs') then
   l_RTpump_energy=STRING_match(rstr_piece(i1+1),'e')
   l_RTpump_Fermi =STRING_match(rstr_piece(i1+1),'f')
 endif
 !
 if ( trim(rstr_piece(i1)) == 'RealTime' .or. trim(rstr_piece(i1)) == 'TDplots') then
   !
   l_RT_X           =STRING_match(rstr_piece(i1+1),'X')
   l_RT_occupations =STRING_match(rstr_piece(i1+1),'o')
   l_RT_lifetimes   =STRING_match(rstr_piece(i1+1),'l')
   l_RT_density     =STRING_match(rstr_piece(i1+1),'d')
   l_RT_G_two_times =STRING_match(rstr_piece(i1+1),'g')
   l_RT_abs         =STRING_match(rstr_piece(i1+1),'a')
   l_RT_pol         =STRING_match(rstr_piece(i1+1),'p')
   l_RT_fields      =STRING_match(rstr_piece(i1+1),'f')
   !
   l_rtplot=.TRUE.
   !
 endif
 !
 if ( trim(rstr_piece(i1)) == 'RealTime' .or. trim(rstr_piece(i1)) == 'TDplotmode') then
   !
   l_RT_bands       =STRING_match(rstr_piece(i1+1),'b')
   l_RT_time        =STRING_match(rstr_piece(i1+1),'t')
   l_RT_energy      =STRING_match(rstr_piece(i1+1),'e')
   l_RT_dos         =STRING_match(rstr_piece(i1+1),'d')
   !
   l_rtmode=.TRUE.
   !
 endif
 !
 if (l_rtplot.and..not.l_rtmode) l_RT_time=.TRUE.
 if (.not.l_rtplot.and.l_rtmode) l_RT_occupations=.TRUE.
 !
end subroutine
!
!
subroutine YPP_RT_cmdline_activate()
 !
 use YPP_real_time,  ONLY:l_RT_dos,l_RT_abs,l_RT_bands,l_RT_density,l_RT_G_two_times,&
&                         l_RT_energy,l_RT_lifetimes,l_RT_occupations,l_RT_time,l_RT_X,l_RTpump_Fermi,&
&                         l_RTpump_energy,l_RT_pol,l_RT_fields
 !
 implicit none
 !
 if (l_RT_X)           call initactivate(1,'RT_X')
 if (l_RT_abs)         call initactivate(1,'RTabs')
 if (l_RT_occupations) call initactivate(1,'RToccupations')
 if (l_RT_lifetimes)   call initactivate(1,'RTlifetimes')
 if (l_RT_density)     call initactivate(1,'RTdeltaRho')
 if (l_RT_G_two_times) call initactivate(1,'RTGtwotimes')
 if (l_RT_bands)       call initactivate(1,'RTfitbands')
 if (l_RT_time)        call initactivate(1,'RTtime')
 if (l_RT_energy)      call initactivate(1,'RTenergy')
 if (l_RT_dos)         call initactivate(1,'RTdos')
 if (l_RT_pol)         call initactivate(1,'RTpol')
 if (l_RT_fields)      call initactivate(1,'RTfields')
 !
 if (l_RTpump_energy) call initactivate(1,'Select_energy')
 if (l_RTpump_Fermi ) call initactivate(1,'Select_Fermi')
 !
end subroutine
!
!
subroutine YPP_RT_runlevels()
 !
 use it_tools,       ONLY:runlevel_is_on
 use YPPm,           ONLY:l_ext_plot
 use YPP_real_time,  ONLY:l_RealTime,l_RT_dos,l_RT_abs,l_RT_bands,l_RT_DBs,l_RT_density,l_RT_G_two_times,&
&                         l_RT_energy,l_RT_lifetimes,l_RT_occupations,l_RT_time,l_RT_X,l_RTpump_Fermi,&
&                         l_RTpump_energy,l_RT_pol,l_RT_fields
 !
 implicit none
 !
 l_RealTime         = runlevel_is_on('RealTime').or.runlevel_is_on('TDplots').or.runlevel_is_on('TDpol')
 l_RT_X             = runlevel_is_on('RT_X')
 !
 l_RT_DBs           = runlevel_is_on('RTDBs')
 !
 l_RTpump_energy    = runlevel_is_on('Select_energy')
 l_RTpump_Fermi     = runlevel_is_on('Select_Fermi')
 !
 l_RT_pol           = runlevel_is_on('RTpol')
 l_RT_fields        = runlevel_is_on('RTfields')
 l_RT_abs           = runlevel_is_on('RTabs')
 l_RT_occupations   = runlevel_is_on('RToccupations')
 l_RT_lifetimes     = runlevel_is_on('RTlifetimes')
 l_RT_density       = runlevel_is_on('RTdeltaRho')
 l_RT_G_two_times   = runlevel_is_on('RTGtwotimes')
 !
 l_RT_bands         = runlevel_is_on('RTfitbands')
 l_RT_time          = runlevel_is_on('RTtime')
 l_RT_energy        = runlevel_is_on('RTenergy')
 l_RT_dos           = runlevel_is_on('RTdos')
 !
 l_ext_plot=runlevel_is_on('RTdeltaRho')
 !
end subroutine
!
!
subroutine YPP_RT_activate()
 !
 use electrons,      ONLY:n_spinor
 use drivers,        ONLY:infile_editing
 use parser_m,       ONLY:PARSER_array
 use YPPm,           ONLY:l_electrons,l_dipoles,l_dos,l_exc_symm,l_ext_BANDS_kpts,l_ext_init_QP
 use YPP_real_time,  ONLY:l_RealTime,l_RT_dos,l_RT_abs,l_RT_bands,l_RT_DBs,l_RT_density,l_RT_G_two_times,&
&                         l_RT_energy,l_RT_lifetimes,l_RT_occupations,l_RT_time,l_RT_X,l_RTpump_Fermi,&
&                         l_RTpump_energy,Eh_pumped_pair_n_BZ_regions,Eh_pumped_pair_BZ_regions,&
&                         l_RT_pol,l_RT_fields
 use fields,         ONLY:n_ext_fields
 use y_memory_alloc
 !
 implicit none
 !
 logical :: l_flag
 !
 ! Variables of the base INIT_ypp activated in a different way in the real-time project
 !
 if (l_dipoles)                call initactivate(1,"NormToOne")
 if (l_electrons.and.l_dos)    call initactivate(1,"BrdType")
 if (l_exc_symm)               call initactivate(1,"Mix_thresh")
 !
 if (l_RT_X) then 
   call initactivate(1,"Xorder XKind ProbeKey PumpKey EnRngeRt ETStpsRt")
   call initactivate(1,"TimeRange DampMode DampFactor SkipOBS_IO FrMinDamp RmAsymLim UseFFT CheckPaths")
 endif
 !
 if (l_RealTime.and.l_RT_bands) call initactivate(1,"PROJECT_mode PROJECT_depth PROJECT_threshold UPDATE_E STD_style")
 !
 if (l_RealTime.and.(l_RT_bands.or.l_RT_dos.or.l_RT_G_two_times)) call initactivate(1,"INTERP_mode INTERP_Shell_Fac INTERP_NofNN")
 !
 if (l_RealTime.and.l_RT_dos) call initactivate(1,"INTERP_Grid")
 !
 if (l_RT_bands.or.l_RT_G_two_times) then
   call initactivate(1,"OutputAlat cooIn cooOut NormN NelFac")
   if (l_RT_bands) call initactivate(1,"BANDS_bands")
   call initactivate(1,"CIRCUIT_E_DB_path BANDS_path BANDS_steps BANDS_built_in")
   call initactivate(1,"INTERP_mode OutputAlat cooIn cooOut NormN NelFac")
   if (l_RT_bands) call initactivate(1,"BANDS_bands")
   call initactivate(1,"INTERP_Shell_Fac INTERP_NofNN")
 endif
 !
 if (l_RT_DBs)    then
   call initactivate(1,'RTpumpNel RTpumpSpin RTBands RTpumpBZWd cooIn BANDS_path')
   call PARSER_array(mode="REAL dimensions",VAR="RTpumpBZ",N=Eh_pumped_pair_n_BZ_regions,M=3)
   if (Eh_pumped_pair_n_BZ_regions>0) then
     YAMBO_ALLOC(Eh_pumped_pair_BZ_regions,(Eh_pumped_pair_n_BZ_regions,3))
     call PARSER_array(mode="read",VAR="RTpumpBZ",N=Eh_pumped_pair_n_BZ_regions,M=3,R_v=Eh_pumped_pair_BZ_regions)
     call PARSER_array(mode="write",VAR="RTpumpBZ",N=Eh_pumped_pair_n_BZ_regions,M=3,&
&                        DESC="[RT] K-points manually excited",&
&                        R_v=Eh_pumped_pair_BZ_regions(:Eh_pumped_pair_n_BZ_regions,:))
   else if (infile_editing) then
     call PARSER_array(mode="write",VAR="RTpumpBZ",N=0,M=3,&
&                        DESC="[RT] K-points manually excited")
   endif
   if (l_RTpump_energy) call initactivate(1,'RTpumpEhEn RTpumpDE RTpumpEhWd')
   if (l_RTpump_Fermi) call initactivate(1, 'RTmuEh RTtempEh RTautotuneThr')
 endif
 !
 if (l_RealTime) then
   !
   l_flag=l_RT_occupations.or.l_RT_abs.or.l_RT_pol
   if (l_flag)      call init_RT_ctl_switch('G')
   l_flag=l_RT_occupations.or.l_RT_density.or.l_RT_lifetimes.or.l_RT_abs.or.l_RT_pol.or.l_RT_G_two_times.or.l_RT_fields
   if (l_flag)      call initactivate(1,"TimeStep TimeRange")
   !
   if (l_RT_pol)    call initactivate(1,"PolMode EnRngeRt ETStpsRt DampFactor")
   !
   l_flag=l_RT_time.and.l_RT_occupations
   if (l_flag)           call initactivate(1,"OCCgroup")
   if (l_RT_occupations) call initactivate(1,"IncludeEQocc SkipFermiFIT")
   if (l_RT_occupations.or.l_RT_lifetimes) then
     if (l_RT_time)  call initactivate(1,"BANDS_path CarrEnRnge")
   endif
   if (l_RT_density)     call initactivate(1,"LoadGhistory IncludeEQocc")
   if (l_RT_G_two_times) then
     call initactivate(1,"LoadGhistory IncludeEQocc EnRngeRt ETStpsRt DampFactor RhoDeph")
     call initactivate(1,"BuildSpec BuildGret BuildGadv BuildGles BuildGgrt KeepCC KeepCV KeepVC KeepVV")
   endif
   if (l_RT_dos)  then
     call initactivate(1,"DOSERange DOSESteps DOS_broad SeparateEH IncludeEQocc NoOcc")
     call initactivate(1,"PDOS_atoms PDOS_kinds PDOS_wfcs PDOS_l PDOS_j PDOS_m")
     call INIT_QP_ctl_switch('G')
   endif
   if ((l_RT_dos.or.l_RT_time).and.n_spinor==2) call initactivate(1,'WFReference')
   !
   if (l_RT_abs) then
     call CPU_activate("DIP")
     call initactivate(1,"EnRngeRt ETStpsRt DampFactor")
     call initactivate(1,"BSQindex TRabsVelFullExpr TRabsGoldModes Gauge")
     call initactivate(1,"TRabsOBS TRabsDIPdir TRabsDIPplane TRabsMODE TRabsEtresh")
   endif
   if (l_RT_fields) then
     call initactivate(1,"EnRngeRt ETStpsRt ChirpFac")
     n_ext_fields=1
     call Afield_activate(1)
   endif
   !
 endif
 !
 l_ext_init_QP=(l_RT_occupations.or.l_RT_lifetimes).and..not.l_RT_bands.and..not.l_RT_dos
 l_ext_BANDS_kpts=l_RT_bands.or.l_RT_G_two_times
 !
end subroutine
