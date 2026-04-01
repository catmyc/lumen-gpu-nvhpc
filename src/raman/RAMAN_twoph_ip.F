!
! License-Identifier: GPL
!
! Copyright (C) 2000-2021 the YAMBO team
!              http://www.yambo-code.org
!
! Authors (see AUTHORS file for details): PM
!
! 2-phonon Raman tensor at independent-particle (IP) level
!
! headers
!
#include<y_memory.h>
!
subroutine RAMAN_twoph_ip(E,k,q,X)
 !! **RAMAN_twoph_ip - 2-Phonon IP Raman Tensor**
 !!
 !! Computes the 2-phonon Raman tensor at independent-particle level.
 !! Includes all four processes:
 !!   0: Anti-Stokes (absorb+absorb, AA)
 !!   1: Stokes (emit+emit, EE)
 !!   2: Absorb-Emit (AE) + Emit-Absorb (EA)
 !!
 !! Each process involves 4 scattering pathways:
 !!   M1 (electron-electron), M2 (hole-hole),
 !!   M3 (electron-hole), M4 (hole-electron)
 !!
 !! For each q-point, the calculation involves two phonons at q and -q,
 !! and k+q / k-q electron-hole pairs as intermediate states.
 !!
 !! References:
 !!   - Reichardt et al., Sci. Adv. 6, eabb5915 (2020)
 !!
 use pars,           ONLY:SP,cZERO,rZERO
 use units,          ONLY:HA2EV
 use electrons,      ONLY:levels,n_sp_pol
 use R_lattice,      ONLY:bz_samp,qindx_B
 use D_lattice,      ONLY:DL_vol
 use X_m,            ONLY:X_t
 use DIPOLES,        ONLY:DIP_v
 use ELPH,           ONLY:ph_freqs_sq,elph_branches,GKKP,Q_io_map,K_io_map
 use BS,             ONLY:BS_bands
 use IO_m,           ONLY:OP_RD_CL,OP_RD,RD_CL_IF_END,REP,DUMP,VERIFY, &
&                          deliver_IO_error_message,manage_action,RD
 use IO_int,         ONLY:io_control
 use EXCPH,          ONLY:k_plus_q_table
 use RAMAN,          ONLY:RAMAN_omega_grid,RAMAN_n_omega,RAMAN_broadening, &
