!
! License-Identifier: GPL
!
! Copyright (C) 2000-2021 the YAMBO team
!              http://www.yambo-code.org
!
! Authors (see AUTHORS file for details): PMI
!
! 1-phonon Raman tensor at independent-particle (IP) level
! Physical review. B, 2026-02, Vol.113 (8), Article 085201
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
 !! level. Uses electronic dipoles <c|v|v> and electron-phonon matrix
 !! elements g_{cc'}(k,q=0) and g_{vv'}(k,q=0).
 !!
 !! The Raman tensor for mode nu is:
 !!
 !! R_{ab}(nu) = (1/N_k*sqrt(V)) * sum_{k,cv}
 !!   d_a(ck,vk) * [g_cc'(nu)*d_b(c'k,vk) - d_b(ck,v'k)*g_v'v(nu)]
 !!   / [(omega_L - Delta_E_cv)(omega_L - Delta_E_cv - omega_nu)]
 !!   + anti-resonant terms
 !!
 !! where Delta_E_cv = E_c(k) - E_v(k) and d_a = <c|v_a|v> are
 !! electronic velocity matrix elements (dipoles).
 !!
 use pars,           ONLY:SP,cZERO,rZERO
 use units,          ONLY:HA2EV
 use ALLOC,          ONLY:ELPH_alloc, DIPOLE_ALLOC_elemental 
 use electrons,      ONLY:levels,n_sp_pol
 use R_lattice,      ONLY:bz_samp
 use D_lattice,      ONLY:DL_vol
 use X_m,            ONLY:X_t
 use DIPOLES,        ONLY:DIP_v, DIPOLE_t
 use ELPH,           ONLY:ph_freqs_sq,elph_branches,GKKP,Q_io_map,K_io_map,elph_bands
 use RAMAN,          ONLY:RAMAN_omega_grid,RAMAN_n_omega,RAMAN_broadening, &
&                          RAMAN_ph_freq_threshold,RAMAN_npol, &
&                          RAMAN_tensor_1ph_vs_omega_alloc, &
&                          RAMAN_tensor_1ph_vs_omega, &
&                          RAMAN_bands
 use IO_m,           ONLY:OP_RD_CL,OP_RD,RD_CL,RD_CL_IF_END,REP,DUMP,VERIFY, &
