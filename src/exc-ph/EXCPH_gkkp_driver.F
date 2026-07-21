!
!        Copyright (C) 2025-2026 the Lumen team
!              https://www.lumen-code.org/
!
! Authors (see AUTHORS file for details): AM FP AC DS PMI
!
! headers
!
#include<y_memory.h>
!
subroutine EXCPH_gkkp_driver(E,k,q,X)
 !! **EXCPH_gkkp_driver - Exciton-Phonon Coupling Matrix Element Calculation**
 !!
 !! Computes exciton-phonon matrix elements by combining electron-phonon couplings
 !! with exciton wavefunctions. The calculation involves rotating exciton states to
 !! different q-points in the Brillouin zone and evaluating the coupling strength.
 !!
 !! **Physical Quantity**:
 !!
 !! G^{exc}_{\alpha,\beta}(q,\nu) = ⟨\alpha,q+Q=q|\partial_q V_\nu|\beta,Q=0⟩
 !!
 !! where \alpha, \beta are exciton state indices, q is the phonon wavevector, and \nu is the
 !! phonon branch. This matrix element describes how a phonon with branch \nu at
 !! wavevector q couples initial exciton state \beta at Gamma (Q=0) to final exciton
 !! state \alpha at q-point Q=q. 
 !!
 !! Current implementation assumes initial exciton at Q=0 (Gamma point only).
 !! The most general form allows arbitrary Q: G^{exc}(Q,q,\nu), but this code restricts
 !! to the case where exciton momentum transfer equals phonon momentum.
 !!
 !! **Main Algorithm**:
 !!   1. Load electron-phonon matrix elements (gkkp_expanded) from database
 !!   2. Setup q-point and k-point Brillouin zone tables and symmetry operations
 !!   3. For each q-point in IBZ:
 !!      - Load exciton wavefunctions at this q-point
 !!      - Rotate wavefunctions using symmetry operations
 !!      - For each phonon branch:
 !!        * Call EXCPH_gkkp_eval to compute coupling matrix elements
 !!        * Save results to disk
 !!   4. Write complete exciton-phonon database to disk
 !!
 !! **Input Parameters**:
 !!   - E: Electronic structure (bands, energies, occupations)
 !!   - k: k-point grid in the Brillouin zone
 !!   - q: q-point grid for phonons
 !!   - \chi: Response function data structure
 !!
 !! **Output**:
 !!   - EXCPH_gkkp database file containing matrix elements
 !!
 !! **References**:
 !!   - Paleari et al., PhysRevLett.122.187401
 use pars,           ONLY:SP,cZERO,schlen
 use electrons,      ONLY:levels
 use R_lattice,      ONLY:bz_samp,qindx_B
 use D_lattice,      ONLY:nsym
 use parser_m,       ONLY:parser
 use X_m,            ONLY:X_t
 use BS_solvers,     ONLY:BS_mat,BSS_eh_table,BSS_eh_table_m1,BSS_alloc,BSS_free,BSS_n_eig
 use BS,             ONLY:BS_H_dim
 use ELPH,           ONLY:elph_branches,l_GKKP_expanded_DB_exists,Q_io_map
 use IO_m,           ONLY:NONE,OP_APP_CL,OP_RD_CL,DUMP,OP_RD,RD_CL_IF_END,OP_WR_CL,deliver_IO_error_message, &
&                         REP,VERIFY,WR_CL,OP_WR,WR_CL_IF_END,manage_action
 use IO_int,         ONLY:io_control
 use interfaces,     ONLY:EXC_WF_symm_qpoint
 use EXCPH,          ONLY:BS_mat_in,BS_mat_out,BSS_eh_table_in,EXCPH_gkkp,BS_E_in,BS_E,BSS_eh_table_m1_in,&
