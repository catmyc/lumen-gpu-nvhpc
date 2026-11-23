!
! License-Identifier: GPL
!
! Copyright (C) 2016 The Yambo Team
!
! Authors (see AUTHORS file for details): MG CA
!
subroutine NL_Hamiltonian(E,k,q,X,Time,V_bands)
 !
 ! The subroutine calculate Ho + V + Sigma and the fields E_tot, E_ext, E_ks
 !
 !   H_k=Ho_k+U_k+ V_k^H[rho]-V_k^H[rho_ref]+V_xc[rho]
 !
 ! MIXED PRECISION:
 !  - V_bands, the polarization, the W operator (length gauge), the external field
 !    and the final Hamiltonian NL_Ho_plus_Sigma are in double precision (DP)
 !  - the correlation part (Hartree, TDDFT, collisions, oscillators) is computed
 !    in single precision (SP) in H_nl_sc, starting from the variation of the
 !    density (delta_rho) or of the density matrix (dG_lesser, delta V_bands)
 !                                        
 use pars,           ONLY:SP,DP,cZERO,cONE,cZERO_DP,pi_DP
 use units,          ONLY:SPEED_OF_LIGHT
 use FFT_m,          ONLY:fft_size
 use electrons,      ONLY:levels,n_sp_pol,n_spin
 use R_lattice,      ONLY:bz_samp
 use drivers,        ONLY:l_use_Hxc_collisions
 use hamiltonian,    ONLY:rho_n,H_nl_sc,V_xc_sc,H_ref_bands
 use QP_m,           ONLY:QP_nk
 use X_m,            ONLY:global_gauge,X_t
 use fields,         ONLY:A_ext,A_tot,A_ind,Efield
 use real_time,      ONLY:eval_DFT,eval_HARTREE,l_RT_induced_Field,&
&                         dG_lesser
 use wave_func,      ONLY:WF
 use xc_functionals, ONLY:V_xc,XC_potential_driver
 use nl_optics,      ONLY:Correlation,V_xc_0,full_rho,IPA,E_full,LRC,JGM,LRCW,l_use_DIPOLES,NL_LRC_alpha,   &
&                         NL_initial_P,E_tot,E_ext,E_ks,E_xc_0,I_relax,Alpha_ED,eval_dG, & 
&                         NL_bands,NL_P,LSEX,LHF,NL_Sigma_nl,NL_Ho_plus_Sigma,NL_A_ext,NL_A_tot,&
&                         NL_dG,NL_Vnl_xc,NL_V_hartree,NL_V_xc_0,NL_dV_xc,l_NL_xc_DP,NL_E_xc_0
 use global_XC,      ONLY:WF_xc_functional,WF_kind
 use parallel_m,     ONLY:PAR_IND_Xk_ibz,PAR_Xk_ibz_index,PAR_COM_Xk_ibz_INDEX
 use parallel_int,   ONLY:PP_redux_wait
 use collision_ext,  ONLY:COLLISIONS_have_HARTREE
 use H_interfaces,   ONLY:V_real_space_to_H
#if defined _TIMING
 use timing_m,       ONLY:timing
#endif
 !
 implicit none
 !
 type(levels),  intent(in)    :: E
 type(bz_samp), intent(in)    :: k,q
 real(DP),      intent(in)    :: Time
 type(X_t),     intent(in)    :: X
 complex(DP),   intent(in)    :: V_bands(NL_bands(2),maxval(E%nbf),QP_nk,n_sp_pol)
 !
 ! Working Space
 !
 integer     :: ik,i_sp_pol,ir,i1,ik_mem
 complex(DP) :: E_vec_pot(3)
 complex(DP) :: E_xc_pot_DP(3)
 complex(DP) :: Wk(3,H_ref_bands(1):H_ref_bands(2),H_ref_bands(1):H_ref_bands(2))
 complex(DP) :: H_DP(H_ref_bands(1):H_ref_bands(2),H_ref_bands(1):H_ref_bands(2))
 real(DP)    :: alpha_,c_light
 complex(DP), allocatable :: H_local(:,:)
 real(DP),    allocatable :: delta_rho(:),V_DP(:)
 !
#if defined _TIMING
 call timing('NL Hamiltonian',OPR='start')
