!
! License-Identifier: GPL
!
! Copyright (C) 2006 The Yambo Team
!
! Authors (see AUTHORS file for details): AM
!
! headers
!
#include<y_memory.h>
!
integer function INIT_fl(en,q,k,X,Xw,Dip,instr,lnstr,CLOSE_Gs,FINALIZE)
 !
 ! INIT =-2  : Unsupported Runlevel(s) combination
 ! INIT =-1  : Missing CORE DBs
 ! INIT = 0  : everything is OK. Job continues.
 ! INIT = 1  : input file editing mode
 ! INIT = 2  : DB listing mode
 !
 use drivers,        ONLY:infile_editing,l_em1s,l_acfdt,l_HF_and_locXC,l_col_cut,l_alda_fxc,l_bs_fxc,l_optics,l_bse,l_bss,&
&                         l_chi,l_cohsex,l_life,l_rpa_IP,l_td_hartree,l_tddft,list_dbs,l_td_hf,l_setup,l_sc_run,l_rim,l_rim_w,&
&                         l_real_time,l_ppa,l_lrc_fxc,l_gw0,l_elel_corr,l_elel_scatt,l_elph_corr,l_td_sex,&
&                         l_elph_Hamiltonian,l_elph_scatt,l_elphoton_corr,l_elphoton_scatt,l_em1d,l_eval_collisions,&
&                         l_sc_magnetic,l_sc_electric,l_dipoles,l_pf_fxc,l_fl_optics
 use pars,           ONLY:SP
 use parser_m,       ONLY:parser
 use global_XC,      ONLY:WF_exx_fraction,WF_exx_screening
 use electrons,      ONLY:levels,E_reset
 use frequency,      ONLY:w_samp,W_duplicate,W_reset
 use it_tools,       ONLY:it,infile_dump,ofiles_append,switch_off_runlevel,check_verbosity,runlevel_is_on
 use it_m,           ONLY:initdefs,rstatus,initmode,infile,nrnlvls,rnlvls
 use parallel_int,   ONLY:PP_wait
 use com,            ONLY:msg,repfile_unit,inpfile_unit,com_path,write_to_report
 use vec_operate,    ONLY:v_norm
 use LIVE_t,         ONLY:live_timing_is_on
 use QP_m,           ONLY:QP_t,QP_state,QP_reset,QP_table,COHSEX_use_empties,QP_G_er
 use X_m,            ONLY:X_t,X_duplicate,X_reset,Chi_mode,i_X_kind_existing_DB
 use DIPOLES,        ONLY:DIPOLE_t,DIPOLES_reset
 use stderr,         ONLY:write_to_log,log_as_a_file,logfile,logfile_unit,STRING_same
 use R_lattice,      ONLY:q0_def_norm,bz_samp,bz_samp_reset
 use BS,             ONLY:BS_bands,BS_n_g_W,BS_eh_en,BSE_mode,BSK_mode,BS_K_coupling,BS_res_K_corr,BS_res_K_exchange,&
&                         BS_W_is_diagonal,BS_cpl_K_corr,BS_cpl_K_exchange
 use BS_solvers,     ONLY:BSS_mode,BSS_q0
 use nl_optics,      ONLY:NL_bands
#if defined _OPENMP
 use openmp,         ONLY:n_threads_X,n_threads_DIP,n_threads_SE,n_threads_K,n_threads_FL
#endif
#if defined _YAML_OUTPUT
 use pars,           ONLY:logfile_index,repfile_index
 use com,            ONLY:of_yaml_IDs
 use yaml_output,    ONLY:yaml_close_stream
