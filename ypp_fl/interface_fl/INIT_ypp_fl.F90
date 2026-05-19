!
! License-Identifier: GPL
!
! Copyright (C) 2025 The Yambo Team
!
! Authors (see AUTHORS file for details): DS
!
! headers
!
#include<y_memory.h>
!
subroutine INIT_ypp_fl(E,instr,FINALIZE)
 !
 use units,          ONLY:FS2AUT
 use YPPm,           ONLY:l_plot,l_SOC_map,l_map_kpts,l_mag,l_k_grid,l_high_sym_pts,BSiq,&
&                         l_free_hole,l_fix_syms,l_excitons,l_magnons,l_dipoles,l_exc_wf,DIPs_kind,&
&                         l_amplitude,l_bands,l_bz_grids,l_current,BANDS_bands,BSiq_via_command_line,&
&                         l_density,l_dos,l_electrons,l_q_grid,l_QP_DBs_create_and_modify,&
&                         l_QP_DBs_manipulate,l_random_grid,l_shifted_grid,l_sort,l_sp_wf,l_spin,&
&                         l_wannier,l_wavefunction,n_FineGd_DBs,n_u_interp_pts,n_u_k_pts,n_u_q_pts,&
&                         U_k_pts,U_interp_pts,U_q_pts,U_q_shifts,FineGd_DB1_paths,l_angular_momentum,l_position,&
&                         l_QP_DB_expand,l_average_eh,l_interp,l_regular_grid,DIPs
 use pars,           ONLY:pi,schlen
 use it_tools,       ONLY:ofiles_append,infile_dump,runlevel_is_on
 use it_m,           ONLY:initdefs,initmode,infile,nrnlvls,rnlvls,infile_verbosity,&
                          V_general,V_qp,V_all,V_real_time,V_nl_optics
 use drivers,        ONLY:infile_editing
 use com,            ONLY:write_to_report,repfile,inpfile_unit,repfile_unit
 use stderr,         ONLY:STRING_split,write_to_log,log_as_a_file,logfile,STRING_match,STRING_same,logfile_unit 
 use electrons,      ONLY:n_spin,n_spinor,levels
 use parallel_m,     ONLY:master_cpu
 use parallel_int,   ONLY:PP_wait
 use LIVE_t,         ONLY:live_timing_is_on
 use parser_m,       ONLY:PARSER_array
 use IO_int,         ONLY:io_control
 use IO_m,           ONLY:OP_RD_CL,DUMP,NONE
 use QP_m,           ONLY:QP_nb
 use electrons,      ONLY:levels,E_reset
 use YPP_real_time,  ONLY:l_RealTime,l_RT_dos,l_RT_abs,l_RT_bands,l_RT_DBs,l_RT_density,l_RT_G_two_times,&
&                         l_RT_energy,l_RT_lifetimes,l_RT_occupations,l_RT_time,l_RT_X,l_RTpump_Fermi,&
&                         l_RTpump_energy,Eh_pumped_pair_n_BZ_regions,Eh_pumped_pair_BZ_regions,&
&                         RT_conf,l_RT_pol,l_RT_fields
 use fields,         ONLY:n_ext_fields
 use real_time,      ONLY:RT_bands
 use YPP_real_time,  ONLY:l_FL_bands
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
 type(levels)     ::E
 character(*)     ::instr
 logical          ::FINALIZE
 !
 ! Work Space
 !
 logical          ::l_init_QP,l_flag
 type(initdefs)   ::defs
 integer          ::i1,i2,ID,io_err,i_cycle
 character(schlen)::rstr_piece(60) 
 !
 integer, external::io_RIM,io_COL_CUT,io_ATMPROJ_pwscf,io_DIPOLES
 logical, external::file_exists 
 !
 integer, external::io_RT_components,io_KB_pwscf,io_KB_abinit
 integer          ::io_RT_G_err,io_RT_OBS_err,io_KB_pwscf_err,io_KB_abinit_err
 integer, external::io_FL
 integer          ::io_Floquet
 !
 if (FINALIZE) then
   call call_INIT_load('Game_Over')
   if (master_cpu) then
     if(write_to_report) call initinfio(defs,repfile_unit)
     call ofiles_append(defs=defs)
     close(unit=repfile_unit)
   endif
   if(log_as_a_file) close(unit=logfile_unit)
#if defined _YAML_OUTPUT
   call yaml_close_stream(unit=of_yaml_IDs(repfile_index))
   if(log_as_a_file) call yaml_close_stream(unit=of_yaml_IDs(logfile_index))
   call f_lib_finalize()
