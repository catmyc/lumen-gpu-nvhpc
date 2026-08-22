! 
! License-Identifier: GPL
!
! Copyright (C) 2026 The Yambo / Lumen Team
!
! Authors (see AUTHORS file for details): CA
!

#include<y_memory.h>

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
  complex(SP),   intent(out) :: xhi2_out(NR_n_freqs,3,3,3) !! Non-linear optical conductivity tensor \sigma_{i;bc}
  !
  ! Work Space
  !
  integer      :: iv, ic, ik, ikbz, ik_plus, ik_minus, id_red, idir, iw, i_spin
  integer      :: ib, ic_pol, iv_prime, ic_prime
  integer      :: idx(3), idx_p(3), idx_m(3)
  real(SP)     :: E_v, E_c, delta_k, eps0
  real(SP)     :: phase_grad_val(3)
  complex(SP)  :: W_cv(3), pole_freq, omega_cv, delta_broad
  complex(SP)  :: R_plus, R_minus
  character(2) :: ordering
  !
  ! Temporary arrays for c^(1) and c_tilde^(1) generalized for polarization (iv, ic, ib)
  complex(SP), allocatable :: c1_local(:,:,:)        !! First-order response coefficients c^{(1)} at k
  complex(SP), allocatable :: c1_plus(:,:,:)         !! First-order response coefficients at k + \Delta k
  complex(SP), allocatable :: c1_minus(:,:,:)        !! First-order response coefficients at k - \Delta k
  complex(SP), allocatable :: c1_tilde_plus(:,:,:)   !! Covariant projected coefficients at k + \Delta k
  complex(SP), allocatable :: c1_tilde_minus(:,:,:)  !! Covariant projected coefficients at k - \Delta k
  complex(SP), allocatable :: dc1_tilde_plus(:,:,:)  !! Field-dependent matrix correction \Delta\tilde{c}^{(1)} at k + \Delta k
  complex(SP), allocatable :: dc1_tilde_minus(:,:,:) !! Field-dependent matrix correction \Delta\tilde{c}^{(1)} at k - \Delta k
  !
  integer      :: n_val, n_con
  !
  xhi2_out = cZERO
  ordering = 'r'
  i_spin   = 1
  eps0     = 1.0e-10_SP  ! Regularization parameter (Eqs. D5-D6)
  !
  n_val = E%nbf(i_spin) - NR_bands(1) + 1
  n_con = NR_bands(2) - E%nbf(i_spin)
  !
  allocate(c1_local(NR_bands(1):E%nbf(i_spin), E%nbf(i_spin)+1:NR_bands(2), 3))
  allocate(c1_plus(NR_bands(1):E%nbf(i_spin), E%nbf(i_spin)+1:NR_bands(2), 3))
  allocate(c1_minus(NR_bands(1):E%nbf(i_spin), E%nbf(i_spin)+1:NR_bands(2), 3))
  allocate(c1_tilde_plus(NR_bands(1):E%nbf(i_spin), E%nbf(i_spin)+1:NR_bands(2), 3))
  allocate(c1_tilde_minus(NR_bands(1):E%nbf(i_spin), E%nbf(i_spin)+1:NR_bands(2), 3))
  allocate(dc1_tilde_plus(NR_bands(1):E%nbf(i_spin), E%nbf(i_spin)+1:NR_bands(2), 3))
  allocate(dc1_tilde_minus(NR_bands(1):E%nbf(i_spin), E%nbf(i_spin)+1:NR_bands(2), 3))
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
          omega_cv = cmplx(E_c - E_v, 0._SP)
          
          W_cv(:) = DIP_iR(:, ic, iv, ik, i_spin)
          
          pole_freq = delta_rep(Xw%p(iw), omega_cv, ordering, Xw%damp_type)
          do ib = 1, 3
            c1_local(iv, ic, ib) = W_cv(ib) / pole_freq
          enddo
        enddo
      enddo
      !
      !--------------------------------------------------------------------------
      ! Loop over reciprocal lattice vectors for phase gradient calculation
      !--------------------------------------------------------------------------
      do id_red = 1, 3
        if (k_map%max_kdir(id_red) == 1) cycle
        
        delta_k = 2.0_SP * pi / real(k_map%max_kdir(id_red), SP)
        
        idx_p = idx; idx_p(id_red) = idx_p(id_red) + k_map%step
        idx_m = idx; idx_m(id_red) = idx_m(id_red) - k_map%step
        
        idx_p = k_periodic_idx(idx_p, k_map)
        idx_m = k_periodic_idx(idx_m, k_map)
        
        ik_plus  = k_map%k_map_dir(idx_p(1), idx_p(2), idx_p(3))
        ik_minus = k_map%k_map_dir(idx_m(1), idx_m(2), idx_m(3))
        
        ! Compute c^(1) at neighboring k-points k+dk and k-dk for all polarizations
        do iv = NR_bands(1), E%nbf(i_spin)
          do ic = E%nbf(i_spin) + 1, NR_bands(2)
            ! k_plus
            omega_cv = cmplx(E%E(ic, k%sstar(ik_plus, 1), i_spin) - E%E(iv, k%sstar(ik_plus, 1), i_spin), 0._SP)
            pole_freq = delta_rep(Xw%p(iw), omega_cv, ordering, Xw%damp_type)
            do ib = 1, 3
              c1_plus(iv, ic, ib) = DIP_iR(ib, ic, iv, k%sstar(ik_plus, 1), i_spin) / pole_freq
            enddo
            
            ! k_minus
            omega_cv = cmplx(E%E(ic, k%sstar(ik_minus, 1), i_spin) - E%E(iv, k%sstar(ik_minus, 1), i_spin), 0._SP)
            pole_freq = delta_rep(Xw%p(iw), omega_cv, ordering, Xw%damp_type)
            do ib = 1, 3
              c1_minus(iv, ic, ib) = DIP_iR(ib, ic, iv, k%sstar(ik_minus, 1), i_spin) / pole_freq
            enddo
          enddo
        enddo
        
        !------------------------------------------------------------------------
        ! Step 3: Covariant projection & Field-dependent matrix correction (Eq. D3/D4)
        !------------------------------------------------------------------------
        c1_tilde_plus  = cZERO
        c1_tilde_minus = cZERO
        dc1_tilde_plus  = cZERO
        dc1_tilde_minus = cZERO
        
        do iv = NR_bands(1), E%nbf(i_spin)
          do ic = E%nbf(i_spin) + 1, NR_bands(2)
            do ib = 1, 3
              
              ! 3a: Zeroth-order covariant projection via sum over intermediate conduction bands (ic_prime)
              do ic_prime = E%nbf(i_spin) + 1, NR_bands(2)
                c1_tilde_plus(iv, ic, ib)  = c1_tilde_plus(iv, ic, ib) + &
                  c1_plus(iv, ic_prime, ib) * DIP_S(ic_prime, ic, id_red, ikbz, i_spin)
                  
                c1_tilde_minus(iv, ic, ib) = c1_tilde_minus(iv, ic, ib) + &
                  c1_minus(iv, ic_prime, ib) * conjg(DIP_S(ic_prime, ic, id_red, ik_minus, i_spin))
              enddo

              ! 3b: First-order perturbation expansion \Delta\tilde{c}^{(1)} via sum over intermediate valence bands (iv_prime)
              do iv_prime = NR_bands(1), E%nbf(i_spin)
                dc1_tilde_plus(iv, ic, ib)  = dc1_tilde_plus(iv, ic, ib) - &
                  DIP_S(iv, iv_prime, id_red, ikbz, i_spin) * c1_plus(iv_prime,ic, ib) &  
 &                    * DIP_S(iv_prime, ic, id_red, ikbz, i_spin)
                  
                dc1_tilde_minus(iv, ic, ib) = dc1_tilde_minus(iv, ic, ib) - &
                  conjg(DIP_S(iv, iv_prime, id_red, ik_minus, i_spin)) &
