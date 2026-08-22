! 
! License-Identifier: GPL
!
! Copyright (C) 2026 The Yambo / Lumen Team
!
! Authors (see AUTHORS file for details): CA
!

!>
!! @file Shift_Current.F90
!! @brief Calculates the non-linear shift current conductivity tensor \(\sigma^{(2)}\).
!! @details
!! Implements the shift current response calculation using the covariant derivative 
!! and gauge-invariant phase gradient method according to Appendices C and D.
!!
!! @author CA
!! @date 2026
!!

#include<y_memory.h>

!>
!! @brief Main routine for the shift current response function calculation.
!!
!! @param[in]  E         Electronic energy levels and occupation structure.
!! @param[in]  k         Brillouin zone sampling and k-point mapping.
!! @param[in]  Dip       Transition dipoles and overlap matrix structures.
!! @param[in]  Xw        Frequency sampling mesh and damping parameters.
!! @param[out] xhi2_out  Calculated second-order non-linear conductivity tensor.
!!
subroutine Shift_Current(E,k,Dip,Xw,xhi2_out)
  !
  use pars,           ONLY: pi, SP, cI, cZERO, cONE, schlen
  use electrons,      ONLY: levels, n_sp_pol, spin_occ
  use DIPOLES,        ONLY: DIPOLE_t, DIP_S, DIP_iR
  use D_lattice,      ONLY: DL_vol, a
  use frequency,      ONLY: w_samp
  use R_lattice,      ONLY: bz_samp, k_map
  use vec_operate,    ONLY: k_periodic_idx
  use nl_resp,        ONLY: NR_bands, NR_n_freqs
  use smearing,       ONLY: delta_rep, smear_r
  use LIVE_t,         ONLY: live_timing
  use y_memory_alloc
  !
  implicit none
  !
  type(levels),   intent(in) :: E        !! Electronic structure energy levels
  type(bz_samp),  intent(in) :: k        !! Brillouin zone k-point sampling structure
  type(DIPOLE_t), intent(in) :: Dip      !! Dipole matrices and overlap factors
  type(w_samp),   intent(in) :: Xw       !! Frequency sampling grid
  complex(SP),   intent(out) :: xhi2_out(NR_n_freqs,3,3) !! Non-linear optical conductivity tensor
  !
  ! Work Space
  !
  integer      :: iv, ic, ik, ikbz, ik_plus, ik_minus, id_red, idir, iw, i_spin
  integer      :: idx(3), idx_p(3), idx_m(3)
  real(SP)     :: E_v, E_c, delta_k, eps0
  complex(SP)  :: W_cv(3), pole_freq, omega_cv
  complex(SP)  :: R_plus, R_minus
  real(SP)     :: phase_grad(3)
  character(2) :: ordering
  !
  ! Temporary arrays for c^(1) and c_tilde^(1)
  complex(SP), allocatable :: c1_local(:,:)        !! First-order response coefficients \(c^{(1)}\) at \(k\)
  complex(SP), allocatable :: c1_plus(:,:)         !! First-order response coefficients at \(k + \Delta k\)
  complex(SP), allocatable :: c1_minus(:,:)        !! First-order response coefficients at \(k - \Delta k\)
  complex(SP), allocatable :: c1_tilde_plus(:,:)   !! Covariant projected coefficients at \(k + \Delta k\)
  complex(SP), allocatable :: c1_tilde_minus(:,:)  !! Covariant projected coefficients at \(k - \Delta k\)
  !
  integer      :: nv, nc, n_val, n_con
  !
  xhi2_out = cZERO
  ordering = 'r'
  i_spin   = 1
  eps0     = 1.0e-10_SP  ! Regularization to prevent division by zero (Eqs. D5-D6)
  !
  n_val = E%nbf(i_spin) - NR_bands(1) + 1
  n_con = NR_bands(2) - E%nbf(i_spin)
  !
  allocate(c1_local(NR_bands(1):E%nbf(i_spin), E%nbf(i_spin)+1:NR_bands(2)))
  allocate(c1_plus(NR_bands(1):E%nbf(i_spin), E%nbf(i_spin)+1:NR_bands(2)))
  allocate(c1_minus(NR_bands(1):E%nbf(i_spin), E%nbf(i_spin)+1:NR_bands(2)))
  allocate(c1_tilde_plus(NR_bands(1):E%nbf(i_spin), E%nbf(i_spin)+1:NR_bands(2)))
  allocate(c1_tilde_minus(NR_bands(1):E%nbf(i_spin), E%nbf(i_spin)+1:NR_bands(2)))
  !
  call live_timing("Shift Current (Eq. 50):", k%nbz)
  !
  do ikbz = 1, k%nbz
    ik = k%sstar(ikbz, 1)
    idx = k_map%k_map_inv(ikbz, :)
    !
    do iw = 1, Xw%n_freqs
      !
      !--------------------------------------------------------------------------
      ! Step 1 & 2: First-order response coefficients c^(1)(w) at k (Eqs. B9 / D2)
      !--------------------------------------------------------------------------
      do iv = NR_bands(1), E%nbf(i_spin)
        E_v = E%E(iv, ik, i_spin)
        do ic = E%nbf(i_spin) + 1, NR_bands(2)
          E_c = E%E(ic, ik, i_spin)
          omega_cv = cmplx(E_v - E_c, 0._SP)
          
          ! Transition dipole W_jn(k, w)
          W_cv(:) = DIP_iR(:, ic, iv, ik, i_spin)
          
          ! c_vc^(1)(w) = W_vc / (E_v - E_c - w - i*eta)