#endif
 !
 c_light=real(SPEED_OF_LIGHT,DP)
 !
 ! Density variation (DP)
 ! ======================
 ! delta_rho = rho(t)-rho_reference is computed directly from delta V_bands = V_bands - V_bands(t=0),
 ! in double precision (the wave-functions are stored in single precision)
 !
 if(eval_HARTREE .or.  eval_DFT) then
   !
   allocate(delta_rho(fft_size))
   !
   call NL_delta_density_DP(E,k,V_bands,delta_rho,NL_bands(1))
   !
   ! Full density (TDDFT and JGM are not linear in rho_n and require the full density)
   !
!$omp parallel do default(shared), private(ir)
   do ir=1,fft_size
     rho_n(ir)=full_rho(ir)+real(delta_rho(ir),SP)
   enddo
!$omp end parallel do
   !
 endif
 !
 if(eval_HARTREE) call V_Hartree_DP(delta_rho,NL_V_hartree)
 !
 if(eval_DFT.and.l_NL_xc_DP) then
   !
   ! LDA: V_xc[rho_0+delta_rho]-V_xc[rho_0] in double precision
   !
   allocate(V_DP(fft_size))
   call NL_Vxc_LDA_DP(real(full_rho,DP)+delta_rho,V_DP,l_NL_xc_DP)
   NL_dV_xc=V_DP-NL_V_xc_0
   deallocate(V_DP)
   !
 elseif(eval_DFT) then
   !
   call XC_potential_driver(E,k,WF_kind,WF_xc_functional,1)
   if(n_spin==1) call XC_potential_driver(E,k,WF_kind,WF_xc_functional,1,l_msg_off=.true.,rho=rho_n)
   !if(n_spin> 1) call XC_potential_driver(E,k,WF_kind,WF_xc_functional,1,l_msg_off=.true.,rho=rho_n,magn=magn_n)
   if(n_spin> 1) call error("TDDFT not coded in yambo_nl for n_spin>1")
!$omp parallel do default(shared), private(ir,i_sp_pol), collapse(2)
   do ir=1,fft_size
     do i_sp_pol=1,n_sp_pol
       V_xc_sc(ir,i_sp_pol)=V_xc(ir,i_sp_pol)-V_xc_0(ir,i_sp_pol)
     enddo
   enddo
!$omp end parallel do
   !
 endif
 !
 ! Local potential in double precision: Hartree (+ xc if LDA in DP)
 !
 if(eval_HARTREE.and.eval_DFT.and.l_NL_xc_DP) NL_V_hartree=NL_V_hartree+NL_dV_xc
 !
 ! Evaluate the G_lesser for the collisions and the damping (DP)
 ! (dG_lesser is a single precision copy, used for the carriers number)
 ! ======================================================
 if(eval_dG) then
   call NL_build_dG_lesser_DP(E,V_bands,NL_dG)
   dG_lesser(:,:,:,:,1)=cmplx(NL_dG,kind=SP)
 endif
 !
 ! Evaluate the Polarization (DP)
 ! ===================================================================
 !
 call DIP_polarization(E,k,V_bands,NL_P(4:6))
 if(.not.l_use_DIPOLES) then
   ! This subroutine update also the Sm1_plus,Sm1_minus and All_S_det matrices
#if defined _TIMING
   call timing('NL Hamiltonian',OPR='stop')
#endif
   do i_sp_pol=1,n_sp_pol
     call Berry_Polarization_NEQ(E,k,i_sp_pol,V_bands(:,:E%nbf(i_sp_pol),:,i_sp_pol),NL_P(1:3))
   enddo
#if defined _TIMING
   call timing('NL Hamiltonian',OPR='start')
