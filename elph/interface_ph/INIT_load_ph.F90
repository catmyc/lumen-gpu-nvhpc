!
! License-Identifier: GPL
!
! Copyright (C) 2006 The Yambo Team
!
! Authors (see AUTHORS file for details): AM
!
subroutine INIT_load_ph(defs,en,q,k,X,Xw,Dip)
 !
 use pars,          ONLY:schlen,SP
 use electrons,     ONLY:levels,nel_cond
 use frequency,     ONLY:w_samp
 use it_tools,      ONLY:it
 use it_m,          ONLY:initdefs,T_unit,E_unit,V_kpt,V_ph,V_qp,V_parallel,V_resp,V_general
 use X_m,           ONLY:X_t
 use DIPOLES,       ONLY:DIPOLE_t
 use QP_m,          ONLY:QP_G_damp
 use R_lattice,     ONLY:bz_samp
 use ELPH,          ONLY:QP_PH_n_G_bands,elph_nQ_used,elph_Ham_ik,elph_Ham_bands,elph_branches,&
&                               RES_tresh,FAN_deltaE_treshold,DW_deltaE_treshold,E_kpq_sh_fact,gkkp_db
 use EXCPH,         ONLY:EXCPH_states,EXCPH_sum,Lout_path,L_damping,EXC_q0,DmType, &
&                        EXCPH_deltaE_treshold,EXCPH_kthresh
 use RAMAN,         ONLY:RAMAN_omega_range,RAMAN_broadening,RAMAN_ph_freq_threshold,RAMAN_npol,RAMAN_bands,&
&                        RAMAN_spect_range,RAMAN_spect_broad,RAMAN_spect_shape,RAMAN_dr,RAMAN_der
 !
 use levels_mirror_m, ONLY:num_user_fields
 implicit none
 !
 type(initdefs)::defs
 type(levels)  ::en          
 type(bz_samp) ::q,k
 type(X_t)     ::X(5)
 type(DIPOLE_t)::Dip
 type(w_samp)  ::Xw(5)
 !
 ! Work Space
 !
 real(SP) :: IO_times(3)
 logical  :: l_USER_fields(num_user_fields)
 !
 ! RunLevels...
 !==============
 !
 call INIT_load(defs,en,q,k,X,Xw,Dip)
 !
 call it('r',defs,'el_ph_corr',    '[R] Electron-Phonon Correlation')   
 call it('r',defs,'ExcGkkp',       '[R][EXCPH] Exciton-Phonon Matrix Elements')
 call it('r',defs,'ExcPhOptics',   '[R][EXCPH] Exciton-Phonon Optics')
 call it('r',defs,'ExcPhLifeT',    '[R][EXCPH] Exciton-Phonon Life-Times')
 !
 call it(defs,'NelCond' ,'Number of electrons in conduction (Quasi-Fermi distribution)',nel_cond,verb_level=V_general)
 !
 !=======
 ! CPU's
 !=======
 !
#if defined _MPI 
 call CPU_structure_load( )
