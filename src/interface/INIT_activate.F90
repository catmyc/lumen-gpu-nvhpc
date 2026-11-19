!
! License-Identifier: GPL
!
! Copyright (C) 2006 The Yambo Team
!
! Authors (see AUTHORS file for details): AM DS
!
subroutine INIT_activate()
 !
 use BS_solvers,     ONLY:BSS_mode
 use QP_m,           ONLY:QP_solver,COHSEX_use_empties
 use stderr,         ONLY:STRING_match
 use global_XC,      ONLY:WF_exx_fraction,WF_exx_screening
 use drivers,        ONLY:l_em1s,l_acfdt,l_HF_and_locXC,l_col_cut,l_alda_fxc,l_bs_fxc,l_optics,l_bse,l_bss,&
&                         l_chi,l_cohsex,l_life,l_rpa_IP,l_td_hf,l_setup,l_sc_run,l_rim,l_rim_w, &
&                         l_real_time,l_ppa,l_mpa,l_lrc_fxc,l_gw0,l_elel_corr,l_elel_scatt,l_elph_corr,l_td_sex,&
&                         l_elph_Hamiltonian,l_elph_scatt,l_elphoton_corr,l_elphoton_scatt,l_em1d,l_eval_collisions,&
&                         l_sc_magnetic,l_sc_electric,l_dipoles,l_pf_fxc,l_nl_optics,l_nl_p_and_p,l_X,l_nl_resp
 use drivers,        ONLY:l_gpu_test
 !
 implicit none
 !
 character(2)     :: X_kind
 logical          :: use_x_cpu
 logical          :: use_x_and_io_cpu
 logical          :: use_bse_optics
 logical          :: use_bse_solver
 logical          :: use_gw_or_life
 !
 use_x_cpu = (l_optics.and..not.l_bse) .or. l_em1s .or. l_em1d .or. l_ppa .or. l_mpa .or. l_life .or. l_X
 use_x_and_io_cpu = l_em1s .or. l_em1d .or. l_ppa .or. l_mpa .or. l_life .or. l_X
 use_bse_optics = l_optics .and. l_bse
 use_bse_solver = (l_optics .and. l_bse .and. l_bss) .or. (l_bse .and. l_rpa_IP)
 use_gw_or_life = l_gw0 .or. l_life
 !
 ! Common controls
 !
 call initactivate(1,'StdoHash Nelectro NelCond ElecTemp BoseTemp OccTresh NLogCPUs DBsIOoff DBsFRAGpm EvalMagn MEM_tresh DegFix')
 !
 !FFT
 !
 if (any((/l_optics.and.l_chi,l_optics.and.l_bse,l_em1d,l_X,&
&          l_em1s,l_acfdt,l_HF_and_locXC,l_col_cut/))) call initactivate(1,'FFTGvecs WFbuffIO')
 !
 ! CPU structure
 !
 if (l_dipoles.or.l_elphoton_corr) then
   call CPU_activate("DIP")
   call initactivate(1,'DIP_Threads')
 endif
 !
 ! CPU structure
 !
 if (use_x_cpu) then
   if (use_x_and_io_cpu) then
     call CPU_activate("X_and_IO")
   else
     call CPU_activate("X")
   endif
   call initactivate(1,'X_Threads')
   if (l_elel_corr.or.l_elphoton_corr) then
     call CPU_activate("DIP")
     call initactivate(1,'X_Threads DIP_Threads')
   endif
 endif
 !
 if(l_sc_run) then
   call CPU_activate("X_and_IO")  ! Required for finite E-field, l_sc_exx, SC_up_W_iter
 endif
 !
 if ( l_HF_and_locXC .and. .not.(l_sc_run.or.l_eval_collisions) ) then
   call CPU_activate("SX")
   call initactivate(1,'SX_Threads')
 endif
 if ( (l_gw0.or.l_cohsex.or.l_life) .and. .not.(l_sc_run.or.l_eval_collisions) ) then
   call CPU_activate("SE")
   call initactivate(1,'SE_Threads')
 endif
 !
 if (l_gpu_test) then
   call initactivate(1,"GPUdim")
   !call CPU_activate("SLK")
 endif
 !