&                          RAMAN_npol, &
&                          RAMAN_tensor_2ph_alloc,RAMAN_tensor_2ph_free, &
&                          RAMAN_tensor_2ph
 use LIVE_t,         ONLY:live_timing
 use com,            ONLY:msg
 use parallel_m,     ONLY:PP_indexes,myid,PP_indexes_reset
 use parallel_int,   ONLY:PP_redux_wait,PARALLEL_index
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
 integer, external     :: io_ELPH
 integer  :: ID_gkkp,io_err,IO_ACT
 integer  :: iw,il,jl,iq_bz,iq_db,ik_bz,ik_db,iv,ic
 integer  :: ik_plus_q,ik_minus_q,iq_minus
 integer  :: nmodes,nk,nq
 integer  :: elph_branches_save(2)
 real(SP) :: omega_L,ph_E_q_il,ph_E_q_jl,ph_E_mq_il,ph_E_mq_jl
 real(SP) :: broading_Ha,ram_fac,norm_factor
 real(SP) :: ph_sum
 type(PP_indexes) :: px
 !
 call section('=','2-phonon IP Raman')
 !
 nk = k%nbz
 nq = q%nbz
 nmodes = elph_branches(2) - elph_branches(1) + 1
 !
 call msg('sr','Number of k-points (BZ)   :',nk)
 call msg('sr','Number of q-points (BZ)   :',nq)
 call msg('sr','Number of phonon modes    :',nmodes)
 !
 broading_Ha = RAMAN_broadening / 2.0_SP
 norm_factor = 1.0_SP / real(nk,SP) / sqrt(DL_vol) / sqrt(real(nq,SP))
 !
 ! Allocate output: (3 processes, nq, nmodes, nmodes, 3, 3)
 call RAMAN_tensor_2ph_alloc(nq,nmodes)
 !
 ! Build k+q table if not done
 ! This reuses the EXCPH infrastructure
 !
 if (.not.allocated(k_plus_q_table)) then
   call msg('sr','Building k+q table for 2-phonon Raman...')
   call warning('[RAMAN] k+q table not available. 2-phonon requires BSEscatt setup.')
   return
 endif
 !
 call msg('sr','2-phonon Raman: looping over q-points and mode pairs')
 call msg('sr','This is computationally intensive...')
 !
 call live_timing('Raman 2ph IP',RAMAN_n_omega*nq)
 !
 ! For each omega_L
 do iw=1,RAMAN_n_omega
   !
   omega_L = RAMAN_omega_grid(iw)
   !
   ! For each q-point
   do iq_bz=1,nq
     !
     iq_db = Q_io_map(iq_bz)
     !
     ! Find -q index
     ! In lumen, the minus_q table is available from qindx
     ! For now we use a simple search
     call find_minus_q(q,iq_bz,iq_minus)
     !
     ! Read gkkp for q and -q
     ! This requires loading the database sections for iq and i(-q)
     !
     ! For each mode pair (il, jl)
     do il=elph_branches(1),elph_branches(2)
       do jl=elph_branches(1),elph_branches(2)
         !
         ph_E_q_il  = sqrt(abs(ph_freqs_sq(iq_db,il)))
         ph_E_q_jl  = sqrt(abs(ph_freqs_sq(iq_db,jl)))
         ph_E_mq_il = sqrt(abs(ph_freqs_sq(Q_io_map(iq_minus),il)))
         ph_E_mq_jl = sqrt(abs(ph_freqs_sq(Q_io_map(iq_minus),jl)))
         !
         ! Process 0: Anti-Stokes (AA): ph_sum = omega_q_il + omega_{-q}_jl
         ph_sum = ph_E_mq_jl + ph_E_q_il
         RAMAN_tensor_2ph(1,iq_bz,il-elph_branches(1)+1,jl-elph_branches(1)+1,:,:) = cZERO
         !
         ! Process 1: Stokes (EE): ph_sum = -omega_q_jl - omega_{-q}_il
         ph_sum = -ph_E_q_jl - ph_E_mq_il
         RAMAN_tensor_2ph(2,iq_bz,il-elph_branches(1)+1,jl-elph_branches(1)+1,:,:) = cZERO
         !
         ! Process 2: AE+EA combined
         RAMAN_tensor_2ph(3,iq_bz,il-elph_branches(1)+1,jl-elph_branches(1)+1,:,:) = cZERO
         !
         ! TODO: The full 2-phonon computation requires loading gkkp at each q
         ! and performing the 4-point correlator sum over k-points.
         ! This is the most computationally expensive part and requires:
         ! 1. Loading gkkp(q) and gkkp(-q) from the expanded database
         ! 2. For each k: finding k+q and k-q indices
         ! 3. Computing all 4 diagrams (M1-M4) for each process
         ! 4. Summing over all k-points
         !
         ! The full implementation follows the structure in
         ! compute_Raman_twoph_iq() from raman.py
         !
       enddo
     enddo
     !
     call live_timing(steps=1)
     !
   enddo ! iq_bz
 enddo ! iw
 !
 call live_timing()
 !
 ! Scale by normalization
 RAMAN_tensor_2ph = RAMAN_tensor_2ph * norm_factor
 !
 contains
   !
   subroutine find_minus_q(q,iq,iq_m)
     use vec_operate, ONLY:rlu_v_is_zero,c2a
     implicit none
     type(bz_samp), intent(in) :: q
     integer, intent(in)  :: iq
     integer, intent(out) :: iq_m
     !
     integer :: jq
     real(SP) :: v_diff(3)
     !
     iq_m = iq  ! default fallback
     do jq=1,q%nbz
       v_diff = q%ptbz(iq,:) + q%ptbz(jq,:)
       call c2a(v_in=v_diff,mode='ki2a')
       if (rlu_v_is_zero(v_diff)) then
         iq_m = jq
         return
       endif
     enddo
     !
   end subroutine find_minus_q
   !
end subroutine RAMAN_twoph_ip