#endif
 !
 use y_memory_alloc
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
 logical         ::CLOSE_Gs,FINALIZE,QP_field
 !
 ! Work Space
 !
 type(initdefs)   ::defs
 logical          ::dummy_logical
 !
 ! I/O related
 !
 type(X_t)        ::Xbsk
 type(QP_t)       ::qp
 type(w_samp)     ::Xxcw
 type(levels)     ::en_sc
 integer          ::io_X_err(5),io_BS_err,io_BS_Fxc_err,io_QINDX_err,io_SC_E_err,i_r
 !
 logical, external:: file_exists
 !
 ! Presets
 !
 INIT_fl = 0
 io_X_err     =-1
 io_BS_err    =-1
 io_BS_Fxc_err=-1
 io_QINDX_err =-1
 io_SC_E_err  =-1
 !
 if (.not.FINALIZE.and..not.CLOSE_Gs) then
   !
   ! Global Logicals
   !
   call SET_logicals()
   !
   call E_reset(en)
   call bz_samp_reset(k)
   call bz_samp_reset(q)
   call W_reset(Xw(1),damping=0.001_SP)
   call W_reset(Xw(2),damping=0.001_SP)
   call W_reset(Xw(3))
   call W_reset(Xw(4))
   call W_reset(Xw(5))
   call X_reset(X(1),type=1)
   call X_reset(X(2),type=2)
   call X_reset(X(3),type=3)
   call X_reset(X(4),type=4)
   call X_reset(X(5),type=5)
   Xw(2)%n_freqs=1
   Xw(4)%n_freqs=2
   call DIPOLES_reset(Dip)
   !
 endif
 !
 ! Presets (local)
 !
 call QP_reset(qp)
 call W_reset(Xxcw)
 call X_reset(Xbsk)
 !
 if (FINALIZE) then
   call call_INIT_load('Game_Over')
   call initinfio(defs,repfile_unit)
   call ofiles_append(defs=defs)
   close(unit=repfile_unit)
   if(log_as_a_file) close(unit=logfile_unit)
#if defined _YAML_OUTPUT
   call yaml_close_stream(unit=of_yaml_IDs(repfile_index))
   if(log_as_a_file) call yaml_close_stream(unit=of_yaml_IDs(logfile_index))
   call f_lib_finalize()