&                         EXCPH_states,EXCPH_sum,k_plus_q_table,build_Q_map,EXCPH_q, &
&                         EXCPH_gkkp_alloc,EXCPH_gkkp_free,l_const_elph,l_abs_elph,l_abs_exc,l_elec_only,l_hole_only, &
&                         n_exc_in,n_exc_out,BSE_alloc,BSE_free,BSE_in_alloc,BSE_out_alloc,BSE_in_free, &
&                         l_EXCPH_Gamma_only
 use LIVE_t,         ONLY:live_timing
 use timing_m,       ONLY:timing
 use com,            ONLY:msg
 use parallel_m,    ONLY:PP_indexes,myid,PP_indexes_reset, master_cpu, ncpu
 use parallel_int,  ONLY:PP_redux_wait,PARALLEL_index, PP_wait, PP_send_and_receive
 !
 use y_memory_alloc
 !
 implicit none
 !
 type(levels)      ::E
 type(bz_samp)     ::k,q
 type(X_t)         ::X
 type(PP_indexes)  :: px
 !
 ! Work Space
 !
 integer, external     :: io_ELPH,io_EXCPH_gkkp,io_RIM
 integer, allocatable  :: S_index(:)
 integer  :: ID_phases
 integer  :: ID_gkkp,ID_exc_gkkp,io_err,io_ID,IO_ACT
 integer  :: il,iq_bz,iq,i_star,iq_s,elph_branches_save(2),iq_db
 integer  :: beta_local(2),n_beta_local,first_rot,nq_ibz_loop,nq_bz_loop,ik_bz
 integer  :: i_src,b_src(2)
 integer, allocatable :: beta_bounds_all(:,:)
 logical  :: l_min_mem
 ! Debug
 !integer :: ik
 !open(1, file='K_grid_bz.dat')
 !
 call section('*','Excitonic gkkp')
 !======================================
 !
 ! Define n_exc_in
 !
 n_exc_in= EXCPH_states(2)-EXCPH_states(1)+1
 n_exc_out=EXCPH_sum(2)   -EXCPH_sum(1)+1
 !
 ! Check if Lout and Lin are present
 ! and read their kind
 ! 
 ! Load RIM if present
 !
 call io_control(ACTION=OP_RD_CL,COM=NONE,SEC=(/1/),MODE=DUMP,ID=io_ID)
 io_err=io_RIM(io_ID)
 !
 if(io_err==0) call msg('sr','RIM found and loaded')
 !
 call EXCPH_load_L(1,X,'check','Lout')
 call EXCPH_load_L(1,X,'check','Lin')
 !
 call parser('ConstElph',l_const_elph)
 call parser('AbsElph',  l_abs_elph)
 call parser('AbsExc',   l_abs_exc)
 call parser('ElectronContributionOnly', l_elec_only)
 call parser('HoleContributionOnly', l_hole_only)
 if (l_const_elph) call warning('Constant electron-phonon coupling')
 if(l_abs_elph) call warning('Absolute value of electron-phonon coupling ')
 if(l_abs_exc)  call warning('Absolute value of exciton wave functions  ')
 if(l_elec_only) call warning('Only electron contribution to the exciton-phonon coupling')
 if(l_hole_only) call warning('Only hole contribution to the exciton-phonon coupling')
 !
 elph_branches_save  =elph_branches
 call io_control(ACTION=OP_RD_CL,COM=REP,MODE=DUMP,SEC=(/1/),ID=ID_gkkp)
 ! Here we read the fully k-expanded and q-expanded matrix elements from the SAVE. 
 io_err=io_ELPH(ID_gkkp,'gkkp_expanded')
 elph_branches =elph_branches_save
 !
 ! We build the q-phonon / q-yambo map only in the case without symmetries,
 ! where we expect the indices to differ.
 if(io_err==0) then
   l_GKKP_expanded_DB_exists=.true.
   call ELPH_databases_grids_map(k,q)
   if (.not.l_EXCPH_Gamma_only) then 
   !build_Q_map is not used in and q=0 subrotuines and gives an error otherwise
   call k_ibz2bz(q,"i",.false.)
   call build_Q_map(q)
   call k_ibz2bz(q,"d",.false.)
   endif
 endif
 !
 ! Check if exciton-phonon matrix elements have been already calculated
 ! and are consistent with the Lin and Lout specified in input
 !
 call io_control(ACTION=OP_RD_CL,COM=REP,SEC=(/1/),MODE=VERIFY,ID=ID_exc_gkkp)
 io_err=io_EXCPH_gkkp(ID_exc_gkkp)
 !
 if(io_err==0) return
 if(io_err/=0) call warning("[EXCPH] Exc-ph matrix elements not correct or missing. To be computed")
 !
 call timing('EXCPH_gkkp',OPR='start')
 !
 call k_build_up_BZ_tables(k)
 call k_build_up_BZ_tables(q)
 !
 ! Gamma-only mode (used by Raman runlevel): 
 ! compute and write only the iq=1 fragment. 
 !
 nq_ibz_loop=q%nibz ; nq_bz_loop=q%nbz
 if (l_EXCPH_Gamma_only) then
   nq_ibz_loop=1 ; nq_bz_loop=1
   call msg('sr','[EXCPH] Gamma-only mode: computing the q=1 fragment only')
 endif
 !
 l_min_mem=.false.
 !
 ! Pre-requisite: calculate electronic phases (needed to rotate the excitonic wavefunctions)
 ID_phases=0
 if(nsym>1 .and. .not.l_EXCPH_Gamma_only) call ELEC_WF_phases(E,k,l_min_mem,ID_phases)
 !
 call EXCPH_load_L(1,X,'check','Lin') ! At present the Lin can be only gamma iq=1
 !
 call BSS_alloc()
 !
 call BSE_alloc(k,q,l_skip_mat=.true.)
 !
 ! MPI distribution over the scattered exciton states (beta): each task
 ! rotates and computes only a contiguous beta slice of BS_mat_out AND
 ! holds only its beta slab of EXCPH_Gkkp. No reduction is performed:
 ! the slabs are written to the DB as disjoint hyperslabs (parallel
 ! netCDF) or streamed one at a time to the master (serial netCDF).
 !
 call PP_indexes_reset(px)
 call PARALLEL_index(px,uplim=EXCPH_sum(2:2),low_range=EXCPH_sum(1:1),CONSECUTIVE=.TRUE.)
 beta_local(1)=px%first_of_1D(myid+1)
 beta_local(2)=px%last_of_1D(myid+1)
 if (px%n_of_elements(myid+1)==0) beta_local=(/1,0/) ! idle task (more tasks than beta states)
 n_beta_local=beta_local(2)-beta_local(1)+1
 !
 ! first_rot keeps the original correspondence between the DB state index
 ! (EXCPH_states(1) based) and the BS_mat_out column (EXCPH_sum(1) based),
 ! restricted to this task's beta slice
 first_rot=EXCPH_states(1)+(beta_local(1)-EXCPH_sum(1))
 !