#if defined _PAR_IO
 call CPU_activate("BZINDX")
#endif
 !
 if (use_bse_optics) then
   call CPU_activate("BS")
   call CPU_activate("DIP")
   call initactivate(1,'X_Threads DIP_Threads K_Threads')
 endif
 !
 if (l_nl_resp) then
   call CPU_activate("DIP")
   call CPU_activate("OSCLL")
   call initactivate(1,'DIP_Threads FFTGvecs')
 endif
 !
 !Setup
 !
 if (l_setup) call initactivate(1,'MaxGvecs Gthresh K_grids IkSigLim IkXLim NoDiagSC EvalMagn')
 !
 !
 if (any((/(l_optics.and.l_chi),(l_optics.and.l_bse)/)))  call initactivate(1,'NonPDirs MolPos')
 !
 !RIM
 !
 if (l_rim) call initactivate(1,'RandQpts RandGvec QpgFull Em1Anys IDEm1Ref')
 !
 if (l_rim_w) call initactivate(1,'RandQpts RandGvecW rimw_type Dirac_v_f rimw_check')
 !
 !Col CUTOFF 
 !
 if (l_col_cut) call initactivate(1,'CUTGeo CUTBox CUTRadius CUTwsGvec CUTCol_test EpsEnv')
 !
 !XX
 !
 if (l_HF_and_locXC) call initactivate(1,'EXXRLvcs VXCRLvcs UseNLCC')  
 !
 ! Kernels
 !
 if (l_em1s.or.l_em1d.or.l_X.or.l_mpa)      call initactivate(1,'Chimod ChiLinAlgMod')
 if (l_optics.and.l_chi)           call initactivate(1,'Chimod ChiLinAlgMod')
 if (l_optics.and.l_bse)           call initactivate(1,'BSKmod BSEmod Lkind BSKIOshape BSEdiskIO')
 if (l_optics.and.l_bse.and.l_bss) call initactivate(1,'BSSmod')
 !
 if (l_dipoles) then
   call initactivate(1,'DipQpt DipBands DipBandsALL')
   call initactivate(1,'DipBandsALL DipApproach DipComputed DipPDirect ShiftedPaths DipoleEtresh')
 endif
 !
 if (l_optics.and.l_chi) then
   !
   ! BS based TDDFT (BS fxc is only of q=0 0 0). BS_fxc db exist
   if(l_bs_fxc) call initactivate(1,'FxcGRLc FxcSVdig FxcRetarded')
   !
   ! ALDA/LRC Tddft
   if (l_alda_fxc) call initactivate(1,'FxcGRLc FxcLibxc FxcMode UseNLCC')
   if (l_lrc_fxc)  call initactivate(1,'LRC_alpha LRC_beta')
   if (l_pf_fxc)   call initactivate(1,'PF_alpha')
   !
 endif
 !
 ! Optics(not bse) or GW (no PP)
 !
 if ((l_optics.and.l_chi).or.(l_em1d.and..not.(l_life.or.l_ppa.or.l_mpa.or.l_gw0)).or.l_X) then
   !
   X_kind         ="Xd"
   if (l_X) X_kind="Xx"
   !
   if (.not.l_rpa_IP) call X_activate(X_kind,(/'NGsBlk'/),1)
   !
   call X_activate(X_kind,(/'QpntsR','BndsRn',&
&                  'GrFnTp','EnRnge','DmRnge','DmType','DmERef','DmType','CGrdSp','ETStps', &
&                  'EMStps','DrudeW','EhEngy','LongDr'/),14)
   call initactivate(1,'DrClassic')
   if (.not.l_rpa_IP) call initactivate(1,'WriteXo')
   !
   call INIT_QP_ctl_switch('X')
   !
   call initactivate(1,'Qdirection QShiftOrder')
   !
 endif
 !
 if (l_optics.or.(l_life.and.l_elel_corr)) then
   !
   ! Double Grid
   !
   call initactivate(1,'DbGdQsize')
   !
   ! Dipoles & Gauges
   !
   call initactivate(1,'DipApproach DipComputed DipPDirect ShiftedPaths Gauge')
   !
 endif
 !
 ! Non-linear response functions
 !
 if (l_nl_resp) then
   call initactivate(1,'NRfunc NRUnits NRDegThr NRBands NREnRange NRDmType NRDmRange NREnSteps')
   call INIT_QP_ctl_switch('X')
 endif
 !
 ! BSK
 !
 if (l_optics.and.l_bse) then
   !                     
   call initactivate(1,'BSENGexx ALLGexx')
   call initactivate(1,'Qdirection QShiftOrder')
   !
   if(l_td_hf.or.l_td_sex) call initactivate(1,'BSENGBlk WehCpl')
   if(l_td_sex)            call initactivate(1,'WehDiag')
   if(l_alda_fxc) then
     call initactivate(1,'BSENGfxc FxcLibxc FxcMode UseNLCC')
     if( (WF_exx_fraction>0.) .or. (WF_exx_screening>0.) ) call initactivate(1,'BSENGBlk WehDiag WehCpl')
   endif
   !
   ! BSE + TDDFT = no BS db, Fxc + LF on-fly
   ! Special case: The BSE equation is used to build up the BSE_Fxc kernel.
   if (l_bs_fxc) then
     call initactivate(1,'FxcGRLc FxcSVdig FxcRetarded FxcMEStps')
     call initactivate(1,'BLongDir QPropDir BEnRange BDmType BDmRange BEnSteps')
     !call initactivate(1,'EFieldDir QPropDir BEnRange BDmRange BEnSteps')
   endif
   !
 endif
 !
 ! BSE
 !
 if (l_optics.and.l_bse) then
   !
   call INIT_QP_ctl_switch('K')
   !
   call initactivate(1,'NoCondSumRule MetDamp')
   call initactivate(1,'PL_weights EXCTemp')
   !
   call initactivate(1,'DrudeWBS Reflectivity')
   call initactivate(1,'BoseCut ShiftedPaths')
   call initactivate(1,'BSEQptR BSEBands BSEFrozenBands BSKCut BSEEhEny BSehWind NoDiagSC')
   !
 endif                    
 !
 ! BSE solver
 !
 if (use_bse_solver) then
   !
   call initactivate(1,'BEnRange BDmType BDmRange BDmERef BEnSteps BLongDir QPropDir')
   !call initactivate(1,'BEnRange BDmRange BDmERef BEnSteps EFieldDir QPropDir')
   call initactivate(1,'BSEprop BSEdips')
   !
   ! Special case: the BSE_Fxc kernel has been constructed
   !               Thus I move to g-space to solve the Dyson equation
   !
   if (index(BSS_mode,'t')/=0 .and. l_bs_fxc) call initactivate(-1,'BSENGexx ALLGexx')
   if (index(BSS_mode,'t')/=0 .and. l_bs_fxc) call initactivate(-1,'BSENGBlk BSENGfxc')
   !
   if (index(BSS_mode,'i')/=0)  call initactivate(1,'BSSInvMode BSEPSInvTrs BSSInvPFratio BSSInvKdiag')
   if (index(BSS_mode,'d')/=0.or.index(BSS_mode,'s')/=0.or.index(BSS_mode,'o')/=0)  call initactivate(1,'WRbsWF BSSPertWidth')
   if (index(BSS_mode,'d')/=0)  call initactivate(1,'BSSldiaLib BSSNEig BSSEnRange BSSFirstEig')
   if (index(BSS_mode,'h')/=0)  call initactivate(1,'BSHayTrs BSHayTer BSHayItrIO BSHayItrMAX')
   if (index(BSS_mode,'s')/=0)  then
     call initactivate(1,'BSSNEig BSSEnTarget BSSSlepcApproach BSSSlepcPrecondition BSSSlepcExtraction')
     call initactivate(1,'BSSSlepcMaxIt BSSSlepcNCV BSSSlepcMPD BSSSlepcTol BSSSlepcMatrixFormat')
   endif
   !
   if (index(BSS_mode,'x')/=0) then
        call initactivate(1,'WRbsWF BSSPertWidth BSSNEig')
   endif
   if (index(BSS_mode,'c')/=0) then
        call initactivate(1,'WRbsWF BSSPertWidth BSSNEig')
   endif
   !
   ! Special project dependent variables
   !
   if (index(BSS_mode,'i')/=0)  call initactivate(1,'BSPLInvTrs')
 endif
 !
 ! Static screen 
 !
 if (l_em1s) then
   call INIT_QP_ctl_switch('X')
   !
   call initactivate(1,'ShiftedPaths')
   call X_activate('Xs',(/'QpntsR','BndsRn','NGsBlk','GrFnTp','DmRnge','DmType','CGrdSp', &
&                         'EhEngy','LongDr','DrudeW'/),10)
   call initactivate(1,'XTermKind')
   call initactivate(1,'XTermEn')
   call initactivate(1,'OptDipAverage')
 endif
 !
 ! GW (PPA, MPA, & COHSEX) 
 !
 if ( (l_em1d.and.l_ppa) .or. (l_em1d.and.l_mpa) .or. (l_em1s.and.l_cohsex)) then
   call INIT_QP_ctl_switch('X')
   call initactivate(1,'RIM_W RIM_W_diag')
   !
   call initactivate(1,'ShiftedPaths')
   if (l_ppa) then
     call X_activate('Xp',(/'QpntsR','BndsRn','NGsBlk','CGrdSp',&
&                           'EhEngy','LongDr','PPAPnt'/),7)
   endif
   if (l_mpa) then
     call X_activate('Xm',(/'QpntsR','BndsRn','NGsBlk','CGrdSp',&
&                           'EhEngy','LongDr','EnSamp','EnGrid','EnRnge',&
     &                      'ImRnge','DmRnge','DmType','ETStps','IntSol'/),14)
     call initactivate(1,'mpERdb')
   endif
   if (l_cohsex) then
     call X_activate('Xs',(/'QpntsR','BndsRn','NGsBlk','EhEngy','LongDr'/),5)
   endif
   call initactivate(1,'XTermKind')
   call initactivate(1,'XTermEn')
   call initactivate(1,'OptDipAverage')
 endif
 !
 ! ACFDT
 !
 if (l_acfdt) then
   call INIT_QP_ctl_switch('X')
   !
   call initactivate(1,'ShiftedPaths')
   call initactivate(1,'EXXRLvcs VXCRKvcs AC_n_LAM AC_n_FR AC_E_Rng')
   call X_activate('Xx',(/'QpntsR','BndsRn','NGsBlk','CGrdSp','EhEngy','LongDr'/),6)
 endif
 !
 ! GW/Life
 !
 if (use_gw_or_life) then
   !
   if (l_gw0.and..not.trim(QP_solver)=="g".and.(l_elel_corr.or.l_elph_corr)) call initactivate(1,'QPsymmtrz')
   !
