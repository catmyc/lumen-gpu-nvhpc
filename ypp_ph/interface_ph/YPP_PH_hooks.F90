!
! License-Identifier: GPL
!
! Copyright (C) 2015 The Yambo Team
!
! Authors (see AUTHORS file for details): AM DS
!
! El-Ph contributions to INIT_ypp.
! They are plugged in via the YPP_ext_* procedure pointers of the YPPm module.
!
subroutine YPP_PH_hooks_set()
 !
 use YPPm,    ONLY:YPP_ext_load,YPP_ext_command_line,YPP_ext_cmdline_activate,YPP_ext_runlevels,&
&                  YPP_ext_activate,YPP_ext_load_i,YPP_ext_command_line_i,YPP_ext_void_i
 !
 implicit none
 !
 procedure(YPP_ext_load_i)         :: INIT_ypp_load_ph
 procedure(YPP_ext_command_line_i) :: YPP_PH_command_line
 procedure(YPP_ext_void_i)         :: YPP_PH_cmdline_activate,YPP_PH_runlevels,YPP_PH_activate
 !
 YPP_ext_load             => INIT_ypp_load_ph
 YPP_ext_command_line     => YPP_PH_command_line
 YPP_ext_cmdline_activate => YPP_PH_cmdline_activate
 YPP_ext_runlevels        => YPP_PH_runlevels
 YPP_ext_activate         => YPP_PH_activate
 !
end subroutine
!
!
subroutine YPP_PH_command_line(rstr_piece,i1)
 !
 use YPPm,           ONLY:l_dos,l_interp,l_group_symm,l_exc_rad_life
 use YPP_ELPH,       ONLY:l_atomic_amplitude,l_eliashberg,l_gkkp,l_gkkp_db,l_gkkp_dg,l_gkkp_plot,&
&                         l_gkkp_sngl,l_ph_ass_dos
 use drivers,        ONLY:infile_editing
 use stderr,         ONLY:STRING_match
 !
 implicit none
 !
 character(*)  :: rstr_piece(:)
 integer       :: i1
 !
 ! In the El-Ph project the letters 'g' and 'l' of the excitons and electrons
 ! command line options are not the group symmetries and the radiative lifetimes
 !
 l_group_symm   =.FALSE.
 l_exc_rad_life =.FALSE.
 !
 if ( trim(rstr_piece(i1)) == 'phonons') then
   l_dos              =STRING_match(rstr_piece(i1+1),'d')
   l_eliashberg       =STRING_match(rstr_piece(i1+1),'e')
   l_atomic_amplitude =STRING_match(rstr_piece(i1+1),'a')
   if (l_atomic_amplitude) infile_editing=.false.
   if (l_eliashberg)   call initactivate(1,'eliashberg')
 endif
 !
 if ( trim(rstr_piece(i1)) == 'excitons') then
   l_gkkp           =STRING_match(rstr_piece(i1+1),'g')
   l_eliashberg     =STRING_match(rstr_piece(i1+1),'e')
   l_ph_ass_dos     =STRING_match(rstr_piece(i1+1),'p')
 endif
 !
 if ( trim(rstr_piece(i1)) == 'gkkp') then
   l_gkkp_db   =STRING_match(rstr_piece(i1+1),'g')
   l_gkkp_dg   =STRING_match(rstr_piece(i1+1),'d')
   l_gkkp_plot =STRING_match(rstr_piece(i1+1),'p')
   l_gkkp_sngl =STRING_match(rstr_piece(i1+1),'s')
 endif
 !
 if ( trim(rstr_piece(i1)) == 'electrons') then
   l_eliashberg       =STRING_match(rstr_piece(i1+1),'e')
 endif
 !
end subroutine
!
!
subroutine YPP_PH_cmdline_activate()
 !
 use YPP_ELPH,       ONLY:l_atomic_amplitude,l_eliashberg,l_gkkp,l_gkkp_db,l_gkkp_dg,l_gkkp_plot,&