#endif
   return
 endif
 !
 ! DATABASES 
 !===========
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
 io_KB_pwscf_err=io_KB_pwscf(ID)
 ! 
 call io_control(ACTION=OP_RD_CL,COM=NONE,SEC=(/1/),MODE=DUMP,ID=ID)
 io_KB_abinit_err=io_KB_abinit(ID)
 !
 call io_control(ACTION=OP_RD_CL,COM=NONE,SEC=(/1/),MODE=DUMP,ID=ID)
 io_Floquet=io_FL(ID)
 !
 ! ATOMIC PROJECTIONS pwscf
 !
 call io_control(ACTION=OP_RD_CL,COM=NONE,SEC=(/1/),MODE=DUMP,ID=ID)
 io_err=io_ATMPROJ_pwscf(ID)
 !
 ! rim
 !
 call io_control(ACTION=OP_RD_CL,COM=NONE,SEC=(/1/),MODE=DUMP,ID=ID)
 io_err=io_RIM(ID) 
 !
 ! cutoff
 !
 call io_control(ACTION=OP_RD_CL,COM=NONE,SEC=(/1/),MODE=DUMP,ID=ID)
 io_err=io_COL_CUT(ID) 
 !
 DIPs%ib= (/1,E%nb/)
 call io_control(ACTION=OP_RD_CL,COM=NONE,SEC=(/1/),MODE=DUMP,ID=ID)
 io_err=io_DIPOLES(DIPs,ID)
 !
 ! Defaults->Defs + Initialization
 !
 call call_INIT_load('create_shadow_vars')
 !
 ! Dump internally the input file
 !
 if (file_exists(trim(infile))) then
   !
   call infile_dump()
   !
   call INIT_input_file( )
   !
 endif
 !
 !Setup on the basis of the DB read/stdin variables
 !Here I can propose values to be written in the input file
 !
 call before_infile_write_setup( )
 !
 ! RunLevels on
 !
 call STRING_split(instr,rstr_piece)
 do i1=1,50
   if ( trim(rstr_piece(i1))=="jobstr" ) cycle
   if ( i1>1) then
     if (trim(rstr_piece(i1-1))=="jobstr" ) cycle
   endif
   !
   ! Verbosity
   !
   if (i1<50) then
     if( trim(rstr_piece(i1)) == 'infver' .and. STRING_same(rstr_piece(i1+1),'gen') ) infile_verbosity=V_general
     if( trim(rstr_piece(i1)) == 'infver' .and. STRING_same(rstr_piece(i1+1),'rt')  ) infile_verbosity=V_real_time
     if( trim(rstr_piece(i1)) == 'infver' .and. STRING_same(rstr_piece(i1+1),'nl')  ) infile_verbosity=V_nl_optics
     if( trim(rstr_piece(i1)) == 'infver' .and. STRING_same(rstr_piece(i1+1),'qp')  ) infile_verbosity=V_qp
     if( trim(rstr_piece(i1)) == 'infver' .and. STRING_same(rstr_piece(i1+1),'all') ) infile_verbosity=V_all
   endif
   !
   call initactivate(1,'ElecTemp BoseTemp StdoHash')
   !
   do i_cycle=1,2
     !
     do i2=1,nrnlvls
       if ( trim(rstr_piece(i1)) == trim(rnlvls(i2,1)) ) then
         infile_editing=.true.
         call initactivate(1,trim(rnlvls(i2,1)))
       endif
     enddo
     !
     if ( trim(rstr_piece(i1)) == 'electrons') then
       !
       l_bands          =STRING_match(rstr_piece(i1+1),'b')
       !
     endif
     !
     l_FL_Bands =  trim(rstr_piece(i1)) == 'floquet'
     !    
   enddo
 enddo
 !
 call call_INIT_load('load_defaults')
 !
 if (l_bands)        call initactivate(1,'bnds')
 if (l_FL_bands)     call initactivate(1,'floquet')
 !
 l_flag=.not.l_sort
 if (l_flag) call call_INIT_load('parser_input_file')
 !
 l_bands     =runlevel_is_on('bnds')
 !
 l_FL_Bands=runlevel_is_on('floquet')
 !
 l_electrons=runlevel_is_on('electrons')
 Write(*,*) " electrds is ",l_electrons
 !
 if (l_bands.and.n_spinor==2) call initactivate(1,'WFReference')
 !
 if (l_electrons.and.l_bands) then
   !
   call initactivate(1,"PROJECT_mode PROJECT_threshold")  
   call initactivate(1,"INTERP_mode INTERP_Shell_Fac INTERP_NofNN")
   call initactivate(1,"OutputAlat cooIn cooOut NormN NelFac")
   call initactivate(1,"BANDS_bands")
   call initactivate(1,"CIRCUIT_E_DB_path BANDS_path BANDS_steps BANDS_built_in")
   call INIT_QP_ctl_switch('G')
   call USER_vector_handle("BANDS_kpts",3)
   !
 endif
 !
 if (l_FL_Bands) then
   !
   call initactivate(1,"OutputAlat cooIn cooOut NormN NelFac")
   call initactivate(1,"CIRCUIT_E_DB_path BANDS_path BANDS_steps BANDS_built_in")
   call initactivate(1,"INTERP_mode OutputAlat cooIn cooOut NormN NelFac")
   call initactivate(1,"INTERP_Shell_Fac INTERP_NofNN")
   call initactivate(1,"FreqIndx")
   !
 endif
 !
 !
 ! Check for existing QP control fields to be proposed in the new input files
 !
 call QP_state_table_setup(E,1,1,.true.)
 !
 if (infile_editing) then
   inpfile_unit=12
   open(unit=inpfile_unit,file=trim(infile))
   call initinfio(defs,inpfile_unit)
   close(inpfile_unit)
   call PP_wait()
 endif
 !
 if (l_FL_bands) call USER_vector_handle("BANDS_kpts",3)
 !
 ! Input file
 !
 if (infile_editing) then
   open(unit=inpfile_unit,file=trim(infile))
   call initinfio(defs,inpfile_unit)
   close(inpfile_unit)
   call PP_wait()
   return
 endif
 !
 ! LOG/REP files
 !
 live_timing_is_on =master_cpu.and..not.infile_editing
 write_to_report   =master_cpu.and..not.infile_editing
 write_to_log      =master_cpu.and..not.infile_editing
 !
 call INIT_report_and_log_files()
 !
 contains
   !
   subroutine call_INIT_load(mode) 
     character(*)::mode
     !
     if (mode=='create_shadow_vars') initmode=0
     if (mode=='load_defaults') initmode=1
     if (mode=='Close_G_vectors') initmode=2
     if (mode=='Game_Over') initmode=3
     if (mode=='parser_input_file') initmode=4
     call INIT_ypp_load_fl(defs)
     !
   end subroutine
   !
   subroutine before_infile_write_setup 
     !
     use YPPm,           ONLY:DOS_bands,SOC_bands_to_map,DIPs_C_bands,DIPs_V_bands
     use electrons,      ONLY:n_bands
     !
     ! After DB reading/stdin logicals I propose here values for the input file
     ! 
     SOC_bands_to_map=(/ 1, n_bands /)
     BANDS_bands=(/1,n_bands/)
     DOS_bands=(/1,n_bands/)
     DIPs_C_bands=DIPs%ib
     DIPs_V_bands=DIPs%ib
     !
   end subroutine
   !
   subroutine USER_vector_handle(field,M)
     !
     use parser_m,       ONLY:PARSER_array
     !
     character(*)::field
     integer     ::M,N,nq_s
     !
     call PARSER_array(mode="REAL dimensions",VAR=field,N=N,M=M)
     !
     if (field=="GWKpts") then
       if (N> 0) n_u_k_pts=N
       if (N==0) n_u_k_pts=1
       YAMBO_ALLOC(U_k_pts,(n_u_k_pts,3))
       if (N> 0) call PARSER_array(mode="read",VAR=field,N=N,M=3,R_v=U_k_pts)
       if (N==0) U_k_pts=0.
       call PARSER_array(mode="write",VAR=field,DESC='K points list',N=n_u_k_pts,M=3,R_v=U_k_pts)
     else if (field=="BANDS_kpts") then
       if (N> 0) then 
         n_u_interp_pts=N
         YAMBO_ALLOC(U_interp_pts,(n_u_interp_pts,3))
         call PARSER_array(mode="read",VAR=field,N=N,M=3,R_v=U_interp_pts)
         call PARSER_array(mode="write",VAR=field,DESC='K points of the bands circuit',&
&                          N=n_u_interp_pts,M=3,R_v=U_interp_pts)
       else
         n_u_interp_pts=0
         call PARSER_array(mode="write",VAR=field,DESC='K points of the bands circuit',N=0,M=3)
       endif
     else if (field=="Qpts") then
       if (N> 0) n_u_q_pts=N
       if (N==0) n_u_q_pts=1
       YAMBO_ALLOC(U_q_pts,(n_u_q_pts,3))
       if (N> 0) call PARSER_array(mode="read",VAR=field,N=N,M=3,R_v=U_q_pts)
       if (N==0) U_q_pts=0.
       call PARSER_array(mode="write",VAR=field,DESC='Q points list',&
&                        N=n_u_q_pts,M=3,R_v=U_q_pts)
     else if (field=="KShift") then
       U_q_shifts=0.
       if (N> 0) call PARSER_array(mode="read",VAR=field,N=min(N,3),M=3,R_v=U_q_shifts)
       call PARSER_array(mode="write",VAR=field,DESC='K-grid shifts (max 3)',&
&                        N=3,M=3,R_v=U_q_shifts)
     endif
     !
   end subroutine
   !
end subroutine
