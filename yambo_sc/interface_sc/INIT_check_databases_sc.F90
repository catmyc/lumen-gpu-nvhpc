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
subroutine INIT_check_databases_sc(X,Xbsk,qp,Xxcw,Xw,q,k,en,en_sc,Dip,lnstr,instr,INIT,&
&                               io_X_err,io_BS_err,io_BS_Fxc_err,io_QINDX_err,io_SC_E_err)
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
 use hamiltonian,    ONLY:H_ref_bands
 use SC,             ONLY:SC_bands
 use collision_ext,  ONLY:COLL_bands  
#if !defined _PAR_IO
 use COLL_interfaces,ONLY:io_COLLISIONS
#endif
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
 integer          :: io_X_err(5),io_BS_err,io_BS_Fxc_err,io_QINDX_err,io_SC_E_err
 !
 ! Workspace
 !
 integer           :: io_ID,io_err
 !
#if defined _PAR_IO
 integer, external :: io_COLLs_header
#endif
 !
 integer           :: io_SC_V_err
 integer           :: io_COLLISIONS_err
 integer, external :: io_SC_components
 !
 ! BASICAL DATABASES
 !
 call INIT_check_databases(X,Xbsk,qp,Xxcw,Xw,q,k,en,en_sc,Dip,lnstr,instr,INIT,&
 &                               io_X_err,io_BS_err,io_BS_Fxc_err,io_QINDX_err)
 ! 
 if(any(COLL_bands(:)==0))  COLL_bands=(/1,en%nb/)
 if(any(H_ref_bands(:)==0)) H_ref_bands=(/1,en%nb/)
 if(any(SC_bands(:)==0))    SC_bands=(/1,en%nb/)
 ! 
 ! SC 
 !
 call io_control(ACTION=OP_RD_CL,COM=NONE,MODE=DUMP,SEC=(/1/),ID=io_ID)
 io_SC_V_err=io_SC_components('V',en_sc,io_ID)
 call io_control(ACTION=OP_RD_CL,COM=NONE,MODE=DUMP,SEC=(/1/),ID=io_ID)
 io_SC_E_err=io_SC_components('E',en_sc,io_ID)
 if (io_SC_E_err==0.and.io_SC_V_err/=0) io_SC_E_err=-1
 !
 ! COLLISIONS 
 !
 call io_control(ACTION=OP_RD_CL,COM=NONE,MODE=DUMP,SEC=(/1/),ID=io_ID)
 io_COLLISIONS_err=io_COLLs_header(io_ID,COH_collisions)
 call io_control(ACTION=OP_RD_CL,COM=NONE,MODE=DUMP,SEC=(/1/),ID=io_ID)
 io_COLLISIONS_err=io_COLLs_header(io_ID,HXC_collisions)
 !
end subroutine