#if !defined _PAR_IO
 !
 ! All-task table of the beta slabs (needed by the serial-netCDF
 ! streamed-gather write of the exc-ph DB)
 !
 YAMBO_ALLOC(beta_bounds_all,(2,ncpu))
 beta_bounds_all=0
 beta_bounds_all(:,myid+1)=beta_local
 call PP_redux_wait(beta_bounds_all)
#endif
 !
 ! Alloc BS_in variables
 !
 call BSE_in_alloc(k)          ! computed at the BSE step
 call BSE_out_alloc(beta_local) ! rotated via unitary transformations (local beta slice only)
 !
 ! Sliced eigenvector reads: the full BS_mat(BS_H_dim,BSS_n_eig) is never
 ! allocated in this driver. The alpha columns of the Lin are read directly
 ! into BS_mat_in; the local beta columns of the Lout (read at each q in the
 ! main loop below) go into the module BS_mat, allocated here as a slice
 ! whose column bounds are the GLOBAL state indices. EXC_WF_symm_qpoint
 ! addresses BS_mat by global state index (S_index is trivial in this
 ! driver), so it operates on the slice unchanged and in-bounds.
 !
 YAMBO_ALLOC(BS_mat,(BS_H_dim,first_rot:first_rot+n_beta_local-1))
 BS_mat=cZERO
 call EXCPH_load_L_slice(1,X,'Lin',EXCPH_states,BS_mat_in)
 !
 ! Sorting index is trivial, no sorting done in exc-ph.
 allocate(S_index(BSS_n_eig))
 do il=1,BSS_n_eig
   S_index(il)=il
 enddo
 !
 ! Allocate EXCPH_gkkp
 !
 ! Each task allocates ONLY its beta slab of the coupling: no PP_redux
 ! is performed and the full matrix is never assembled in memory
 call EXCPH_gkkp_alloc(beta_local)
 !
 ! K plus q table
 !
 if (l_EXCPH_Gamma_only) then
   ! k+Gamma=k for all k: no qindx_B (BSEscatt setup) needed
   do ik_bz=1,k%nbz
     k_plus_q_table(ik_bz,1)=ik_bz
   enddo
 else
   call build_k_plus_q_table()
 endif
 !
 ! BSS_eh_table_m1
 !
 call build_inverse_BS_eh_table_from_BSS_table(k%nbz)
 !
 ! Save the Lin in information (BS_mat_in already filled by EXCPH_load_L_slice)
 !
 BSS_eh_table_in   =BSS_eh_table
 BSS_eh_table_m1_in=BSS_eh_table_m1
 BS_E_in           =BS_E
 !
 ! Open gkkp_expanded
 !
 elph_branches_save  =elph_branches
 call io_control(ACTION=OP_RD,COM=REP,MODE=VERIFY,SEC=(/1/),ID=ID_gkkp)
 io_err=io_ELPH(ID_gkkp,'gkkp_expanded')
 call deliver_IO_error_message(io_err,"GKKP")
 elph_branches =elph_branches_save
 !
 if (io_err/=0) call error('El-Ph database not found')
 !
 ! Write headers (master only, self-contained open/write/close: the
 ! fragments below are written with their own open/append/close cycles)
 if (master_cpu) then
   call io_control(ACTION=OP_WR_CL,SEC=(/1/),ID=ID_exc_gkkp)
   io_err=io_EXCPH_gkkp(ID_exc_gkkp)
 endif
 call PP_wait()
 !
 ! Get q-point coordinates in the q-BZ
 YAMBO_ALLOC(EXCPH_q,(q%nbz,3))
 call get_excph_q_momenta()
 !
 ! Main q-loop
 !
 !call k_ibz2bz(k,"i",.false.)
 call live_timing('Excitonic Gkkp',nq_bz_loop*(elph_branches(2)-elph_branches(1)+1))
 !
 do iq=1,nq_ibz_loop
   !
   !if (.not.px%element_1D(iq)) cycle
   !
   if(iq>1) call EXCPH_load_L(iq,X,'check','Lout')
   if (n_beta_local>0) call EXCPH_load_L_slice(iq,X,'Lout',(/first_rot,first_rot+n_beta_local-1/),BS_mat)
   !
   do i_star=1,q%nstar(iq)
     !
     iq_s=q%star(iq,i_star)
     iq_bz = q%k_table(iq,iq_s)
     !
     BS_mat_out=cZERO
     ! Here we obtain the rotated BS_mat_out at iq_bz for the local beta
     ! slice only (states first_rot:first_rot+n_beta_local-1, read from the
     ! Lout DB into the sliced BS_mat above)
     if (n_beta_local>0) &
