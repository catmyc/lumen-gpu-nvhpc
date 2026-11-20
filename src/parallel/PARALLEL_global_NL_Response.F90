!
! License-Identifier: GPL
!
! Copyright (C) 2026 The Lumen Team
!
! Authors (see AUTHORS file for details): CA
!
subroutine PARALLEL_global_NL_Response(E,Xk,q)
 !
 ! Parallel environment of the sum-over-states nonlinear responses (nl_response:
 ! Shift_Current, Injection_Current, SHG). Same structure of "Non_Linear":
 !
 !   NR_CPU   = "nw nk"     NR_ROLEs = "w k"
 !
 ! w : frequencies of the response function (Xw%p), PAR_IND_freqs
 ! k : IBZ k-points, PAR_IND_Xk_ibz, and the BZ points of their stars, PAR_IND_Xk_bz
 !
 ! Each CPU computes the contribution of its (k,w) pairs; the results are summed over
 ! all CPUs (mpi_comm_world) at the end of each response routine.
 ! Dipoles and overlaps are NOT distributed (the k-derivatives need the neighbours):
 ! they are read on all CPUs (PAR_K_scheme "Kdef" in NL_resp_driver).
 !
 use electrons,     ONLY:levels
 use R_lattice,     ONLY:bz_samp
 use IO_int,        ONLY:IO_and_Messaging_switch
 use parallel_int,  ONLY:PARALLEL_index,PARALLEL_assign_chains_and_COMMs,PARALLEL_live_message
 use parallel_m,    ONLY:COMM_copy,PAR_build_index,master_cpu
 ! COMMUNICATORS
 use parallel_m,    ONLY:PAR_COM_freqs_INDEX,PAR_COM_freqs_A2A,PAR_COM_Xk_ibz_INDEX,PAR_COM_Xk_ibz_A2A
 ! IND
 use parallel_m,    ONLY:PAR_IND_freqs,PAR_IND_Xk_ibz,PAR_IND_Xk_bz
 ! INDEX
 use parallel_m,    ONLY:PAR_freqs_index,PAR_Xk_ibz_index,PAR_Xk_bz_index
 ! DIMENSIONS
 use parallel_m,    ONLY:PAR_n_freqs,PAR_Xk_nbz,PAR_Xk_nibz
 ! ID's
 use parallel_m,    ONLY:PAR_IND_freqs_ID,PAR_IND_Xk_bz_ID,PAR_IND_Xk_ibz_ID
 use nl_resp,       ONLY:NR_n_freqs
 !
 implicit none
 !
 type(levels)         :: E
 type(bz_samp)        :: Xk,q
 !
 CALL PARALLEL_structure(2,(/"w ","k "/))
 !
 call PARALLEL_assign_chains_and_COMMs(2,COMM_index_1=PAR_COM_freqs_INDEX, &
&                                        COMM_index_2=PAR_COM_Xk_ibz_INDEX,&
&                                        COMM_A2A_1=PAR_COM_freqs_A2A)
 !
 ! No internal A2A communicator when k is not distributed
 if (PAR_COM_Xk_ibz_INDEX%n_CPU==1) call COMM_copy(PAR_COM_freqs_A2A,PAR_COM_Xk_ibz_A2A)
 !
 ! Frequencies
 !=============
 call PARALLEL_index(PAR_IND_freqs,(/NR_n_freqs/),COMM=PAR_COM_freqs_INDEX)
 PAR_IND_freqs_ID=PAR_COM_freqs_INDEX%CPU_id
 PAR_n_freqs     =PAR_IND_freqs%n_of_elements(PAR_IND_freqs_ID+1)
 call PARALLEL_live_message("Freqs",ENVIRONMENT="NL_Response",LOADED=PAR_n_freqs,&
&                           TOTAL=NR_n_freqs,NCPU=PAR_COM_freqs_INDEX%n_CPU)
 allocate(PAR_freqs_index(NR_n_freqs))
 call PAR_build_index(PAR_IND_freqs,NR_n_freqs,PAR_freqs_index,PAR_n_freqs)
 !
 ! K-points (IBZ) and their stars in the BZ
 !==========================================
 call PARALLEL_index(PAR_IND_Xk_ibz,(/Xk%nibz/),COMM=PAR_COM_Xk_ibz_INDEX)
 PAR_IND_Xk_ibz_ID=PAR_COM_Xk_ibz_INDEX%CPU_id
 PAR_Xk_nibz=PAR_IND_Xk_ibz%n_of_elements(PAR_IND_Xk_ibz_ID+1)
 allocate(PAR_Xk_ibz_index(Xk%nibz))
 call PAR_build_index(PAR_IND_Xk_ibz,Xk%nibz,PAR_Xk_ibz_index,PAR_Xk_nibz)
 !
 allocate(PAR_Xk_bz_index(Xk%nbz))
 call PARALLEL_distribute_BZk_using_IBZk(PAR_COM_Xk_ibz_INDEX,Xk,PAR_IND_Xk_ibz,PAR_IND_Xk_ibz_ID,&
&                                        PAR_IND_Xk_bz, PAR_IND_Xk_bz_ID,&
&                                        PAR_Xk_bz_index,PAR_Xk_nbz)
 !
 call PARALLEL_live_message("K(ibz)",ENVIRONMENT="NL_Response",&
&                           LOADED=PAR_Xk_nibz,TOTAL=Xk%nibz,NCPU=PAR_COM_Xk_ibz_INDEX%n_CPU)
 !
 ! Output: the responses are reduced on all CPUs, only the master writes
 !
 call IO_and_Messaging_switch("+io_out",CONDITION=master_cpu)
 call IO_and_Messaging_switch("+output",CONDITION=master_cpu)
 !
end subroutine PARALLEL_global_NL_Response