&                      * c1_minus(iv_prime, ic, ib) * conjg(DIP_S(iv_prime, ic, id_red, ik_minus, i_spin))
              enddo

              ! Full covariant coefficient c_tilde^(1) = c_tilde^(1)_0 + \Delta c_tilde^(1) (Eq. D3)
              c1_tilde_plus(iv, ic, ib)  = c1_tilde_plus(iv, ic, ib)  + dc1_tilde_plus(iv, ic, ib)
              c1_tilde_minus(iv, ic, ib) = c1_tilde_minus(iv, ic, ib) + dc1_tilde_minus(iv, ic, ib)
              
            enddo
          enddo
        enddo
        
        !------------------------------------------------------------------------
        ! Step 4: Gauge-Invariant Phase Gradient & Full Conductivity Tensor
        !------------------------------------------------------------------------
        do iv = NR_bands(1), E%nbf(i_spin)
          E_v = E%E(iv, ik, i_spin)
          do ic = E%nbf(i_spin) + 1, NR_bands(2)
            E_c = E%E(ic, ik, i_spin)
            omega_cv = cmplx(E_c - E_v, 0.0_SP, kind=SP)
            
            ! Gauge-invariant ratios and Phase gradient per transition evaluated for each polarization
            do ib = 1, 3
              R_plus  = (c1_tilde_plus(iv, ic, ib)  * conjg(c1_local(iv, ic, ib))) / (abs(c1_local(iv, ic, ib))**2 + eps0)
              R_minus = (c1_tilde_minus(iv, ic, ib) * conjg(c1_local(iv, ic, ib))) / (abs(c1_local(iv, ic, ib))**2 + eps0)
              
              phase_grad_val(ib) = ( atan2(aimag(R_plus), real(R_plus)) - &
                                     atan2(aimag(R_minus), real(R_minus)) ) / (2.0_SP * delta_k)
            enddo
            
            W_cv(:) = DIP_iR(:, ic, iv, ik, i_spin)
            delta_broad = delta_rep(Xw%p(iw), omega_cv, ordering, Xw%damp_type)
            
            ! Accumulation of full tensor \sigma_{idir; ib, ic_pol} (Eq. 50 / Eq. C13)
            do idir = 1, 3
              do ib = 1, 3
                do ic_pol = 1, 3
                  xhi2_out(iw, idir, ib, ic_pol) = xhi2_out(iw, idir, ib, ic_pol) + &
                    E_c * (W_cv(ib) * conjg(W_cv(ic_pol))) * delta_broad * phase_grad_val(ib) * a(id_red, idir)
                enddo
              enddo
            enddo

          enddo
        enddo
        
      enddo ! id_red
      
    enddo ! iw
    call live_timing(steps=1)
  enddo ! ikbz
  
  call live_timing()
  
  ! Final normalization by cell volume, k-point grid size, and spin factor (Eq. C13)
  xhi2_out = (xhi2_out * spin_occ) / (real(k%nbz, SP) * DL_vol)
  
  deallocate(c1_local, c1_plus, c1_minus, c1_tilde_plus, c1_tilde_minus, dc1_tilde_plus, dc1_tilde_minus)
  
end subroutine Shift_Current