#endif   
 else
   NL_P(1:3)=NL_P(4:6)
 endif
 !
 NL_P=NL_P-NL_initial_P ! Subtract the initial polarization
 !
 ! Evaluate the external/total field (DP)
 !=======================================
 !
 call RT_Ext_fields_sum_DP(NL_A_ext,Time)
 !
 NL_A_tot=NL_A_ext
 !
 E_ext=-NL_A_ext%vecpot_vel/c_light
 !
 E_tot=E_ext
 E_ks =E_ext
 !
 if(( (Correlation==LRC.or.Correlation==JGM.or.Correlation==LRCW) .and.  .not.l_use_Hxc_collisions).or.l_RT_induced_Field) then
    !
    ! Evaluate the induced field and/or the LRC correction
    !
    E_vec_pot=-NL_A_ext%vecpot_vel/c_light
    !
    if(l_RT_induced_Field) then
       E_vec_pot=E_vec_pot - 4._DP*pi_DP*NL_P(1:3)
       A_ind%vecpot_vel = cmplx(4._DP*pi_DP*NL_P(1:3)*c_light,kind=SP)
    endif
    !
    E_tot=E_vec_pot
    !
    if(Correlation==LRCW) then 
      !This can be calculated once for each frequency, but I did not want to mess up NL_driver (MG)
      alpha_ = NL_LRC_alpha 
      if (Efield(1)%ef_name=='SOFTSIN'.or.Efield(1)%ef_name=='SIN') &
      &     alpha_  = Alpha_ED(E,Efield(1)%frequency)
           E_vec_pot=E_vec_pot + alpha_*NL_P(1:3)
      !
    elseif(Correlation==LRC) then
       ! 
       E_vec_pot=E_vec_pot + real(NL_LRC_alpha,DP)*NL_P(1:3)
       !
    elseif(Correlation==JGM) then
      !  
      ! JGM in double precision on the full density rho_0+delta_rho: the variations
      ! Exc-Exc_0 and V_xc-V_xc_0 are evaluated in DP (see EXC_macroscopic_JGM)
      ! and V_xc-V_xc_0 is added to the local (Hartree) potential in DP
      !
      allocate(V_DP(fft_size))
      call EXC_macroscopic_JGM(E,NL_P(1:3),real(full_rho,DP)+delta_rho,E_xc_pot_DP,V_DP)
      NL_dV_xc=V_DP-NL_V_xc_0
      deallocate(V_DP)
      NL_V_hartree=NL_V_hartree+NL_dV_xc
      E_vec_pot=E_vec_pot + E_xc_pot_DP - NL_E_xc_0
      !
    end if
    !
    E_ks=E_vec_pot
    !
    NL_A_tot%vecpot_vel=-E_vec_pot*c_light
    !
 endif
 !
 ! Single precision copies of the fields (velocity gauge/dipoles and real-time output)
 !
 call NL_fields_to_SP(NL_A_ext,A_ext)
 call NL_fields_to_SP(NL_A_tot,A_tot)
 !
 ! Calculate collisions if doing TD-SEX or TD-HF (collisions stored in SP, arithmetic in DP)
 ! =============================================
 if(l_use_Hxc_collisions) call COLLISIONS_compose_nl_DP(NL_dG,NL_Vnl_xc)
 !
 ! Build the Hamiltonian
 ! =====================
 !
!$OMP PARALLEL WORKSHARE  
 NL_Ho_plus_Sigma=cZERO_DP
 I_relax         =cZERO_DP
!$OMP END PARALLEL WORKSHARE 
 !
 ! Non-local Sigma stored for the current (Berry_current_from_H_derivative), only if allocated
 if(allocated(NL_Sigma_nl)) then
   NL_Sigma_nl=cZERO_DP
   allocate(H_local(NL_bands(1):NL_bands(2),NL_bands(1):NL_bands(2)))
 endif
 !
 do i_sp_pol=1,n_sp_pol
  do ik=1,QP_nk
   !
   if (.not.PAR_IND_Xk_ibz%element_1D(ik)) cycle
   !
   ik_mem=PAR_Xk_ibz_index(ik)
   !
   ! Correlation part
   ! ================
   !
   H_DP=cZERO_DP
   !
   ! Hartree (DP) + xc (DP for LDA-TDDFT, otherwise SP: TDDFT-GGA and JGM)
   !
   if(Correlation/=IPA.and.(.not.l_use_Hxc_collisions.or..not.COLLISIONS_have_HARTREE)) then
     !  
     if (eval_Hartree) call NL_V_real_space_to_H_DP(ik,i_sp_pol,H_DP,NL_V_hartree)
     !
     if (eval_Hartree.and.eval_DFT.and..not.l_NL_xc_DP) then
       H_nl_sc=cZERO
       call V_real_space_to_H(ik,i_sp_pol,H_nl_sc,WF,'xc',Vxc=V_xc_sc)
       H_DP=H_DP+H_nl_sc
     endif
     !
   endif
   !
   if(allocated(NL_Sigma_nl)) H_local=H_DP(NL_bands(1):NL_bands(2),NL_bands(1):NL_bands(2))
   !
   ! Non-local part: LSEX/LHF oscillators and TD-SEX/HF collisions (DP arithmetic)
   !
   if(Correlation==LSEX.or.Correlation==LHF) call OSCLL_compose_vbands(V_bands,H_DP,k,q,E,ik,i_sp_pol)
   !
   if(l_use_Hxc_collisions) H_DP(NL_bands(1):NL_bands(2),NL_bands(1):NL_bands(2))= &
