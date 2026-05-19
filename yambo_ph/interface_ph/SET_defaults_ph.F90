!
! License-Identifier: GPL
!
! Copyright (C) 2006 The Yambo Team
!
! Authors (see AUTHORS file for details): AM
!
subroutine SET_defaults_ph(INSTR,IND,OD,COM_DIR)
 !
 use pars,       ONLY:SP,rZERO
 use electrons,  ONLY:nel_cond
 use C_driver,   ONLY:code_branch
 use units,      ONLY:HA2EV
 use ELPH,       ONLY:ph_modes,elph_nb,gsqF_energy_steps,eval_G_using_KK,use_PH_DbGd,EkplusQ_mode,gkkp_db,&
&                     elph_Ham_bands,elph_Ham_ik,elph_branches,RES_tresh,FAN_deltaE_treshold,DW_deltaE_treshold,&
&                     elph_bands
 use EXCPH,      ONLY:Lin_path,Lout_path,EXCPH_states,EXCPH_sum,L_damping,EXC_q0, &
&                     EXCPH_deltaE_treshold,EXCPH_kthresh,DmType

 !
 implicit none
 !
 character(*) :: INSTR,IND,OD,COM_DIR
 !
 include 'branch.inc'
 !
 call SET_defaults(INSTR,IND,OD,COM_DIR)
 !
 nel_cond=rZERO
 !
 ! ELPH
 !
 ph_modes=0
 elph_nb=0
 elph_branches=0
 gsqF_energy_steps=2
 eval_G_using_KK=.FALSE.
 elph_Ham_bands=0
 elph_Ham_ik=1
 RES_tresh=0.01_SP
 DW_deltaE_treshold=1.E-6_SP/HA2EV   ! This is a cutoff on electronic energy differences
 FAN_deltaE_treshold=1.E-6_SP/HA2EV  ! This is a cutoff on phonon energies
 use_PH_DbGd=.FALSE.
 EkplusQ_mode='interp' ! E(k+q) energies (interp | dftp )
 gkkp_db='gkkp'        ! gkkp_db ( gkkp | gkkp_expanded | genFroh )
 !
 ! EXC-PH
 !
 Lin_path ='none'
 Lout_path='none'
 EXCPH_states=(/1,1/)
 EXCPH_sum=(/1,1/)
 L_damping=0.005/HA2EV ! set to 5 meV
 EXCPH_deltaE_treshold=0.001/HA2EV ! This is a cutoff for denominator in the exc-ph spectra
 EXC_q0=(/0.0,0.0,0.0/)
 EXCPH_kthresh=-1. ! If negative, use all kpoints (turn positive only for debug)
 DmType="Lorentzian" 
 !
end subroutine