#if defined _QED
   if (l_elphoton_corr) then
     if (l_gw0) then
       call initactivate(1,'FFTGvecs RandQptsSphe QEDRLvcs GbndRnge GDamping G_mprop dScStep DysSolver') 
       if (trim(QP_solver)=="g") then
         call initactivate(1,'GEnSteps GEnRnge GEnMode GDmRnge GreenFTresh GreenF2QP G_mprop GDamping')
       else
         call initactivate(1,'SCEtresh')
         if (.not.l_cohsex) call initactivate(1,'NewtDchk ExtendOut OnMassShell QPExpand')
       endif
     else if (l_life) then
       call initactivate(1,'GbndRnge') 
     endif
   endif
#endif
   !
   if (l_HF_and_locXC.or.l_elel_corr) then
     call INIT_QP_ctl_switch('G')
   endif
   !
   if (l_elel_corr) then
     !
     call INIT_QP_ctl_switch('X')
     call INIT_QP_ctl_switch('G')
     !
     call initactivate(1,'BoseCut ShiftedPaths')
     !
     if (l_gw0) then
       if ((.not.l_cohsex).or.COHSEX_use_empties) call initactivate(1,'GbndRnge') 
       if (.not.l_cohsex) call initactivate(1,'GDamping G_mprop') 
       if (.not.l_cohsex) call initactivate(1,'dScStep') 
       if (.not.l_elphoton_corr) then
         if (.not.l_ppa.and..not.l_mpa.and..not.l_cohsex) &