#endif
   return
 endif
 if (CLOSE_Gs) then
   call call_INIT_load('Close_G_vectors')
   call INIT_barriers( )
   call LOCAL_from_runlevels_to_logicals()
   return
 endif
 !
 ! First vars loading
 !
 call call_INIT_load('create_shadow_vars')
 !
 ! Command line reading
 !
 call INIT_read_command_line_fl(instr,INIT_fl)
 !
 ! DB props listing mode ?
 !
 if (index(instr,'dbpr')>0) then
   list_dbs=.true.
   INIT_fl = 2
   if (log_as_a_file) write (logfile,'(2a)') trim(com_path),'/l_dbs'
   live_timing_is_on=.false.
   write_to_report=.false.
   write_to_log=.true.
 endif
 !
 ! Dump the input file
 !
 if (file_exists(trim(infile))) then
   !
   call infile_dump()
   !
   call INIT_input_file( )
   !
 else if (.not.infile_editing) then
   infile='(none)'
 endif
 !
 call INIT_check_databases_rt(X,Xbsk,qp,Xxcw,Xw,q,k,en,en_sc,Dip,lnstr,instr,INIT_fl,&
&                          io_X_err,io_BS_err,io_BS_Fxc_err,io_QINDX_err,io_SC_E_err)
 !
 if(any(NL_bands(:)==0)) NL_bands=(/1,en%nb/)
 !
 if (list_dbs) then
   call msg('s','')
   return
 endif
 !
 ! Runlevels variables activation (Logicals from stdin)
 call LOCAL_from_runlevels_to_logicals()
 !
 ! Given the stding vars here I fix/check the 
 ! corr/scatt logicals
 call LOCAL_scatt_and_correlation_logicals( )
 !
 !Setup on the basis of the DB read/stdin variables
 !Here I can propose values to be written in the input file
 call LOCAL_setup_before_input_IO( )
 !
 ! Scattering/correlation logicals
 !
 !Variables(read from DB files) -> local cache
 !
 !Note that here ('load_defaults') is the latest chance to change
 !a predefined var verbosity and to force its appearance
 !in the input file.
 !
 call call_INIT_load('load_defaults')
 !
 !Input file/local cache -> local cache/Variables
 !
 call call_INIT_load('parser_input_file')
 !
 !RUNLEVELS VARIABLES ACTIVATION (LOGICALS FROM INPUT FILE)
 !
 if (.not.any(rstatus>0)) then
   do i_r=1,nrnlvls
     if (trim(rnlvls(i_r,1))=="setup") rstatus(i_r)=-1
   enddo
 endif
 call LOCAL_from_runlevels_to_logicals()
 call LOCAL_after_input_IO()
 call LOCAL_from_runlevels_to_logicals()
 !
 call INIT_activate_fl()
 !
 ! Q-points (from input)
 !
 if (l_setup.and.io_QINDX_err/=0) call INIT_q_points( )
 !
 ! Are we editing the input file ?
 !
 if (infile_editing) then
   inpfile_unit=12
   open(unit=inpfile_unit,file=trim(infile))
   call initinfio(defs,inpfile_unit)
   close(inpfile_unit)
   call PP_wait()
   return
 endif
 !
 ! Update Logicals (especially the write_to_log)
 !
 call SET_logicals()
 !
 call LOCAL_dipole_bands_ordering()
 !
 ! Report/Log Files
 !
 call INIT_report_and_log_files()
 !
 ! Finalize
 !
 call PP_wait()
 !
 contains
   !
   subroutine call_INIT_load(mode)
     character(*)::mode
     if (mode=='create_shadow_vars') initmode=0
     if (mode=='load_defaults') initmode=1
     if (mode=='Close_G_vectors') initmode=2
     if (mode=='Game_Over') initmode=3
     if (mode=='parser_input_file') initmode=4
     call INIT_load_nl(defs,en,q,k,X,Xw,Dip)
   end subroutine
   !
   subroutine LOCAL_from_runlevels_to_logicals()
     !
     integer     ::i1
     !
     do i1=1,2
       l_setup=runlevel_is_on('setup')
       l_dipoles=runlevel_is_on('dipoles')
       l_rim=runlevel_is_on('rim_cut')
       l_rim_w=runlevel_is_on('rim_w')
       l_col_cut=l_rim.or.l_rim_w
       l_eval_collisions=runlevel_is_on('collisions')
       l_elel_corr    =runlevel_is_on('el_el_corr')
       l_fl_optics=runlevel_is_on('floptics')
       !
       ! Check if this runlevel is allowed in the
       ! present configuration
       !
       if (i1==1) call INIT_barriers( )
       !
     enddo
     !
     ! Setup logicals which are not runlevels
     !
     l_rpa_IP     = STRING_same(trim(Chi_mode),"IP").or.STRING_same(trim(BSK_mode),"IP")
     l_td_hartree = STRING_same(trim(Chi_mode),"HARTREE").or.STRING_same(trim(BSK_mode),"HARTREE")
     l_alda_fxc   = STRING_same(trim(Chi_mode),"ALDA").or.STRING_same(trim(BSK_mode),"ALDA")
     l_lrc_fxc    = STRING_same(trim(Chi_mode),"LRC")
     l_pf_fxc     = STRING_same(Chi_mode,'PF')
     l_bs_fxc     = STRING_same(trim(Chi_mode),"BSFXC").or.STRING_same(trim(BSK_mode),"BSFXC")
     l_tddft      = l_alda_fxc.or.l_lrc_fxc.or.l_bs_fxc
     l_td_hf      = STRING_same(trim(BSK_mode),"HF")
     l_td_sex     = STRING_same(trim(BSK_mode),"SEX")
     !
   end subroutine LOCAL_from_runlevels_to_logicals
   !
   subroutine LOCAL_dipole_bands_ordering()
     !
     implicit none
     logical :: all_bands,l_local,l_dip_appr_from_user
     !
     call parser('DipBandsALL',all_bands)
     !
     Dip%bands_ordered=.not.all_bands
     l_local=l_sc_run.or.l_real_time.or.l_fl_optics 
     if (l_local)         Dip%bands_ordered=.false.
     !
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
     !
   end subroutine LOCAL_dipole_bands_ordering
   !
   subroutine LOCAL_setup_before_input_IO()
     !
#if defined _OPENMP
     if (l_dipoles)          n_threads_DIP=0
     if (l_eval_collisions)  n_threads_FL=0
     if (l_fl_optics)        n_threads_FL=0
#endif
     !
   end subroutine LOCAL_setup_before_input_IO
   !
   subroutine LOCAL_after_input_IO
     !
     return
     !
   end subroutine LOCAL_after_input_IO
   !
   subroutine LOCAL_scatt_and_correlation_logicals( )
     !
     return
     !
   end subroutine LOCAL_scatt_and_correlation_logicals
   !
end function
