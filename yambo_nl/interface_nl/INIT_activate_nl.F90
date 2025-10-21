!
! License-Identifier: GPL
!
! Copyright (C) 2006 The Yambo Team
!
! Authors (see AUTHORS file for details): AM DS
!
subroutine INIT_activate_nl()
 !
 use BS_solvers,     ONLY:BSS_mode
 use QP_m,           ONLY:QP_solver,COHSEX_use_empties
 use stderr,         ONLY:intc,STRING_match
 use global_XC,      ONLY:WF_exx_fraction,WF_exx_screening
 use fields,         ONLY:n_ext_fields
 use hamiltonian,    ONLY:H_potential
 use drivers,        ONLY:l_dipoles,l_optics,l_bse,l_eval_collisions, &
 &                        l_nl_optics,l_nl_p_and_p
 !
 implicit none
 !
 integer          :: i1
 character(2)     :: X_kind
 !
 call INIT_activate()
 !
 if (l_eval_collisions .or.l_nl_optics) then
   call CPU_activate("NL")
   call CPU_activate("DIP")
   call CPU_activate("OSCLL")
   call initactivate(1,'DIP_Threads NL_Threads OSCLL_Threads')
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
 if (l_nl_optics) then
   call initactivate(1,'FFTGvecs NLBands NLHoleBands NLElecBands NLverbosity NLstep NLtime NLintegrator NLCorrelation NLLrcAlpha')
   call initactivate(1,'TestOSCLL NoUseSymm VelGaugeNoDiam')
   if(.not.l_nl_p_and_p) call initactivate(1,'NLEnRange NLEnSteps NLrotaxis NLAngSteps NLMaxAng')
   if(     l_nl_p_and_p) call initactivate(1,'IOtime IOCachetime SaveVbhistory FLOrder')
   call initactivate(1,'NLDamping RADLifeTime UseDipoles FrSndOrd NoComprCOLL COLLCut EvalCurrent InducedField') 
   call initactivate(1,'TestOSCLL Gauge RADLifeTime HARRLvcs EXXRLvcs CORRLvcs') 
   call init_QP_ctl_switch('G')
   !
   do i1=1,n_ext_fields
     call Afield_activate(i1)
   enddo
   !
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
