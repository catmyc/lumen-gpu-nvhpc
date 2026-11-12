!
! License-Identifier: GPL
!
! Copyright (C) 2019 The Yambo Team
!
! Authors (see AUTHORS file for details): AF DS
!
! headers
!
#include<dev_defs.h>
!
!
!> Resonant exchange (local-field) matrix element between two e-h transitions.
!>
!> \f[ H^{\rm x}_{T_k T_p} = \sum_{G} \frac{O^*_{T_p}(G)\,O_{T_k}(G)}{|q+G|^2} \f]
!> where \f$O_T(G)\f$ are the exchange oscillators of the transitions (`BS_T_grp%O_x`) and
!> `bare_qpg` the bare Coulomb potential denominator \f$|q+G|\f$. The factor \f$4\pi/V\f$ is applied by the caller (`K_kernel`).
!> The sum is performed on the GPU when compiled with `_GPU`. For spin-polarized magnon calculations the term is zero.
!>
!> @param[in] iq          Index of the transferred momentum.
!> @param[in] BS_n_g_exch Number of G-vectors in the exchange sum.
!> @param[in] BS_T_grp_ip Transition group of the "p" transition.
!> @param[in] i_Tp        Index of the transition inside `BS_T_grp_ip`.
!> @param[in] BS_T_grp_ik Transition group of the "k" transition.
!> @param[in] i_Tk        Index of the transition inside `BS_T_grp_ik`.
!> @param[out] H_x         Exchange matrix element.
function K_exchange_kernel(iq, BS_n_g_exch, BS_T_grp_ip, i_Tp, BS_T_grp_ik, i_Tk) result(H_x)
  !==============================
  !
  ! :::EXCHANGE    (resonant):::
  !=============================
  !
  use pars,         ONLY: SP,rZERO,cZERO
  use electrons,    ONLY: n_sp_pol
  use BS,           ONLY: BS_T_group,l_BS_magnons
  use wrapper_omp,  ONLY: Vstar_dot_V_omp
  use R_lattice,    ONLY: bare_qpg, bare_qpg_d
  implicit none
  !
  integer,                  intent(in) :: iq,BS_n_g_exch,i_Tp,i_Tk
  type(BS_T_group), target, intent(in) :: BS_T_grp_ip,BS_T_grp_ik
  complex(SP) :: H_x
  !
#ifdef _GPU
  complex(SP), pointer DEV_ATTR :: BS_T_grp_ip_O_x_p(:,:)
  complex(SP), pointer DEV_ATTR :: BS_T_grp_ik_O_x_p(:,:)
  integer :: ig
  real(SP):: H_x_r,H_x_i
#endif
  !
  if (l_BS_magnons.and.n_sp_pol==2) then
    H_x=cZERO
    return
  endif
  !
#ifdef _GPU
  !
  BS_T_grp_ip_O_x_p => DEV_VAR(BS_T_grp_ip%O_x)
  BS_T_grp_ik_O_x_p => DEV_VAR(BS_T_grp_ik%O_x)
  !
  H_x_r=rZERO
  H_x_i=rZERO
  !
  !DEV_ACC_DEBUG data present(BS_T_grp_ip_O_x_p,BS_T_grp_ik_O_x_p,bare_qpg)
  !DEV_ACC parallel loop private(ig,H_x) reduction(+:H_x_r,H_x_i)
  !DEV_CUF kernel do(1) <<<*,*>>>
  !DEV_OMPGPU target map(present,alloc:BS_T_grp_ip_O_x_p,BS_T_grp_ik_O_x_p,bare_qpg)
  !DEV_OMPGPU teams loop private(ig,H_x) reduction(+:H_x_r,H_x_i)
  do ig = 1, BS_n_g_exch
    H_x=conjg(BS_T_grp_ip_O_x_p(ig,i_Tp))*BS_T_grp_ik_O_x_p(ig,i_Tk)/DEV_VAR(bare_qpg)(iq,ig)**2
    H_x_r=H_x_r+real(H_x,SP)
    H_x_i=H_x_i+aimag(H_x)
  enddo
  !DEV_OMPGPU end target
  !DEV_ACC_DEBUG end data
  !
  H_x=cmplx(H_x_r,H_x_i,kind=SP)
  !
