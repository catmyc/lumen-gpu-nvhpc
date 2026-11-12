!
! License-Identifier: GPL
!
! Copyright (C) 2025-2026 the Lumen team
!              http://www.yambo-code.org
!
! Authors (see AUTHORS file for details): PMI, NM
!
! 1-phonon Raman tensor at independent-particle (IP) level
! Phys. Rev. B 113, 085201 – Published 2 February, 2026 
! DOI: 10.1103/ty8m-mgml 
! Appendix
!
! headers
!
#include<y_memory.h>
!
subroutine RAMAN_oneph_ip(E,k,q,X)
 !! **RAMAN_oneph_ip - 1-Phonon IP Raman Tensor**
 !!
 !! Computes the 1-phonon Stokes Raman tensor at the independent-particle
 !! level. Uses electronic dipoles <c|iR|v>(<v|iR|c> in Lumen) and electron-phonon matrix
 !! elements g_{cc'}(k,q=0) and g_{vv'}(k,q=0).
 !!
 !! The Raman tensor for mode nu is:
 !! M^{\mu \nu}_{\mathrm{res}}(\omega_L, \omega_\lambda) =
 !! \sum_{\mathbf{k},c,v,v'}\frac{\left(d^{\nu}_{\mathbf{k}c'v}\right)^*\left(g^{\lambda}_{\mathbf{k}cc'}\right)^*
 !! d^{\mu}_{\mathbf{k}cv}}{\left(\hbar \omega_L - \Delta E_{\mathbf{k}c',\mathbf{k}v} 
 !! - \hbar \omega_\lambda + i\gamma\right)
 !!\left(\hbar \omega_L - \Delta E_{\mathbf{k}c,\mathbf{k}v} + i\gamma\right)}
 !!-\sum_{\mathbf{k},c,v,v'}\frac{\left(d^{\nu}_{\mathbf{k}cv'}\right)^*
 !!\left(g^{\lambda}_{\mathbf{k}v'v}\right)^*d^{\mu}_{\mathbf{k}cv}}{
 !!\left(\hbar \omega_L - \Delta E_{\mathbf{k}c,\mathbf{k}v'} - \hbar \omega_\lambda + i\gamma\right)
 !!\left(\hbar \omega_L - \Delta E_{\mathbf{k}c,\mathbf{k}v} + i\gamma\right)}.
 !!   + anti-resonant terms
 !! Eq (D2) from the referenced paper
 !! NOTE: the code uses the opposite overall sign (electron -, hole +) to match
 !! the EXCPH g_SS' convention, see the comment at the electron-scattering loop.
 !! Dipoles are in the paper convention
 !!
 !! where Delta_E_cv = E_c(k) - E_v(k) and d_a are the electronic dipoles,
 !! built from DIP_iR as in RAMAN_oneph_exc:
 !!   length   gauge: d_a = <c|iR_a|v>
 !!   velocity gauge: d_a = -i Delta_E_cv <c|iR_a|v>  (PRB 95, 155203, Eqs. 57-58)
 !!
 use pars,           ONLY:SP,cZERO,rZERO,cI
 use units,          ONLY:HA2EV
 use electrons,      ONLY:levels,n_sp_pol
 use R_lattice,      ONLY:bz_samp
 use D_lattice,      ONLY:DL_vol
 use X_m,            ONLY:X_t,global_gauge
 use DIPOLES,        ONLY:DIP_iR
 use ELPH_intfcs,    ONLY:ELPH_alloc
 use ELPH,           ONLY:ph_freqs_sq,elph_branches,GKKP,Q_io_map,K_io_map,elph_bands
 use RAMAN,          ONLY:RAMAN_omega_grid,RAMAN_n_omega,RAMAN_broadening, &
&                          RAMAN_ph_freq_threshold,RAMAN_npol, &
&                          RAMAN_tensor_1ph_vs_omega_alloc, &
&                          RAMAN_tensor_1ph_vs_omega, &
&                          RAMAN_bands
 use IO_m,           ONLY:OP_RD,RD_CL,REP,DUMP, OP_RD_CL
 use IO_int,         ONLY:io_control
 use LIVE_t,         ONLY:live_timing
 use parallel_m,     ONLY:PP_indexes,myid,PP_indexes_reset
 use parallel_int,   ONLY:PP_redux_wait,PARALLEL_index
 use com,            ONLY:msg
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
 integer  :: ID_gkkp,io_err
 integer  :: iw,il,ik_bz,ik_ibz,ik_db,iv,ic,ivp,icp,i_pol_in,i_pol_out
 integer  :: nmodes,nk
 integer  :: elph_branches_save(2),iq_db
 integer  :: n_cv_pairs  ! diagnostic counter
 integer  :: il_idx
 type(PP_indexes) :: px
 real(SP) :: omega_L,ph_E,broading_Ha,ram_fac,inv_sqrt_2phE
 real(SP) :: dE_cv,dE_inner
 complex(SP) :: delta_E_cv,delta_E_inner
 complex(SP) :: gcc_val,gvv_val
 complex(SP) :: res_prod,ares_prod
 complex(SP) :: dip_cv(3),dip_cpv(3),dip_cvp(3)
 complex(SP), allocatable :: dip_rot(:,:,:,:)       ! precomputed rotated dipoles
 complex(SP), allocatable :: outer_res_w(:)         ! outer resonant denom vs omega
 complex(SP), allocatable :: outer_ares_w(:)        ! outer anti-resonant denom vs omega
 complex(SP), allocatable :: inner_res_ph_w(:)      ! inner resonant denom vs omega
 complex(SP), allocatable :: inner_ares_ph_w(:)     ! inner anti-resonant denom vs omega
 !
 call section('=','1-phonon IP Raman')
 !
 ! We need dipoles at all k-points in BZ
 ! DIP_iR has shape: (3, ic, iv, ik, i_sp_pol)
 ! Note: DIP_iR stores <v|iR|c> so DIP_iR(a,ic,iv,ik) = <v_k|iR_a|c_k>
 ! For absorption we use conjg(DIP_iR)
 ! In this subroutine the dipoles will be converted to the absorption dipoles (conjg(DIP_iR))
 !
 ! We also need gkkp at q=0 (Gamma point)
 !
 ! Determine band ranges
 ! If RAMAN_bands is at default (/1,1/), fall back to elph_bands from the database
 !
 if (RAMAN_bands(1)==1.and.RAMAN_bands(2)==1) RAMAN_bands=elph_bands
 !
 call msg('sr','Raman bands range         :',RAMAN_bands)
 !
 nk = k%nbz
 nmodes = elph_branches(2) - elph_branches(1) + 1
 !
 call msg('sr','Number of k-points (BZ)   :',nk)
 call msg('sr','Number of phonon modes    :',nmodes)
 call msg('sr','Number of omega_L points / :',RAMAN_n_omega)
 !
 broading_Ha = RAMAN_broadening / 2.0_SP
 ram_fac = 1.0_SP / real(nk,SP) / sqrt(DL_vol)
 !
 ! Allocate output
 call RAMAN_tensor_1ph_vs_omega_alloc(RAMAN_n_omega,nmodes)
 !
 ! Open gkkp_expanded database and read Gamma-point matrix elements
 ! Step 1: read header (SEC=1)
 ! Step 2: read matrix elements at Gamma (SEC=iq_db+1)
 !
 iq_db = Q_io_map(1)  ! Gamma point
 elph_branches_save = elph_branches
 !
 ! Step 1: open and read header (keep file open)
 call io_control(ACTION=OP_RD,COM=REP,MODE=DUMP,SEC=(/1/),ID=ID_gkkp)
 io_err=io_ELPH(ID_gkkp,'gkkp_expanded')
 if (io_err/=0) call error('El-Ph database not found')
 elph_branches = elph_branches_save
 !
 ! Step 2: read Gamma-point fragment and close
 call io_control(ACTION=RD_CL,SEC=(/iq_db+1/),ID=ID_gkkp)
 io_err = io_ELPH(ID_gkkp,'gkkp_expanded')
 if (io_err/=0) call error('Error reading gkkp_expanded at Gamma point')
 !
 ! Diagnostics: check that key ingredients are non-zero
 !
 !call msg('sr','[RAMAN DBG] DIP_v allocated :',allocated(DIP_v))
 !call msg('sr','[RAMAN DBG] GKKP%dVc allocated :',allocated(GKKP%dVc))
 !if (allocated(DIP_v)) then
 !  call msg('sr','[RAMAN DBG] DIP_v shape    :',shape(DIP_v))
 !  call msg('sr','[RAMAN DBG] max|DIP_v|     :',maxval(abs(DIP_v)))
 !endif
 !if (allocated(GKKP%dVc)) then
 !  call msg('sr','[RAMAN DBG] GKKP%dVc shape :',shape(GKKP%dVc))
 !  call msg('sr','[RAMAN DBG] max|GKKP%dVc|  :',maxval(abs(GKKP%dVc)))
 !endif
 call msg('sr','[RAMAN] elph_bands      :',elph_bands)
 call msg('sr','[RAMAN] RAMAN_bands     :',RAMAN_bands)
 !call msg('sr','[RAMAN DBG] ram_fac         :',ram_fac)
 !
 ! Precompute symmetry-rotated dipoles for all (ic_cond, iv_val, ik_bz)
 ! This avoids calling DIPOLE_rotate millions of times inside the hot loops.
 ! dip_rot(:, ic, iv, ik_bz) = <iv, k_bz | iR | ic, k_bz> (rotated)
 ! Only valid entries are filled (ic=conduction, iv=valence).
 !
 ! PHYSICAL REVIEW B 95, 155203 (2017), as in RAMAN_oneph_exc
 ! Velocity gauge dipoles: -i x Delta_E_cv (Eqs. 57-58)
 ! IP denominators use the constant RAMAN_broadening, hence the
 ! constant damping form (real Delta_E_cv) of RAMAN_oneph_exc is used.
 !
 YAMBO_ALLOC(dip_rot,(3,RAMAN_bands(1):RAMAN_bands(2),RAMAN_bands(1):RAMAN_bands(2),nk))
 dip_rot=cZERO
 call live_timing('Raman dipole precomp',nk)
 do ik_bz=1,nk
   ik_ibz = k%sstar(ik_bz,1)
   do ic=RAMAN_bands(1),RAMAN_bands(2)
     if (E%f(ic,ik_ibz,1) > 0.5_SP) cycle  ! skip valence
     do iv=RAMAN_bands(1),RAMAN_bands(2)
       if (E%f(iv,ik_ibz,1) < 0.5_SP) cycle  ! skip conduction
       call DIPOLE_rotate(ic,iv,ik_bz,1,'DIP_iR',k,dip_rot(:,ic,iv,ik_bz))
       if (trim(global_gauge)=='velocity') then
         dip_rot(:,ic,iv,ik_bz) = -cI* dip_rot(:,ic,iv,ik_bz) * (E%E(ic,ik_ibz,1)-E%E(iv,ik_ibz,1))
       endif
     enddo
   enddo
   call live_timing(steps=1)
 enddo
 !Converting to the absorption Dipoles
 dip_rot = conjg(dip_rot)
 call live_timing()
 !
 !
 ! Allocate omega-sized work arrays for denominator precomputation
 !
 YAMBO_ALLOC(outer_res_w,(RAMAN_n_omega))
 YAMBO_ALLOC(outer_ares_w,(RAMAN_n_omega))
 YAMBO_ALLOC(inner_res_ph_w,(RAMAN_n_omega))
 YAMBO_ALLOC(inner_ares_ph_w,(RAMAN_n_omega))
 !
 ! Parallelization over omega range was problematic because of some cache misses 
 ! Setup parallel distribution over phonon modes
 !
 call PP_indexes_reset(px)
 call PARALLEL_index(px,uplim=elph_branches(2:2),low_range=elph_branches(1:1))
 !
 call live_timing('Raman 1ph IP',px%n_of_elements(myid+1)*nk)
 !
 ! Main loop: modes (outer, parallel) -> k-points -> bands -> omega (innermost)
 ! Omega-independent quantities (dipoles, GKKP, energies) are computed once
 ! per (il, ik_bz, ic, iv, icp/ivp) and reused across all omega points.
 !
 do il=elph_branches(1),elph_branches(2)
   !
   if (.not.px%element_1D(il)) cycle
   !
   ph_E = sqrt(abs(ph_freqs_sq(iq_db,il)))
   il_idx = il - elph_branches(1) + 1
   !
   if (ph_E < RAMAN_ph_freq_threshold) then
     call live_timing(steps=nk)
     cycle
   endif
   !
   inv_sqrt_2phE = 1.0_SP / sqrt(2.0_SP*ph_E)
   n_cv_pairs = 0
   !
   do ik_bz=1,nk
     !
     ik_ibz = k%sstar(ik_bz,1)
     ik_db = K_io_map(ik_bz)
     !
     do ic=RAMAN_bands(1),RAMAN_bands(2)
       if (E%f(ic,ik_ibz,1) > 0.5_SP) cycle  ! ic must be conduction (empty)
       !
       do iv=RAMAN_bands(1),RAMAN_bands(2)
         if (E%f(iv,ik_ibz,1) < 0.5_SP) cycle  ! iv must be valence (occupied)
         n_cv_pairs = n_cv_pairs + 1
         !
         ! Omega-independent: outer dipole and energy difference
         !
         dip_cv = dip_rot(:,ic,iv,ik_bz)
         dE_cv = E%E(ic,ik_ibz,1) - E%E(iv,ik_ibz,1)
         delta_E_cv = cmplx(dE_cv,-broading_Ha,SP)
         !
         ! Precompute outer denominators for all omega (once per cv pair)
         !
         do iw=1,RAMAN_n_omega
           outer_res_w(iw)  = 1.0_SP / (RAMAN_omega_grid(iw) - delta_E_cv)
           outer_ares_w(iw) = 1.0_SP / (RAMAN_omega_grid(iw) + delta_E_cv)
         enddo
         !
         ! Electron scattering: sum over c'
         !
         ! SIGN CONVENTION (TO BE FIXED/DECIDED): Eq. (D2) has + for electron and
         ! - for hole scattering. Here the signs are flipped (electron -, hole +)
         ! to match EXCPH_gkkp_eval.F, which builds g_SS' as hole(+) minus
         ! electron(-) (see the FIX ME there). With the opposite signs the
         ! kernel-free excitonic tensor is -R_IP, and the subtractive embedding of
         ! RAMAN_oneph_ipexc gives R_IP(full)-2*R_IP(window) instead of R_IP(full).
         ! The overall sign drops out of |M|^2, so standalone intensities are
         ! unaffected. If the EXCPH convention is changed, restore the D2 signs here.
         !
         do icp=RAMAN_bands(1),RAMAN_bands(2)
           if (E%f(icp,ik_ibz,1) > 0.5_SP) cycle  ! icp must be conduction
           !
           ! Omega-independent: GKKP and dipole
           gcc_val = GKKP%dVc(il,ic,icp,ik_db,1) * inv_sqrt_2phE
           dip_cpv = dip_rot(:,icp,iv,ik_bz)
           !
           ! Precompute inner denominators for all omega
           dE_inner = E%E(icp,ik_ibz,1) - E%E(iv,ik_ibz,1)
           delta_E_inner = cmplx(dE_inner,-broading_Ha,SP)
           do iw=1,RAMAN_n_omega
             inner_res_ph_w(iw)  = 1.0_SP / (RAMAN_omega_grid(iw) - delta_E_inner - ph_E)
             inner_ares_ph_w(iw) = 1.0_SP / (RAMAN_omega_grid(iw) + delta_E_inner - ph_E)
           enddo
           !
           ! Sweep omega (innermost, tight loop)
           do i_pol_in=1,RAMAN_npol
             do i_pol_out=1,RAMAN_npol
               res_prod  = dip_cv(i_pol_in) * conjg(gcc_val) * conjg(dip_cpv(i_pol_out))
               ares_prod = conjg(dip_cv(i_pol_in)) * gcc_val * dip_cpv(i_pol_out)
               do iw=1,RAMAN_n_omega
                 RAMAN_tensor_1ph_vs_omega(iw,il_idx,i_pol_in,i_pol_out) = &
&                  RAMAN_tensor_1ph_vs_omega(iw,il_idx,i_pol_in,i_pol_out) &
&                  - res_prod  * outer_res_w(iw) * inner_res_ph_w(iw) &
&                  - ares_prod * outer_ares_w(iw) * inner_ares_ph_w(iw)   ! sign flipped, see above
               enddo
             enddo
           enddo
           !
         enddo ! icp
         !
         ! Hole scattering: sum over v'
         !
         do ivp=RAMAN_bands(1),RAMAN_bands(2)
           if (E%f(ivp,ik_ibz,1) < 0.5_SP) cycle  ! ivp must be valence
           !
           ! Omega-independent: GKKP and dipole
           gvv_val = GKKP%dVc(il,ivp,iv,ik_db,1) * inv_sqrt_2phE
           dip_cvp = dip_rot(:,ic,ivp,ik_bz)
           !
           ! Precompute inner denominators for all omega
           dE_inner = E%E(ic,ik_ibz,1) - E%E(ivp,ik_ibz,1)
           delta_E_inner = cmplx(dE_inner,-broading_Ha,SP)
           do iw=1,RAMAN_n_omega
             inner_res_ph_w(iw)  = 1.0_SP / (RAMAN_omega_grid(iw) - delta_E_inner - ph_E)
             inner_ares_ph_w(iw) = 1.0_SP / (RAMAN_omega_grid(iw) + delta_E_inner - ph_E)
           enddo
           !
           ! Sweep omega (innermost, tight loop)
           do i_pol_in=1,RAMAN_npol
             do i_pol_out=1,RAMAN_npol
               res_prod  = dip_cv(i_pol_in) * conjg(dip_cvp(i_pol_out)) * conjg(gvv_val)
               ares_prod = conjg(dip_cv(i_pol_in)) * dip_cvp(i_pol_out) * gvv_val
               do iw=1,RAMAN_n_omega
                 RAMAN_tensor_1ph_vs_omega(iw,il_idx,i_pol_in,i_pol_out) = &
&                  RAMAN_tensor_1ph_vs_omega(iw,il_idx,i_pol_in,i_pol_out) &
&                  + res_prod  * outer_res_w(iw) * inner_res_ph_w(iw) &
&                  + ares_prod * outer_ares_w(iw) * inner_ares_ph_w(iw)   ! sign flipped, see electron term
               enddo
             enddo
           enddo
           !
         enddo ! ivp
         !
       enddo ! iv
     enddo ! ic
     !
     call live_timing(steps=1)
     !
   enddo ! ik_bz
   !
   ! Apply Stokes factor and prefactor (per mode, sweep omega)
   !
   if (trim(global_gauge)=='length') then
   do iw=1,RAMAN_n_omega
     RAMAN_tensor_1ph_vs_omega(iw,il_idx,:,:) = &
&      RAMAN_tensor_1ph_vs_omega(iw,il_idx,:,:) &
&      * sqrt(abs(RAMAN_omega_grid(iw) - ph_E)*RAMAN_omega_grid(iw)) * abs(RAMAN_omega_grid(iw) - ph_E)  * ram_fac
   !\omega_D*\omega_L^3 of Yang Hao (length)
   enddo
   else if (trim(global_gauge)=='velocity') then
   do iw=1,RAMAN_n_omega
     RAMAN_tensor_1ph_vs_omega(iw,il_idx,:,:) = &
&      RAMAN_tensor_1ph_vs_omega(iw,il_idx,:,:) &
&      * sqrt(abs(cmplx(RAMAN_omega_grid(iw) - ph_E,broading_Ha,SP)) &
&            /abs(cmplx(RAMAN_omega_grid(iw)       ,broading_Ha,SP))) * ram_fac
   !frac{|\omega_D+i\eta|}{|\omega_L+i\eta|}, constant damping
   enddo
   endif
   !
   call msg('sr','[RAMAN DBG] mode, n_cv_pairs:',(/il,n_cv_pairs/))
   !
 enddo ! il (modes)
 !
 ! Reduce partial results from all CPUs
 !
 call PP_redux_wait(RAMAN_tensor_1ph_vs_omega)
 !
 call live_timing()
 !
 call PP_indexes_reset(px)
 !
 YAMBO_FREE(outer_res_w)
 YAMBO_FREE(outer_ares_w)
 YAMBO_FREE(inner_res_ph_w)
 YAMBO_FREE(inner_ares_ph_w)
 YAMBO_FREE(dip_rot)
 !
end subroutine RAMAN_oneph_ip