&                         l_gkkp_sngl,l_ph_ass_dos
 use YPPm,           ONLY:l_no_input_file
 !
 implicit none
 !
 if (l_eliashberg)        call initactivate(1,'eliashberg')
 if (l_gkkp.or.l_gkkp_db.or.l_gkkp_sngl) call initactivate(1,'gkkp')
 if (l_gkkp_db)           call initactivate(1,'gkkp_db')
 if (l_gkkp_dg)           call initactivate(1,'gkkp_dg')
 if (l_gkkp_sngl)         call initactivate(1,'gkkp_sngl')
 if (l_gkkp_plot)         call initactivate(1,'gkkp_plot')
 if (l_ph_ass_dos)        call initactivate(1,'ph_ass_dos')
 !
 l_no_input_file=l_atomic_amplitude
 !
end subroutine
!
!
subroutine YPP_PH_runlevels()
 !
 use it_tools,       ONLY:runlevel_is_on
 use YPP_ELPH,       ONLY:l_phonons,l_eliashberg,l_gkkp,l_gkkp_db,l_gkkp_dg,l_gkkp_plot,&
&                         l_gkkp_sngl,l_ph_ass_dos
 !
 implicit none
 !
 l_eliashberg=runlevel_is_on('eliashberg')
 l_phonons   =runlevel_is_on('phonons')
 l_gkkp      =runlevel_is_on('gkkp')
 l_gkkp_db   =runlevel_is_on('gkkp_db')
 l_gkkp_sngl =runlevel_is_on('gkkp_sngl')
 l_gkkp_dg   =runlevel_is_on('gkkp_dg')
 l_gkkp_plot =runlevel_is_on('gkkp_plot')
 l_ph_ass_dos=runlevel_is_on('ph_ass_dos').and.(runlevel_is_on('excitons').or.runlevel_is_on('magnons'))
 !
end subroutine
!
!
subroutine YPP_PH_activate()
 !
 use YPPm,           ONLY:l_plot,l_sp_wf,l_bands,l_excitons,l_magnons,l_interp,l_electrons,l_dos,l_ext_init_QP
 use YPP_ELPH,       ONLY:l_phonons,l_eliashberg,l_gkkp_db,l_gkkp_dg,l_gkkp_plot,l_gkkp_sngl,l_ph_ass_dos
 !
 implicit none
 !
 if (l_bands) call initactivate(1,"NelCond")
 if (l_plot.and.l_sp_wf) call initactivate(1,"ResTresh")
 !
 if (l_excitons) then
   if (l_eliashberg)  call initactivate(1,"Degen_Step")
   if (l_interp)      call initactivate(1,"NelCond ExcMin EXCTemp AlphaQ")
   if (l_ph_ass_dos) then
     call initactivate(-1,"BSQindex")
     call initactivate(1,"ElPhModes PHfreqF PHmodeF DOSERange DOSESteps DOS_broad")
     call initactivate(2,"BoseTemp")
   endif
 endif
 !
 if (l_gkkp_db) then
   call initactivate(1,"GkkpReadBare DBsPATH PHfreqF PHmodeF GkkpExpand GkkpExpOnlyK UseQindxB")
   call initactivate(1,"GkkpBands GkkpSkipDW")
 endif
 if (l_gkkp_sngl)               call initactivate(1,"DBsPATH GkkpExpOnlyK UseQindxB")
 if (l_gkkp_dg.or.l_gkkp_db)    call initactivate(1,"PHfreqF PHmodeF")
 if (l_gkkp_dg.or.l_gkkp_db.or.l_gkkp_sngl)  call initactivate(-1,"ElecTemp")
 if (l_gkkp_dg)                call initactivate(1,"FineGd_mode SkipBorderPts EkplusQmode TestPHDGrid")
 if (l_gkkp_plot)              call initactivate(1,"Degen_Step cooOut")
 if (l_phonons.and.l_eliashberg)   call initactivate(1,"EE_Fermi EfGbroad")
 if ( ((l_excitons.or.l_magnons.or.l_electrons).and.l_eliashberg) .or. (l_phonons.and.l_dos) ) call initactivate(1,"PhBroad PhStps")
 !
 l_ext_init_QP=(l_electrons.and.l_eliashberg).or.l_gkkp_plot
 !
end subroutine
