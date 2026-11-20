!
! License-Identifier: GPL
!
! Copyright (C) 2006 The Yambo Team
!
! Authors (see AUTHORS file for details): AM DS
!
subroutine INIT_activate_fl()
 !
 use BS_solvers,     ONLY:BSS_mode
 use QP_m,           ONLY:QP_solver,COHSEX_use_empties
 use stderr,         ONLY:intc,STRING_match
 use global_XC,      ONLY:WF_exx_fraction,WF_exx_screening
 use fields,         ONLY:n_ext_fields
 use hamiltonian,    ONLY:H_potential
 use drivers,        ONLY:l_dipoles,l_optics,l_bse,l_eval_collisions, &
 &                        l_fl_optics
 !
 implicit none
 !
 integer          :: i1
 character(2)     :: X_kind
 !
 call INIT_activate()
 !
 if (l_eval_collisions .or.l_fl_optics) then
   call CPU_activate("FL")
   call initactivate(1,'FL_Threads')
 endif
 !
 if (l_dipoles) call initactivate(1,'EvPolarization')
 !
 ! BSE
 !
 if (l_optics.and.l_bse) call initactivate(1,'EvPolarization')
 !
 ! Collisions
 !
 if (l_eval_collisions) then
   !
   call initactivate( 0,'COLLBands COLLFrozenBands COLLBseMem')
   !
   if ( .not. STRING_match(trim(H_potential),"NONE") ) call initactivate(1,'HXC_Potential')
   !
   call initactivate( 1,'FFTGvecs')
   !
   call initactivate( 1,'COLLCut')
   !
   call initactivate(-1,'QpntsRXs')
   !
   if( index(H_potential,"IP")>0 )  call initactivate(1,'HARRLvcs ALLGHAR')
   if( index(H_potential,"HARTREE")>0 .or. index(H_potential,"DEFAULT")>0 )  call initactivate(1,'HARRLvcs ALLGHAR')
   if( index(H_potential,"GS_XC")>0   .or. index(H_potential,"DEFAULT")>0 ) call initactivate(1,'VXCRLvcs UseNLCC FxcLibxc')
   !
   if (l_eval_collisions) then
     if( STRING_match(trim(H_potential),"SEX").or.&
&        STRING_match(trim(H_potential),"FOCK") ) call initactivate(1,'EXXRLvcs ALLGexx')
     if( STRING_match(trim(H_potential),"SEX").or.&
&        STRING_match(trim(H_potential),"COH") ) call initactivate(1,'CORRLvcs ALLGexx')
   endif
   !
 endif
 !
 if (l_fl_optics) then
   call initactivate(1,'NLBands NLEnRange NLEnSteps NLDamping NLCorrelation NoUseSymm FrNoPerP')
   call initactivate(1,'FFTGvecs HARRLvcs EXXRLvcs Dephase FL_2D_ild')
   call initactivate(1,'Field1_Dir Field1_Int Field1_Phase')
   call initactivate(1,'Xorder Xadd_mode Xthresh_1 Xthresh_2 Xthresh_3 FL_solver')
   call initactivate(1,'FL_deg_thresh FL_deg_lift S_inv_mode FL_beta FL_max_it')
   call initactivate(1,'Field1_Phase,FL_2D_ild, FL_Pade')
   call init_QP_ctl_switch('G')
 endif
 !
 contains
   !
   subroutine CPU_activate(what)
     character(*) :: what 
#if defined _MPI
     call initactivate(1,what//"_CPU")
     call initactivate(1,what//"_ROLEs")
#endif
     !
   end subroutine
   !
end subroutine