&      call EXC_WF_symm_qpoint(k,q,first_rot,n_beta_local,iq,iq_s,1,ID_phases,S_index,BS_mat_out,l_min_mem_in=l_min_mem)
     !
     EXCPH_gkkp          =cZERO
     !
     ! Read the gkkp fragment for this q-point once
     ! (it holds all the branches; it was previously re-read per branch)
     !
     iq_db=Q_io_map(iq_bz)
     IO_ACT=manage_action(RD_CL_IF_END,iq_bz,1,nq_bz_loop)
     call io_control(ACTION=IO_ACT,SEC=(/iq_db+1/),ID=ID_gkkp)
     io_err=io_ELPH(ID_gkkp,'gkkp_expanded')
     if (io_err/=0) call error(" Error reading gkkp_expanded")
     !
     ! All the branches on every task; the work is distributed over the
     ! beta slice inside EXCPH_gkkp_eval
     do il=elph_branches(1),elph_branches(2)
       !
       call EXCPH_gkkp_eval(iq_s,iq_bz,il,k,q,beta_local) ! Calculation of the exc-ph matrix element at iq_bz
       !
       call live_timing(steps=1)
       !
     enddo
     !
     !iq_db=Q_io_map(iq_bz)
     !if (iq_db/=iq_bz) write(*,*) "WARNING: iq_db/=iq_bz",iq_db,iq_bz
     !
     ! I/O: each task computed its own beta slab of EXCPH_Gkkp; NO
     ! reduction is performed, the full matrix is never assembled
     !=====
#if defined _PAR_IO
     !
     ! Parallel netCDF: all tasks open the fragment collectively and each
     ! writes its own beta slab (independent data writes, disjoint slabs)
     !
     call io_control(ACTION=OP_APP_CL,SEC=(/iq_bz+1/),ID=ID_exc_gkkp,DO_IT=.TRUE.)
     io_err=io_EXCPH_gkkp(ID_exc_gkkp)