!          pole_freq = cmplx(E_v - E_c - real(Xw%p(iw), SP), -Xw%damp(iw), SP)
          pole_freq = delta_rep(Xw%p(iw), omega_cv,ordering,Xw%damp_type)
          c1_local(iv, ic) = W_cv(1) / pole_freq  ! polarization component example
        enddo
      enddo
      !
      !--------------------------------------------------------------------------
      ! Loop over reciprocal lattice vectors for the phase gradient calculation
      !--------------------------------------------------------------------------
      phase_grad(:) = 0.0_SP
      !
      do id_red = 1, 3
        if (k_map%max_kdir(id_red) == 1) cycle
        
        ! Reciprocal lattice spacing delta_k
        delta_k = 2.0_SP * pi / real(k_map%max_kdir(id_red), SP)
        
        ! Indices for neighbor k-points: k + Delta k and k - Delta k
        idx_p = idx; idx_p(id_red) = idx_p(id_red) + k_map%step
        idx_m = idx; idx_m(id_red) = idx_m(id_red) - k_map%step
        
        idx_p = k_periodic_idx(idx_p, k_map)
        idx_m = k_periodic_idx(idx_m, k_map)
        
        ik_plus  = k_map%k_map_dir(idx_p(1), idx_p(2), idx_p(3))
        ik_minus = k_map%k_map_dir(idx_m(1), idx_m(2), idx_m(3))
        
        ! Compute c^(1) at neighboring k-points k+dk and k-dk
        do iv = NR_bands(1), E%nbf(i_spin)
          do ic = E%nbf(i_spin) + 1, NR_bands(2)
            ! k_plus
            omega_cv=cmplx(E%E(iv,k%sstar(ik_plus,1),i_spin)-E%E(ic,k%sstar(ik_plus,1),i_spin),0._SP) 
            pole_freq = -delta_rep(Xw%p(iw),omega_cv,ordering,Xw%damp_type)
            c1_plus(iv, ic) = DIP_iR(1, ic, iv, k%sstar(ik_plus,1), i_spin) / pole_freq
            
            ! k_minus
            omega_cv=cmplx(E%E(iv,k%sstar(ik_minus,1),i_spin)-E%E(ic,k%sstar(ik_minus,1),i_spin),0._SP)
            pole_freq = -delta_rep(Xw%p(iw),omega_cv,ordering,Xw%damp_type)
            c1_minus(iv, ic) = DIP_iR(1, ic, iv, k%sstar(ik_minus,1), i_spin) / pole_freq
          enddo
        enddo
        
        !------------------------------------------------------------------------
        ! Step 3: Covariant projection using overlap matrices (Eq. D3)
        !------------------------------------------------------------------------
        ! c_tilde^(1)(k+dk) = S^(-1) * c^(1)(k+dk) * S*
        c1_tilde_plus  = cZERO
        c1_tilde_minus = cZERO
        
        do iv = NR_bands(1), E%nbf(i_spin)
          do ic = E%nbf(i_spin) + 1, NR_bands(2)
            ! Projection via overlap matrix DIP_S
            c1_tilde_plus(iv, ic)  = c1_plus(iv, ic)  * DIP_S(iv, ic, id_red, ikbz, i_spin)
            c1_tilde_minus(iv, ic) = c1_minus(iv, ic) * conjg(DIP_S(iv, ic, id_red, ik_minus, i_spin))
          enddo
        enddo
        
        !------------------------------------------------------------------------
        ! Step 4: Gauge-Invariant Ratios R^+ / R^- and Phase Gradient (Eqs. D5-D7)
        !------------------------------------------------------------------------
        do iv = NR_bands(1), E%nbf(i_spin)
          E_v = E%E(iv, ik, i_spin)
          do ic = E%nbf(i_spin) + 1, NR_bands(2)
            E_c = E%E(ic, ik, i_spin)
            omega_cv = cmplx(E_c - E_v, 0.0_SP, kind=SP)
            
            ! Gauge-invariant ratios R^+ and R^- (Eqs. D5, D6)
            R_plus  = (c1_tilde_plus(iv, ic)  * conjg(c1_local(iv, ic))) / (abs(c1_local(iv, ic))**2 + eps0)
            R_minus = (c1_tilde_minus(iv, ic) * conjg(c1_local(iv, ic))) / (abs(c1_local(iv, ic))**2 + eps0)
            
            ! Gradiente di fase calcolato per la specifica transizione (iv, ic)
            phase_grad_val = ( atan2(aimag(R_plus), real(R_plus)) - &
                               atan2(aimag(R_minus), real(R_minus)) ) / (2.0_SP * delta_k)
            
            W_cv(:) = DIP_iR(:, ic, iv, ik, i_spin)
            
            ! delta_rep richiede w_cmplx = cmplx(Xw%p(iw), 0.0_SP, SP)
            delta_broad = delta_rep(cmplx(Xw%p(iw), 0.0_SP, SP), omega_cv, ordering, Xw%damp_type)
            
            ! Accumulo nelle componenti cartesiane
            do idir = 1, 3
              xhi2_out(iw, idir, idir) = xhi2_out(iw, idir, idir) + &
                abs(W_cv(1))**2 * delta_broad * phase_grad_val * a(id_red, idir)
            enddo
            
          enddo
        enddo
        
      enddo ! id_red
      
    enddo ! iw
    call live_timing(steps=1)
  enddo ! ikbz
  
  call live_timing()
  
  ! Final normalization by cell volume and spin occupancy factor
  xhi2_out = xhi2_out / spin_occ / real(k%nbz, SP) / DL_vol
  
  deallocate(c1_local, c1_plus, c1_minus, c1_tilde_plus, c1_tilde_minus)
  
end subroutine Shift_Current
