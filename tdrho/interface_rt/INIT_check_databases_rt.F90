!
! License-Identifier: GPL
!
! Copyright (C) 2019 The Yambo Team
!
! Authors (see AUTHORS file for details): AM DS
!
! headers
!
#include<collisions.h>
#include<y_memory.h>
!
subroutine INIT_check_databases_rt(X,Xbsk,qp,Xxcw,Xw,q,k,en,en_sc,Dip,lnstr,instr,INIT,&
&                               io_X_err,io_BS_err,io_BS_Fxc_err,io_QINDX_err)
 !
 use electrons,      ONLY:levels
 use X_m,            ONLY:X_t
 use DIPOLES,        ONLY:DIPOLE_t
 use frequency,      ONLY:w_samp
 use R_lattice,      ONLY:bz_samp
 use QP_m,           ONLY:QP_t
 use IO_int,         ONLY:io_control
 use IO_m,           ONLY:OP_RD_CL,DUMP,NONE
 use collision_ext,  ONLY:COH_collisions,HXC_collisions,P_collisions,GW_NEQ_collisions
 use real_time,      ONLY:RT_bands
 use collision_ext,  ONLY:COLL_bands
 use hamiltonian,    ONLY:H_ref_bands
# if !defined _PAR_IO
 use COLL_interfaces,ONLY:io_COLLISIONS
# endif
 !
 ! Define io_COLLs_header to handle either serial or parallel I/O
 !
 !
 use y_memory_alloc
 !
 implicit none
 !
 type(X_t)        :: X(5),Xbsk
 type(QP_t)       :: qp
 type(w_samp)     :: Xxcw,Xw(5)
 type(levels)     :: en,en_sc
 type(bz_samp)    :: q,k
 type(DIPOLE_t)   :: Dip
 !
 integer          :: lnstr
 character(lnstr) :: instr
 integer          :: INIT
 integer          :: io_X_err(5),io_BS_err,io_BS_Fxc_err,io_QINDX_err
 !
 ! Workspace
 !
 integer           :: io_ID,io_err
 !
#if defined _PAR_IO
 integer, external :: io_COLLs_header
#endif  
 !
 integer           :: io_G,io_OBS
 integer           :: io_COLLISIONS_err
 integer, external :: io_RT_components
 !
 ! BASICAL DATABASES
 !
 call INIT_check_databases(X,Xbsk,qp,Xxcw,Xw,q,k,en,en_sc,Dip,lnstr,instr,INIT,&
 &                               io_X_err,io_BS_err,io_BS_Fxc_err,io_QINDX_err)
 ! 
 if(any(COLL_bands(:)==0))  COLL_bands=(/1,en%nb/)
 if(any(H_ref_bands(:)==0)) H_ref_bands=(/1,en%nb/)
 if(any(RT_bands(:)==0))    RT_bands=(/1,en%nb/)
 !
 ! RT 
 !
 call io_control(ACTION=OP_RD_CL,COM=NONE,MODE=DUMP,SEC=(/1/),ID=io_ID)
 io_OBS=io_RT_components('OBSERVABLES',io_ID)
 call io_control(ACTION=OP_RD_CL,COM=NONE,MODE=DUMP,SEC=(/1/),ID=io_ID)
 io_G=io_RT_components('G_lesser_RESTART',io_ID)
 !
 ! COLLISIONS 
 !
 call io_control(ACTION=OP_RD_CL,COM=NONE,MODE=DUMP,SEC=(/1/),ID=io_ID)
 io_COLLISIONS_err=io_COLLs_header(io_ID,COH_collisions)
 call io_control(ACTION=OP_RD_CL,COM=NONE,MODE=DUMP,SEC=(/1/),ID=io_ID)
 io_COLLISIONS_err=io_COLLs_header(io_ID,HXC_collisions)
 call io_control(ACTION=OP_RD_CL,COM=NONE,MODE=DUMP,SEC=(/1/),ID=io_ID)
 io_COLLISIONS_err=io_COLLs_header(io_ID,GW_NEQ_collisions)
#if defined _QED
 call io_control(ACTION=OP_RD_CL,COM=NONE,MODE=DUMP,SEC=(/1/),ID=io_ID)
 io_COLLISIONS_err=io_COLLs_header(io_ID,P_collisions)
#endif
 !
end subroutine