#else
  H_x=Vstar_dot_V_omp(BS_n_g_exch, BS_T_grp_ip%O_x(:,i_Tp),&
                                   BS_T_grp_ik%O_x(:,i_Tk)/bare_qpg(iq,:BS_n_g_exch)**2)
#endif
  !
end function K_exchange_kernel
!
!
!
!
!> Exchange matrix element of the coupling block of the BSE.
!>
!> Same as `K_exchange_kernel` but connecting a resonant with an anti-resonant transition, i.e. without
!> complex conjugation of the first set of oscillators (beyond the Tamm-Dancoff approximation).
!>
!> @param[in] iq          Index of the transferred momentum.
!> @param[in] BS_n_g_exch Number of G-vectors in the exchange sum.
!> @param[in] BS_T_grp_ip Transition group of the "p" transition.
!> @param[in] i_Tp        Index of the transition inside `BS_T_grp_ip`.
!> @param[in] BS_T_grp_ik Transition group of the "k" transition.
!> @param[in] i_Tk        Index of the transition inside `BS_T_grp_ik`.
!> @param[out] H_x         Coupling exchange matrix element.
function K_exchange_kernel_coupling(iq, BS_n_g_exch, BS_T_grp_ip, i_Tp, BS_T_grp_ik, i_Tk) result(H_x)
  !==============================
  !
  ! :::EXCHANGE    (coupling):::
  !=============================
  !
  use pars,         ONLY: SP,rZERO,cZERO
  use electrons,    ONLY: n_sp_pol
  use BS,           ONLY: BS_T_group,l_BS_magnons
  use wrapper_omp,  ONLY: V_dot_V_omp
  use R_lattice,    ONLY: bare_qpg, minus_G, bare_qpg_d, minus_G_d
  !
  implicit none
  !
  integer,                  intent(in) :: iq, BS_n_g_exch,i_Tp,i_Tk
  type(BS_T_group), target, intent(in) :: BS_T_grp_ip,BS_T_grp_ik
  complex(SP) :: H_x
  !
#ifdef _GPU
  complex(SP), pointer DEV_ATTR :: BS_T_grp_ip_O_x_p(:,:)
  complex(SP), pointer DEV_ATTR :: BS_T_grp_ik_O_x_p(:,:)
  integer :: ig
  real(SP):: H_x_r,H_x_i
#endif
  !
  if (l_BS_magnons.and.n_sp_pol==2) then
    H_x=cZERO
    return
  endif
  !
#ifdef _GPU
  !
  BS_T_grp_ip_O_x_p => DEV_VAR(BS_T_grp_ip%O_x)
  BS_T_grp_ik_O_x_p => DEV_VAR(BS_T_grp_ik%O_x)
  !
  H_x_r=rZERO
  H_x_i=rZERO
  !
  !DEV_ACC_DEBUG data present(BS_T_grp_ip_O_x_p,BS_T_grp_ik_O_x_p,minus_G,bare_qpg)
  !DEV_ACC parallel loop private(ig,H_x) reduction(+:H_x_r,H_x_i)
  !DEV_CUF kernel do(1) <<<*,*>>>
  !DEV_OMPGPU target map(present,alloc:BS_T_grp_ip_O_x_p,BS_T_grp_ik_O_x_p,minus_G,bare_qpg)
  !DEV_OMPGPU teams loop private(H_x) reduction(+:H_x_r,H_x_i)
  do ig = 1, BS_n_g_exch
    H_x = BS_T_grp_ip_O_x_p( DEV_VAR(minus_G)(ig),i_Tp) *BS_T_grp_ik_O_x_p(ig,i_Tk)/DEV_VAR(bare_qpg)(iq,ig)**2
    H_x_r=H_x_r+real(H_x,SP)
    H_x_i=H_x_i+aimag(H_x)
  enddo
  !DEV_OMPGPU end target
  !DEV_ACC_DEBUG end data
  !
  H_x=cmplx(H_x_r,H_x_i,SP)
  !
#else
  H_x=V_dot_V_omp(BS_n_g_exch, BS_T_grp_ip%O_x( minus_G(1:BS_n_g_exch),i_Tp),&
                               BS_T_grp_ik%O_x(:,i_Tk)/bare_qpg(iq,:BS_n_g_exch)**2)
#endif
 !
end function K_exchange_kernel_coupling