&                           H_DP(NL_bands(1):NL_bands(2),NL_bands(1):NL_bands(2))+NL_Vnl_xc(:,:,ik,i_sp_pol)
   !
   ! Non-local part only (the field and the local potentials are not included)
   if(allocated(NL_Sigma_nl)) NL_Sigma_nl(:,:,ik,i_sp_pol)=H_DP(NL_bands(1):NL_bands(2),NL_bands(1):NL_bands(2))-H_local
   !
   ! Field in the velocity gauge or with the dipoles (SP)
   !
   if(l_use_DIPOLES.or.trim(global_gauge)=='velocity') then
     H_nl_sc=cZERO
     call RT_apply_field(ik,i_sp_pol,H_nl_sc,A_tot)
     H_DP=H_DP+H_nl_sc
   endif
   !
   ! Add Ho = T+V_ion+V_h+V_xc
   !==========================
   !
   do i1=NL_bands(1),NL_bands(2) 
      H_DP(i1,i1)=H_DP(i1,i1)+real(E_full(i1,ik,i_sp_pol),DP)
   enddo
   !
   ! Field in the length gauge (DP)
   !
   if(.not.(l_use_DIPOLES.or.trim(global_gauge)=='velocity')) then
     !
     ! Use Sm1_plus, Sm1_minus and V_bands to build the W operator
     ! 
     call Build_W_operator(E,k,ik,i_sp_pol,V_bands(:,:E%nbf(i_sp_pol),:,i_sp_pol),Wk)
     call Apply_W_field(-NL_A_tot%vecpot_vel/c_light,Wk,H_DP)
     !
   endif                                                         
   !
   ! Damping: NL_damping fills the I_relax matrix 
   ! ================================================
   call NL_damping(E,ik,i_sp_pol,NL_dG,I_relax)
   !
   ! Store the Hamiltonian
   ! =====================
!$omp parallel do default(shared), private(i1)
   do i1=NL_bands(1),NL_bands(2)
     NL_Ho_plus_Sigma(NL_bands(1):NL_bands(2),i1,ik_mem,i_sp_pol)=H_DP(NL_bands(1):NL_bands(2),i1)
   enddo
!$omp end parallel do
   !
  enddo  !---- loop on k-point
 enddo  !---- loop in spin polarizations
 !
 ! All the IBZ k-points are needed for the k-derivative in the current
 if(allocated(NL_Sigma_nl)) then
   call PP_redux_wait(NL_Sigma_nl,COMM=PAR_COM_Xk_ibz_INDEX%COMM)
   deallocate(H_local)
 endif
 !
 if(allocated(delta_rho)) deallocate(delta_rho)
 !
#if defined _TIMING
 call timing('NL Hamiltonian',OPR='stop')
#endif
 !
end subroutine NL_Hamiltonian
!
!> Single precision copy of a double precision vector potential
subroutine NL_fields_to_SP(A_DP,A)
 !
 use pars,           ONLY:SP
 use fields,         ONLY:gauge_field,gauge_field_DP
 !
 implicit none
 !
 type(gauge_field_DP), intent(in)    :: A_DP
 type(gauge_field),    intent(inout) :: A
 !
 A%vecpot    =cmplx(A_DP%vecpot,kind=SP)
 A%vecpot_vel=cmplx(A_DP%vecpot_vel,kind=SP)
 A%vecpot_acc=cmplx(A_DP%vecpot_acc,kind=SP)
 A%envelop   =real(A_DP%envelop,SP)
 A%intensity =real(A_DP%intensity,SP)
 !
end subroutine NL_fields_to_SP
!
!> <phi_ib|V|phi_ibp> with V (real, double precision) on the FFT grid, the wave-functions
!> stored in single precision and the accumulation in double precision.
!> As V_real_space_to_H in tdberry (l_real_time=.false.): all the (ib,ibp) pairs of the k-point.
subroutine NL_V_real_space_to_H_DP(ik,i_sp_pol,H,V)
 !
 use pars,           ONLY:DP
 use electrons,      ONLY:n_spinor
 use FFT_m,          ONLY:fft_size
 use wave_func,      ONLY:WF
 use hamiltonian,    ONLY:H_ref_bands
 use timing_m,       ONLY:timing
 !
 implicit none
 !
 integer,      intent(in)    :: ik,i_sp_pol
 complex(DP),  intent(inout) :: H(H_ref_bands(1):H_ref_bands(2),H_ref_bands(1):H_ref_bands(2))
 real(DP),     intent(in)    :: V(fft_size)
 !
 ! Work Space
 !
 integer     :: ib,ibp,i_wf,i_wfp,i_spinor,ir
 complex(DP) :: H_val
 !
 call timing('NL V_real_space_to_H_DP',OPR='start')
 !
 do ib=H_ref_bands(1),H_ref_bands(2)
   do ibp=ib,H_ref_bands(2)
     !
     i_wf  =WF%index(ib ,ik,i_sp_pol)
     i_wfp =WF%index(ibp,ik,i_sp_pol)
     !
     H_val=(0._DP,0._DP)
     do i_spinor=1,n_spinor
