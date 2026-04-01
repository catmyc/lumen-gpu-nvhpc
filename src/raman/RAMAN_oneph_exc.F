!
! License-Identifier: GPL
!
! Copyright (C) 2000-2021 the YAMBO team
!              http://www.yambo-code.org
!
! Authors (see AUTHORS file for details): PM
!
! 1-phonon Raman tensor with excitonic (BSE) intermediate states
!
! headers
!
#include<y_memory.h>
!
subroutine RAMAN_oneph_exc(E,k,q,X)
 !! **RAMAN_oneph_exc - 1-Phonon Excitonic Raman Tensor**
 !!
 !! Computes the 1-phonon Stokes Raman tensor using excitonic
 !! intermediate states from the BSE solution.
 !!
 !! R_{ab}(nu) = (1/N_k*sqrt(V)) * sum_{S,S'}
 !!    conj(d_a(S)) * G_nu(S',S) * conj(d_b(S'))
 !!    / [(omega_L - E_S)(omega_L - E_{S'} - omega_nu)]
 !!    + anti-resonant terms
 !!
 !! where d_a(S) = <0|v_a|S> are exciton dipoles,
 !! G_nu(S',S) = <S'|dV_nu|S> are exciton-phonon matrix elements,
 !! and E_S are exciton energies.
 !!
 use pars,           ONLY:SP,cZERO,cONE,rZERO
 use units,          ONLY:HA2EV
 use electrons,      ONLY:levels
 use R_lattice,      ONLY:bz_samp
 use D_lattice,      ONLY:DL_vol
 use X_m,            ONLY:X_t
 use BS_solvers,     ONLY:BSS_n_eig,BSS_alloc,BSS_free,BS_mat
 use ELPH,           ONLY:ph_freqs_sq,elph_branches,ph_modes
 use IO_m,           ONLY:OP_RD_CL,REP,VERIFY,OP_RD,RD_CL_IF_END,DUMP,NONE,deliver_IO_error_message,manage_action
 use IO_int,         ONLY:io_control
 use EXCPH,          ONLY:EXCPH_states,EXCPH_sum,BS_E,BS_mat_in,BS_mat_out, &
&                          BSE_alloc,BSE_free,BSE_in_alloc,BSE_in_free,BSE_out_alloc, &
&                          EXCPH_gkkp,EXCPH_gkkp_alloc,EXCPH_gkkp_free, &
&                          k_plus_q_table,build_Q_map,n_exc_in,n_exc_out, &
&                          BSS_eh_table_in,BSS_eh_table_m1_in
 use RAMAN,          ONLY:RAMAN_omega_grid,RAMAN_n_omega,RAMAN_broadening, &
&                          RAMAN_ph_freq_threshold,RAMAN_npol, &
&                          RAMAN_tensor_1ph_vs_omega_alloc, &
&                          RAMAN_tensor_1ph_vs_omega
 use LIVE_t,         ONLY:live_timing
 use com,            ONLY:msg
 use parallel_m,     ONLY:PP_indexes,myid,PP_indexes_reset
 use parallel_int,   ONLY:PP_redux_wait,PARALLEL_index
 use interfaces,     ONLY:EXC_WF_symm_qpoint
 !
 use y_memory_alloc
 !
 implicit none
 !
 type(levels)      ::E
 type(bz_samp)     ::k,q
 type(X_t)         ::X
 !
 ! Work Space
 !
 integer, external     :: io_ELPH,io_EXCPH_gkkp
 integer  :: ID_gkkp,ID_exc_gkkp,io_err,io_ID
 integer  :: iw,il,i_alpha,i_beta,i_pol_in,i_pol_out
 integer  :: nmodes,n_exc
 real(SP) :: omega_L,ph_E,broading_Ha,ram_fac
 complex(SP) :: denom_S,denom_Sp
 complex(SP), allocatable :: EXC_dip(:,:)       ! (npol, n_exc) exciton dipoles
 complex(SP), allocatable :: dipS_res(:,:)      ! (npol, n_exc) resonant dipole/denom
 complex(SP), allocatable :: dipS_ares(:,:)     ! (npol, n_exc) anti-resonant dipole/denom
 complex(SP), allocatable :: dipSp_res(:,:)     ! (npol, n_exc) shifted resonant
 complex(SP), allocatable :: dipSp_ares(:,:)    ! (npol, n_exc) shifted anti-resonant
 complex(SP), allocatable :: BS_energies(:)     ! (n_exc) complex energies with broadening
 complex(SP) :: ram_tensor_tmp(3,3)
 complex(SP) :: Gkkp_contrib
 !
 call section('=','1-phonon Excitonic Raman')
 !
 ! Load exciton-phonon matrix elements
 ! They should have been computed already with ExcGkkp
 !
 call io_control(ACTION=OP_RD_CL,COM=REP,SEC=(/1/),MODE=VERIFY,ID=ID_exc_gkkp)
 io_err=io_EXCPH_gkkp(ID_exc_gkkp)
 !
 if (io_err/=0) then
   call warning('[RAMAN] Exciton-phonon matrix elements not found.')
   call warning('[RAMAN] Please run ExcGkkp first.')
   return
 endif
 !
 ! Load excitonic data
 !
 call EXCPH_load_L(1,X,'check','Lout')
 call EXCPH_load_L(1,X,'check','Lin')
 !
 call BSS_alloc()
 call BSE_alloc(k,q)
 call EXCPH_load_L(1,X,'load','Lin')
 !
 ! Compute exciton dipoles: d_a(S) = sum_H A_H(S) * <v_H|v_a|c_H>
 ! These are loaded via the EXC_dipole routine used in EXCPH_optics
 !
 call EXC_dipole(k,E,q,X)
 !
 n_exc_in =EXCPH_states(2)-EXCPH_states(1)+1
 n_exc_out=EXCPH_sum(2)-EXCPH_sum(1)+1
 nmodes   =elph_branches(2)-elph_branches(1)+1
 n_exc    =BSS_n_eig
 !
 call msg('sr','Number of exciton states (in) :',n_exc_in)
 call msg('sr','Number of exciton states (sum):',n_exc_out)
 call msg('sr','Number of phonon modes        :',nmodes)
 call msg('sr','Number of omega_L points      :',RAMAN_n_omega)
 !
 ! Build exciton dipoles from BSE residuals
 ! BS_R_left and BS_R_right contain the optical dipole residuals
 ! For now we use the residuals loaded by EXCPH_load_L
 ! EXC_dip(pol, S) = <0|v_pol|S>
 !
 ! TODO: Extract full polarization-resolved exciton dipoles
 ! For now, we use the projected dipoles from the BSE solution
 ! This requires the EXCPH machinery to be extended
 !
 YAMBO_ALLOC(EXC_dip,(3,EXCPH_states(1):EXCPH_states(2)))
 YAMBO_ALLOC(BS_energies,(EXCPH_states(1):EXCPH_states(2)))
 !
 broading_Ha=RAMAN_broadening/2.0_SP
 !
 ! Set complex energies: E_S - i*eta
 BS_energies(:)=BS_E(EXCPH_states(1):EXCPH_states(2))-cmplx(rZERO,broading_Ha,SP)
 !
 ! Allocate output
 call RAMAN_tensor_1ph_vs_omega_alloc(RAMAN_n_omega,nmodes)
 !
 ! Allocate intermediate arrays
 YAMBO_ALLOC(dipS_res,(3,EXCPH_states(1):EXCPH_states(2)))
 YAMBO_ALLOC(dipS_ares,(3,EXCPH_states(1):EXCPH_states(2)))
 YAMBO_ALLOC(dipSp_res,(3,EXCPH_states(1):EXCPH_states(2)))
 YAMBO_ALLOC(dipSp_ares,(3,EXCPH_states(1):EXCPH_states(2)))
 !
 ram_fac=1.0_SP/real(k%nbz,SP)/sqrt(DL_vol)
 !
 call live_timing('Raman 1ph exc',RAMAN_n_omega*nmodes)
 !
 ! Main loop over incident light frequencies
 !
 do iw=1,RAMAN_n_omega
   !
   omega_L=RAMAN_omega_grid(iw)
   !
   ! Precompute resonant and anti-resonant dipole contributions
   ! dipS_res(a,S) = conj(d_a(S)) / (omega_L - E_S)
   ! dipS_ares(a,S) = d_a(S) / (omega_L + E_S)
   !
   do i_alpha=EXCPH_states(1),EXCPH_states(2)
     do i_pol_in=1,RAMAN_npol
       dipS_res(i_pol_in,i_alpha) = conjg(EXC_dip(i_pol_in,i_alpha)) &
&                                   / (omega_L - BS_energies(i_alpha))
       dipS_ares(i_pol_in,i_alpha) = EXC_dip(i_pol_in,i_alpha) &
&                                    / (omega_L + BS_energies(i_alpha))
     enddo
   enddo
   !
   ! Loop over phonon modes
   !
   do il=elph_branches(1),elph_branches(2)
     !
     ! Read exciton-phonon matrix elements for this mode at q=0
     ! EXCPH_gkkp(il, i_beta, i_alpha) = <S'=i_beta | dV_il | S=i_alpha>
     !
     ph_E=sqrt(abs(ph_freqs_sq(1,il)))  ! Gamma-point phonon
     !
     if (ph_E < RAMAN_ph_freq_threshold) then
       call live_timing(steps=1)
       cycle
     endif
     !
     ! Precompute shifted dipoles for outgoing photon
     ! dipSp_res(b,S') = conj(d_b(S')) / (omega_L - E_{S'} - omega_nu)
     ! dipSp_ares(b,S') = d_b(S') / (omega_L + E_{S'} - omega_nu)
     !
     do i_beta=EXCPH_sum(1),EXCPH_sum(2)
       do i_pol_out=1,RAMAN_npol
         dipSp_res(i_pol_out,i_beta) = conjg(EXC_dip(i_pol_out,i_beta)) &
&                                       / (omega_L - BS_energies(i_beta) - ph_E)
         dipSp_ares(i_pol_out,i_beta) = EXC_dip(i_pol_out,i_beta) &
&                                        / (omega_L + BS_energies(i_beta) - ph_E)
       enddo
     enddo
     !
     ram_tensor_tmp=cZERO
     !
     ! Compute Raman tensor for this mode and omega_L:
     ! R_{ab} = sum_{S,S'} conj(dipS_res(a,S)) * G(S',S) * conj(dipSp_res(b,S'))
     !        + sum_{S,S'} dipS_ares(a,S) * G(S',S) * dipSp_ares(b,S')
     !
     ! Load exc-ph matrix elements for this q-point and mode
     ! At Gamma (q=0, iq_bz=1), we read from the database
     !
     call io_control(ACTION=OP_RD_CL,COM=NONE,SEC=(/2/),MODE=DUMP,ID=ID_exc_gkkp)
     io_err=io_EXCPH_gkkp(ID_exc_gkkp)
     !
     do i_pol_in=1,RAMAN_npol
       do i_pol_out=1,RAMAN_npol
         !
         ! Resonant term
         do i_alpha=EXCPH_states(1),EXCPH_states(2)
           do i_beta=EXCPH_sum(1),EXCPH_sum(2)
             Gkkp_contrib=EXCPH_gkkp(il,i_beta,i_alpha)
             ! R_ab += conj(dipS_res_a(S)) * G(S',S) * conj(dipSp_res_b(S'))
             ram_tensor_tmp(i_pol_in,i_pol_out) = ram_tensor_tmp(i_pol_in,i_pol_out) &
&              + conjg(dipS_res(i_pol_in,i_alpha)) * Gkkp_contrib &
&              * conjg(dipSp_res(i_pol_out,i_beta))
           enddo
         enddo
         !
         ! Anti-resonant term
         do i_alpha=EXCPH_states(1),EXCPH_states(2)
           do i_beta=EXCPH_sum(1),EXCPH_sum(2)
             Gkkp_contrib=EXCPH_gkkp(il,i_beta,i_alpha)
             ram_tensor_tmp(i_pol_in,i_pol_out) = ram_tensor_tmp(i_pol_in,i_pol_out) &
&              + dipS_ares(i_pol_in,i_alpha) * Gkkp_contrib &
&              * dipSp_ares(i_pol_out,i_beta)
           enddo
         enddo
         !
       enddo
     enddo
     !
     ! Scale by prefactor: sqrt(|omega_L - omega_nu|/omega_L) / (N_k * sqrt(V))
     !
     ram_tensor_tmp = ram_tensor_tmp * sqrt(abs(omega_L - ph_E)/omega_L) * ram_fac
     !
     RAMAN_tensor_1ph_vs_omega(iw,il-elph_branches(1)+1,:,:) = ram_tensor_tmp(:,:)
     !
     call live_timing(steps=1)
     !
   enddo ! il (modes)
   !
 enddo ! iw (omega)
 !
 call live_timing()
 !
 ! Cleanup
 !
 YAMBO_FREE(EXC_dip)
 YAMBO_FREE(BS_energies)
 YAMBO_FREE(dipS_res)
 YAMBO_FREE(dipS_ares)
 YAMBO_FREE(dipSp_res)
 YAMBO_FREE(dipSp_ares)
 !
 call BSS_free()
 call BSE_free()
 !
end subroutine RAMAN_oneph_exc