&          call X_activate('Xd',(/'BndsRn','NGsBlk',&
&                          'DmRnge','DmERef','DmType','CGrdSp','ETStps','EMStps',&
&                          'DrudeW','EhEngy','LongDr'/),11) 
         if (.not.l_cohsex) call initactivate(1,'GTermKind GTermEn DysSolver')
         if (     l_cohsex) call initactivate(1,'UseEbands')
         if (trim(QP_solver)=="g") then
           !DALV: switching off GsampType and GImRnge for now
           !call initactivate(1,'GsampType GEnSteps GEnRnge GImRnge GEnMode GDmRnge GreenFTresh GreenF2QP') 
           call initactivate(1,'GEnSteps GEnRnge GEnMode GDmRnge GreenFTresh GreenF2QP')
         else
           call initactivate(1,'SCEtresh')
           if (.not.l_cohsex) call initactivate(1,'NewtDchk ExtendOut OnMassShell QPExpand')
         endif
       endif
       !
     endif
     !
     if (l_life) then
       call initactivate(1,'LifeTrCG')
       if (l_elel_corr) call X_activate('Xd',(/'BndsRn','NGsBlk','DmRnge','DmType',&
       &                                    'CGrdSp','DrudeW','EhEngy','LongDr'/),8) 
     endif
   endif
   !
 endif
 !
 if(l_alda_fxc.and.any((/l_em1s,l_em1d,l_acfdt,l_ppa,l_mpa,l_cohsex,l_gw0/)) ) call initactivate(1,'FxcGRLc RhoMapThresh')
 if( l_lrc_fxc.and.any((/l_em1s,l_em1d,l_acfdt,l_ppa,l_mpa,l_cohsex,l_gw0/)) ) call initactivate(1,'LRC_alpha LRC_beta')
 !
end subroutine
!
!
subroutine X_activate(mode,what,n)
  implicit none
  character(2), intent(in) :: mode
  integer,      intent(in) :: n
  character(6), intent(in) :: what(n)
  ! Work Space
  integer     ::i1
  do i1=1,n
    call initactivate(1,what(i1)//mode)
  enddo
end subroutine
!
!
subroutine CPU_activate(what)
 use drivers,     ONLY:l_sc_run 
 implicit none
 character(*) :: what 
#if defined _MPI
 call initactivate(1,"PAR_def_mode")
 call initactivate(1,what//"_CPU")
 call initactivate(1,what//"_ROLEs")
 if (what=="X_and_IO".or.what=="X".or.what=="BS") call initactivate(1,what//"_nCPU_LinAlg_INV")
 if (what=="BS")                                  call initactivate(1,what//"_nCPU_LinAlg_DIAGO")
 if (what=="SE".and.l_sc_run)                     call initactivate(1,what//"_nCPU_LinAlg_DIAGO")
#endif
#if defined _SCALAPACK &&  defined _MPI
 if (what=="SLK")             call initactivate(1,what//"_nCPU_LinAlg_INV")
#endif
 !
end subroutine