#endif
 !
 call it(defs,'GDamping', '[GW] G[W] damping',QP_G_damp,E_unit)
 !
 ! El-Ph
 !
 call it(defs,'GphBRnge',  '[ELPH] G[W] bands range',QP_PH_n_G_bands)
 call it(defs,'ElPhModes', '[ELPH] Phonon modes included',elph_branches)
 call it(defs,'FANdEtresh','[ELPH] Energy threshold for Fan denominator',FAN_deltaE_treshold,unit=E_unit)
 call it(defs,'DWdEtresh', '[ELPH] Energy threshold for DW denominator',DW_deltaE_treshold,verb_level=V_ph,unit=E_unit)
 call it(defs,'GkkpDB',    '[ELPH] GKKP database (gkkp | gkkp_expanded | genFroh )',gkkp_db)
 !
 call it(defs,'ELPhExcStates', '[EXCPH] Incoming (external) exciton states',EXCPH_states)
 call it(defs,'ELPhExcSum',    '[EXCPH] Outgoing (virtual) exciton states',EXCPH_sum)
 call it(defs,'LoutPath',      '[EXCPH] Path of the outgoing L',Lout_path)
 call it(defs,'EXCLongDr'     ,'[EXCPH] Electric field versor for the excitons',EXC_q0)
 !
 call it('f',defs,'DbGdOnlyPh'   , '[EXCPH] Use Double-Grid only for phonon & 
 & energies (do not interpolate excitons)',verb_level=V_resp)
 call it('f',defs,'ExtendOutput', '[EXCPH] Print additional output with q-resolved lifetimes and resonances')
 call it('f',defs,'DbGdWEIGHTs', '[EXCPH] Use Double-grid also for satellite &
 &  weights and renormalization',verb_level=V_resp)
 call it(defs,'DmType',     '[EXCPH] Smearing type(Lorentzian | Gaussian | FermiDer)',DmType)
 call it('f',defs,'PLqres', '[EXCPH] Write contribution from each q-point')
 call it('f',defs,'BSEscatt', '[KPT] Compute extended k/q scattering',verb_level=V_kpt)
 !
 call it(defs,'ElPhRndNq',  '[ELPH] Read random Q-points',elph_nQ_used,verb_level=V_ph) 
 call it(defs,'EkpqShFact', '[ELPH] E(k+q) Interpolation shell factor (used only with double-grid)',E_kpq_sh_fact,verb_level=V_ph)
 !
 ! Testing only zone <
 call it('f',defs,'ConstElph' , '[EXCPH] Set all electron-phonon matrix elements to one (for testing purpose)')
 call it('f',defs,'NoMatrxEl' , '[EXCPH] Set all  exciton-phonon matrix elements to one (for testing purpose)')
 call it('f',defs,'KeepDeg'   , '[EXCPH] Keep degenerate states (for testing purpose)')
 !
 call it('f',defs,'AbsElph', '[EXCPH] Module of elph matrix elements (for testing purpose)')
 call it('f',defs,'AbsExc',  '[EXCPH] Module of excitonic WFs (for testing purpose)')
 call it('f',defs,'HoleContributionOnly', '[EXCPH] Hole channel only (for testing purpose)')
 call it('f',defs,'ElectronContributionOnly',  '[EXCPH] Elec channel only (for testing purpose)')
 call it(defs,'MaxKShells', '[EXCPH] K-sum up to a max shell within k-radius in IKU (for testing purpose)',EXCPH_kthresh)
 ! Testing only zone >
 !
 call it(defs,'LDamping', '[EXCPH] Damping of exc-ph self-energy',L_damping,E_unit)
 call it(defs,'EXCPHdEtresh','[ELPH] Energy threshold for exc-ph denominator',EXCPH_deltaE_treshold,unit=E_unit)
 call it('f',defs,'ExcPhOffDiago', '[EXCPH] Exciton-Phonon off-diagonal self-energy')
 !
 ! Raman
 !
 call it(defs,'RamanOmRange', '[RAMAN] Incident photon energy range (min max npts) [eV]',RAMAN_omega_range)
 call it(defs,'RamanBroad',   '[RAMAN] Lorentzian broadening [eV]',RAMAN_broadening,E_unit)
 call it(defs,'RamanDmRange', '[RAMAN] Damping FWHM at E1 and at E2 [eV] (0 0 = flat RamanBroad)',RAMAN_dr,E_unit)
 call it(defs,'RamanDmERange','[RAMAN] Damping ramp: E1 start, E2 plateau knee [eV]',RAMAN_der,E_unit)
 call it(defs,'RamanPhTresh', '[RAMAN] Phonon frequency threshold [eV]',RAMAN_ph_freq_threshold,E_unit)
 call it(defs,'RamanNpol',    '[RAMAN] Number of polarization directions',RAMAN_npol)
 call it(defs,'RamanBands',  '[RAMAN] Bands range for Raman',RAMAN_bands)
 call it('f',defs,'Raman1Ph',    '[RAMAN] Compute 1-phonon Raman tensor')
 call it('f',defs,'Raman2Ph',    '[RAMAN] Compute 2-phonon Raman tensor')
 call it('f',defs,'RamanExc',    '[RAMAN] Use excitonic (BSE) intermediate states')
 call it('f',defs,'RamanIPExc',  '[RAMAN] Combine IP (full band range) with excitonic (BSE) correction')
 call it('f',defs,'RamanSpect',  '[RAMAN] Compute broadened 1-phonon Raman spectrum (one file per omega_L)')
 call it(defs,'RamanSpectRange', '[RAMAN] Stokes axis (min max npts) [cm-1] (all 0 = auto)',RAMAN_spect_range)
 call it(defs,'RamanSpectBroad', '[RAMAN] Spectrum peak FWHM [cm-1]',RAMAN_spect_broad)
 call it(defs,'RamanSpectShape', '[RAMAN] Peak shape: lorentzian | gaussian',RAMAN_spect_shape)
 !
 call it(defs,'ElPhHBRnge','[ELPH] Hamiltonian bands range',elph_Ham_bands)
 call it(defs,'ElPhHKpt',  '[ELPH] Hamiltonian k-point',elph_Ham_ik)
 call it(defs,'REStresh',  '[ELPH] Residual threshold to report in output files',RES_tresh)
 call it('f',defs,'WRgFsq','[ELPH] Dump on file gFsq coefficients')
 ! 
 contains 
   !
#if defined _MPI 
   !
   subroutine CPU_structure_load()
     use parallel_m, ONLY:n_CPU_str_max,CPU_structure,PARALLEL_default_mode
     integer           :: i1,i_s,indexes(2)
     character(schlen) :: name,possible_fields
     !
     indexes=(/5,10/)
     !
     do i1=1,2
       i_s=indexes(i1)
       if (i_s==5)  possible_fields='(q,g,qp,b)'  ! SE
       if (i_s==10) possible_fields='(q,k,b) '    ! PH_SE
       !
       if (len_trim(CPU_structure(i_s)%Short_Description)==0) return
       name=trim(CPU_structure(i_s)%Short_Description)//"_CPU"
       call it(defs,trim(name),'[PARALLEL] CPUs for each role',&
       &       CPU_structure(i_s)%CPU_string,verb_level=V_parallel)
       name=trim(CPU_structure(i_s)%Short_Description)//"_ROLEs"
       call it(defs,trim(name),'[PARALLEL] CPUs roles '//trim(possible_fields),&
       &       CPU_structure(i_s)%ROLE_string,verb_level=V_parallel)
       !
     enddo
     !
   end subroutine
   !
#endif
   !
end subroutine