#else
     !
     ! Serial netCDF: streamed gather. The master writes its own slab,
     ! then receives the other tasks' slabs one at a time (re-allocating
     ! EXCPH_Gkkp to the source bounds) and writes each one. The master
     ! memory never exceeds a single slab.
     !
     do i_src=0,ncpu-1
       b_src=beta_bounds_all(:,i_src+1)
       if (b_src(2)<b_src(1)) cycle ! idle task, no slab
       if (i_src>0) then
         if (myid==i_src) call PP_send_and_receive("send",EXCPH_Gkkp,node=0)
         if (master_cpu) then
           call EXCPH_gkkp_free()
           call EXCPH_gkkp_alloc(b_src)
           call PP_send_and_receive("receive",EXCPH_Gkkp,node=i_src)
         endif
       endif
       if (master_cpu) then
         call io_control(ACTION=OP_APP_CL,SEC=(/iq_bz+1/),ID=ID_exc_gkkp)
         io_err=io_EXCPH_gkkp(ID_exc_gkkp)
       endif
     enddo
     !
     ! Restore the master's own slab bounds for the next q-star
     if (master_cpu.and.ncpu>1) then
       call EXCPH_gkkp_free()
       call EXCPH_gkkp_alloc(beta_local)
     endif
#endif
     call PP_wait()
     !
   enddo
   !
 enddo
 !
 !
 call live_timing( )
 !
 !write(*,*) "Before PP_redux_wait"
 !call PP_redux_wait(EXCPH_Gkkp)
 !write(*,*) "After PP_redux_wait"
 !
 call PP_indexes_reset(px)
#if !defined _PAR_IO
 YAMBO_FREE(beta_bounds_all)
#endif
 call BSS_free()
 call BSE_free()
 call BSE_in_free()
 call EXCPH_gkkp_free()
 !
 ! Report all relevant data of the exciton-phonon coupling
 !
 YAMBO_FREE(EXCPH_q)
 ! 
 call timing('EXCPH_gkkp',OPR='stop')
 !
 return
 !
 contains
   !
   subroutine get_excph_q_momenta()
     !    
     integer iq,i_star,iq_s,iq_bz
     !
     call k_ibz2bz(q,"i",.false.)
     !
     do iq=1,q%nibz
       !
       do i_star=1,q%nstar(iq)
         !
         iq_s=q%star(iq,i_star)
         iq_bz = q%k_table(iq, iq_s)
         !
         EXCPH_q(iq_bz,:) = q%ptbz(iq_bz,:)
         !
       enddo
     enddo
     !
     call k_ibz2bz(q,"d",.false.)
     !
   end subroutine get_excph_q_momenta
   !
   subroutine build_k_plus_q_table()
     !      
     use parallel_int,        ONLY:PARALLEL_global_indexes
     use R_lattice,           ONLY:bse_scattering
     !
     !integer, external ::qindx_B_init,qindx_B_close,io_QINDX 
     !integer :: qindx_ID,qindx_ID_frag,qindx_tmp(2),ID,io_err
     integer, external ::io_QINDX 
     integer :: ID,io_err
     integer :: ik_bz,iq_bz,ip_bz
     !
     if(.not.bse_scattering) call error(' Please run setup with BSEscatt flag ')
     !
     call PARALLEL_SETUP_K_scheme("Kdef")
     !
     ! here qindx_B is allocated
     call io_control(ACTION=OP_RD_CL,COM=REP,SEC=(/5/),ID=ID)
     io_err=io_QINDX(k,q,ID,'minus_q')
     if (io_err/=0) then
       call msg('s',"Missing k/q scattering database")
       call error("Please run a setup with the BSEscatt flag activated")
     endif
     !
     call live_timing('K plus q table',k%nbz)
     do ik_bz=1,k%nbz
       call live_timing(steps=1)
       IQ_bz_loop: do iq_bz=1,q%nbz
         do ip_bz=1,k%nbz
           if (qindx_B(ik_bz,ip_bz,1)==iq_bz) then
             k_plus_q_table(ik_bz,iq_bz)=ip_bz
             cycle IQ_bz_loop
           endif
         enddo
       enddo IQ_bz_loop
     enddo
     call live_timing( )
     !
   end subroutine build_k_plus_q_table
   !
end subroutine