&                          deliver_IO_error_message,manage_action
 use IO_int,         ONLY:io_control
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
 type(DIPOLE_t)    ::DIPs
 !
 ! Work Space
 !
 integer, external     :: io_ELPH
 integer  :: ID_gkkp,io_err,IO_ACT
 integer  :: iw,il,ik_bz,ik_db,iv,ic,ivp,icp,i_pol_in,i_pol_out
 integer  :: nmodes,nk
 integer  :: elph_branches_save(2),iq_db
 integer  :: n_cv_pairs  ! diagnostic counter
 real(SP) :: omega_L,ph_E,broading_Ha,ram_fac
 complex(SP) :: delta_E,denom_res,denom_res_ph,denom_ares,denom_ares_ph
 complex(SP) :: dip_a,dip_b,gcc_val,gvv_val
 complex(SP) :: ram_tensor_tmp(3,3)
 complex(SP) :: tmp_res,tmp_ares
 !
 call section('=','1-phonon IP Raman')
 !
 ! We need dipoles at all k-points in BZ
 ! DIP_v has shape: (3, ic, iv, ik, i_sp_pol)
 ! Note: DIP_v stores <v|p|c> so DIP_v(a,ic,iv,ik) = <v_k|v_a|c_k>
 ! For absorption we use conjg(DIP_v)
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
 ! ALLOC DIPOLES
 !DIPOLE_ALLOC_elemental('DIP_v')
 !DIPOLE_IO(k,E, DIPs,'read',io_err,'DIP')

 ! Open gkkp_expanded database and read Gamma-point matrix elements
 ! Step 1: read header (SEC=1)
 ! Step 2: read matrix elements at Gamma (SEC=iq_db+1)
 !
 iq_db = Q_io_map(1)  ! Gamma point
 elph_branches_save = elph_branches
 call io_control(ACTION=OP_RD,COM=REP,MODE=DUMP,SEC=(/1/),ID=ID_gkkp)
 io_err = io_ELPH(ID_gkkp,'gkkp_expanded')
 elph_branches = elph_branches_save
 if (io_err/=0) then
   call warning('[RAMAN] Error reading gkkp_expanded header')
   return
 endif
 !
 ! Step 2: read Gamma-point fragment (loads GKKP%dVc)
 call io_control(ACTION=RD_CL,SEC=(/iq_db+1/),ID=ID_gkkp)
 io_err = io_ELPH(ID_gkkp,'gkkp_expanded')
 call ELPH_alloc('dV',GKKP=GKKP)
 if (io_err/=0) then
   call warning('[RAMAN] Error reading gkkp_expanded at Gamma point')
   return
 endif
 !
 ! Diagnostics: check that key ingredients are non-zero
 !
 call msg('sr','[RAMAN DBG] DIP_v allocated :',allocated(DIP_v))
 call msg('sr','[RAMAN DBG] GKKP%dVc allocated :',allocated(GKKP%dVc))
 if (allocated(DIP_v)) then
   call msg('sr','[RAMAN DBG] DIP_v shape    :',shape(DIP_v))
   call msg('sr','[RAMAN DBG] max|DIP_v|     :',maxval(abs(DIP_v)))
 endif
 if (allocated(GKKP%dVc)) then
   call msg('sr','[RAMAN DBG] GKKP%dVc shape :',shape(GKKP%dVc))
   call msg('sr','[RAMAN DBG] max|GKKP%dVc|  :',maxval(abs(GKKP%dVc)))
 endif
 call msg('sr','[RAMAN DBG] elph_bands      :',elph_bands)
 call msg('sr','[RAMAN DBG] RAMAN_bands     :',RAMAN_bands)
 call msg('sr','[RAMAN DBG] ram_fac         :',ram_fac)
 !
 call live_timing('Raman 1ph IP',RAMAN_n_omega*nmodes)
 !
 ! Main loop over incident photon energies
 !
 do iw=1,RAMAN_n_omega
   !
   omega_L = RAMAN_omega_grid(iw)
   !
   do il=elph_branches(1),elph_branches(2)
     !
     ph_E = sqrt(abs(ph_freqs_sq(iq_db,il)))
     !
     if (ph_E < RAMAN_ph_freq_threshold) then
       call live_timing(steps=1)
       cycle
     endif
     !
     ram_tensor_tmp = cZERO
     if (iw==1) n_cv_pairs=0
     !
     ! Loop over k-points and band pairs
     ! The IP Raman tensor involves:
     !
     ! Resonant:
     !   d_a(c,v,k) / (omega_L - Delta_cv) *
     !     [sum_c' gcc'(il,k) * d_b(c',v,k) / (omega_L - Delta_c'v - omega_nu)
     !    - sum_v' d_b(c,v',k) * gv'v(il,k) / (omega_L - Delta_cv' - omega_nu)]
     !
     do ik_bz=1,nk
       !
       ik_db = K_io_map(ik_bz)
       !
       do ic=RAMAN_bands(1),RAMAN_bands(2)
         do iv=RAMAN_bands(1),RAMAN_bands(2)
           !
           if (E%f(iv,ik_bz,1) < 0.5_SP) cycle  ! iv must be valence (occupied)
           if (E%f(ic,ik_bz,1) > 0.5_SP) cycle  ! ic must be conduction (empty)
           if (iw==1) n_cv_pairs=n_cv_pairs+1
           !
           ! Delta_E = E_c(k) - E_v(k) - i*eta
           delta_E = cmplx(E%E(ic,ik_bz,1) - E%E(iv,ik_bz,1), -broading_Ha, SP)
           !
           ! Resonant denominator: 1/(omega_L - Delta_E) !TO CHECK +- DELTA E
           denom_res = 1.0_SP / (omega_L - delta_E)
           ! Anti-resonant denominator: 1/(omega_L + Delta_E)
           denom_ares = 1.0_SP / (omega_L + delta_E)
           !
           do i_pol_in=1,RAMAN_npol
             !
             ! DIP_v(pol, ic_rel, iv_rel, ik, spin)
             ! Note: DIP_v stores <v|v_a|c>, for absorption we need conjg
             ! dip_a = <c|v_a|v> = conjg(<v|v_a|c>)
             !
             dip_a = conjg(DIP_v(i_pol_in, ic-RAMAN_bands(1)+1, iv-RAMAN_bands(1)+1, ik_bz, 1)) !TO CHECK SPINPOL CASE
             !
             do i_pol_out=1,RAMAN_npol
               !
               tmp_res = cZERO
               tmp_ares = cZERO
               !
               ! Electron scattering: sum over c'
               ! g_{c'c}(il,k) * <c'|v_b|v> / (omega_L - Delta_{c'v} - omega_nu)
               !
               do icp=RAMAN_bands(1),RAMAN_bands(2)
                 if (E%f(icp,ik_bz,1) > 0.5_SP) cycle  ! icp must be conduction
                 !
                 gcc_val = GKKP%dVc(il,icp,ic,ik_db,1) / sqrt(2.0_SP*ph_E)
                 dip_b = conjg(DIP_v(i_pol_out, icp-RAMAN_bands(1)+1, iv-RAMAN_bands(1)+1, ik_bz, 1))
                 !
                 denom_res_ph = 1.0_SP / (omega_L &
&                  - cmplx(E%E(icp,ik_bz,1)-E%E(iv,ik_bz,1),-broading_Ha,SP) - ph_E)
                 denom_ares_ph = 1.0_SP / (omega_L &
&                  + cmplx(E%E(icp,ik_bz,1)-E%E(iv,ik_bz,1),-broading_Ha,SP) - ph_E) !TO CHECK THE BROADENING COMPLEX CONJUG
                 !
                 tmp_res = tmp_res + conjg(gcc_val) * dip_b * denom_res_ph
                 tmp_ares = tmp_ares + gcc_val * conjg(dip_b) * denom_ares_ph
               enddo
               !
               ! Hole scattering: sum over v'
               ! -<c|v_b|v'> * g_{v'v}(il,k) / (omega_L - Delta_{cv'} - omega_nu)
               !
               do ivp=RAMAN_bands(1),RAMAN_bands(2)
                 if (E%f(ivp,ik_bz,1) < 0.5_SP) cycle  ! ivp must be valence
                 !
                 gvv_val = GKKP%dVc(il,ivp,iv,ik_db,1) / sqrt(2.0_SP*ph_E)
                 dip_b = conjg(DIP_v(i_pol_out, ic-RAMAN_bands(1)+1, ivp-RAMAN_bands(1)+1, ik_bz, 1))
                 !
                 denom_res_ph = 1.0_SP / (omega_L &
&                  - cmplx(E%E(ic,ik_bz,1)-E%E(ivp,ik_bz,1),-broading_Ha,SP) - ph_E)
                 denom_ares_ph = 1.0_SP / (omega_L &
&                  + cmplx(E%E(ic,ik_bz,1)-E%E(ivp,ik_bz,1),-broading_Ha,SP) - ph_E)
                 !
                 tmp_res = tmp_res - dip_b * conjg(gvv_val) * denom_res_ph
                 tmp_ares = tmp_ares - conjg(dip_b) * gvv_val * denom_ares_ph
               enddo
               !
               ! Accumulate: resonant + anti-resonant
               ! Resonant uses absorption dipole: conjg(dip_a) = DIP_v = <v|v_a|c>
               ! Anti-resonant uses emission dipole: dip_a = conjg(DIP_v) = <c|v_a|v>
               ram_tensor_tmp(i_pol_in,i_pol_out) = ram_tensor_tmp(i_pol_in,i_pol_out) &
&                + conjg(dip_a) * denom_res * tmp_res &
&                + dip_a * denom_ares * tmp_ares
               !
             enddo ! i_pol_out
           enddo ! i_pol_in
         enddo ! iv
       enddo ! ic
     enddo ! ik_bz
     !
     ! Diagnostics: print for first omega and first active mode only
     if (iw==1) then
       call msg('sr','[RAMAN DBG] mode, n_cv_pairs:',(/il,n_cv_pairs/))
       call msg('sr','[RAMAN DBG] max|ram_tensor_tmp| (before fac):',maxval(abs(ram_tensor_tmp)))
     endif
     !
     ! Scale by prefactor
     ram_tensor_tmp = ram_tensor_tmp * sqrt(abs(omega_L - ph_E)/omega_L) * ram_fac
     !
     RAMAN_tensor_1ph_vs_omega(iw, il-elph_branches(1)+1, :, :) = ram_tensor_tmp(:,:)
     !
     call live_timing(steps=1)
     !
   enddo ! il (modes)
 enddo ! iw (omega)
 !
 call live_timing()
 !
end subroutine RAMAN_oneph_ip