!$omp parallel do default(shared), private(ir), reduction(+:H_val)
       do ir=1,fft_size
         H_val=H_val+conjg(cmplx(WF%r(ir,i_spinor,i_wf),kind=DP))*V(ir)*cmplx(WF%r(ir,i_spinor,i_wfp),kind=DP)
       enddo
!$omp end parallel do
     enddo
     !
     H(ib,ibp)=H(ib,ibp)+H_val
     if(ib==ibp) H(ib,ib) =real(H(ib,ib),DP)
     if(ib/=ibp) H(ibp,ib)=conjg(H(ib,ibp))
     !
   enddo
 enddo
 !
 call timing('NL V_real_space_to_H_DP',OPR='stop')
 !
end subroutine NL_V_real_space_to_H_DP
!
!> V_xc[rho] in double precision for LDA functionals (n_spin=1), calling libxc directly.
!> Used for TDDFT in the mixed-precision tdberry: V_xc[rho_0+delta_rho]-V_xc[rho_0] would
!> lose all the significant digits in single precision. is_lda=.false. if the functional
!> is not LDA (or n_spin>1): in that case nothing is computed.
subroutine NL_Vxc_LDA_DP(rho,vxc,is_lda)
 !
 use pars,           ONLY:DP,IPL
 use electrons,      ONLY:n_spin
 use FFT_m,          ONLY:fft_size
 use D_lattice,      ONLY:DL_vol
 use global_XC,      ONLY:WF_xc_functional
 use xc_functionals, ONLY:xc_fnctl_t,xc_setup_fnctl,xc_f03_func_end,xc_f03_lda_vxc,XC_FAMILY_LDA,XC_LDA_C_KP
 use pseudo,         ONLY:pp_rho_nlcc,pp_has_nlcc,PP_nlcc_free
 !
 implicit none
 !
 real(DP), intent(in)  :: rho(fft_size)
 real(DP), intent(out) :: vxc(fft_size)
 logical,  intent(out) :: is_lda
 !
 ! Work Space
 !
 type(xc_fnctl_t)     :: fnctl(2)
 integer              :: ixc,FUNCTIONAL
 integer(IPL)         :: size_IPL
 real(DP),allocatable :: rho_DP(:,:),v1rho(:,:)
 !
 vxc=0._DP
 is_lda=.false.
 if (n_spin/=1) return
 !
 FUNCTIONAL=WF_xc_functional
 if (FUNCTIONAL==XC_LDA_C_KP) return
 call xc_setup_fnctl(fnctl,FUNCTIONAL,n_spin)
 !
 is_lda=.true.
 do ixc=1,2
   if (fnctl(ixc)%id==0) cycle
   if (fnctl(ixc)%family/=XC_FAMILY_LDA) is_lda=.false.
 enddo
 !
 if (is_lda) then
   !
   allocate(rho_DP(1,fft_size),v1rho(1,fft_size))
   !
   ! Same conventions of XC_libxc_driver (non-linear core correction and normalization)
   !
   call XC_nlcc_setup()
   rho_DP(1,:)=rho(:)
   if (pp_has_nlcc) rho_DP(1,:)=rho_DP(1,:)+real(pp_rho_nlcc(:),DP)
   call PP_nlcc_free()
   rho_DP=rho_DP*real(fft_size,DP)/real(DL_vol,DP)
   !
   size_IPL=int(fft_size,kind=IPL)
   do ixc=1,2
     if (fnctl(ixc)%id==0) cycle
     call xc_f03_lda_vxc(fnctl(ixc)%conf, size_IPL, rho_DP(1,1), v1rho(1,1))
     vxc(:)=vxc(:)+v1rho(1,:)
   enddo
   !
   deallocate(rho_DP,v1rho)
   !
 endif
 !
 do ixc=1,2
   if (fnctl(ixc)%id==0) cycle
   call xc_f03_func_end(fnctl(ixc)%conf)
 enddo
 !
end subroutine NL_Vxc_LDA_DP
