!
! License-Identifier: GPL
!
! Copyright (C) 2026 The Lumen Team
!
! Authors (see AUTHORS file for details): CA
!
subroutine NR_dipoles_bz(ikbz,i_sp_pol,nbf,k,r_cv)
 !
 ! Interband position matrix elements r_cv = <u_{c,k}| r |u_{v,k}> (c conduction, v valence)
 ! at the BZ point ikbz, expressed in the SAME gauge as the wave-functions used to build
 ! the overlaps DIP_S (i.e. the IBZ wave-function rotated by WF_symm_kpoint_g_tmp).
 !
 ! Conventions (see DIPOLE_covariant.F, where DIP_v = DIP_iR*(Ev-Ec)):
 !
 !   DIP_iR(:,ic,iv,ik) = <v| i r |c> = i r_vc         (IBZ only)
 !
 ! For a BZ point obtained with the operation S (real 3x3 matrix dl_sop):
 !   - spatial symmetry  : u'(r) =       u(S^-1 r)    ->  r'_vc =       S r_vc
 !   - with time reversal: u'(r) = conjg[u(S^-1 r)]   ->  r'_vc = conjg(S r_vc)
 ! DIPOLE_rotate returns S*DIP_iR, conjugated when S contains TR, i.e.
 ! conjg(S i r_vc) = -i conjg(S r_vc) on TR points. Its overall sign is therefore
 ! wrong by -1 on TR points: irrelevant for |r|^2, but NOT for the shift vector,
 ! which multiplies dipoles at neighbouring k-points. This is corrected here.
 ! Band-independent phases (fractional translations, G-shifts) cancel in all the
 ! gauge-invariant products used by Shift_Current / Injection_Current.
 !
 use pars,           ONLY:SP,cI
 use D_lattice,      ONLY:S_contains_TR
 use R_lattice,      ONLY:bz_samp
 use nl_resp,        ONLY:NR_bands
 !
 implicit none
 !
 integer,       intent(in)  :: ikbz,i_sp_pol,nbf
 type(bz_samp), intent(in)  :: k
 complex(SP),   intent(out) :: r_cv(3,nbf+1:NR_bands(2),NR_bands(1):nbf)
 !
 ! Work Space
 !
 integer     :: ic,iv
 complex(SP) :: dip(3),ph
 !
 ph=-cI
 if (S_contains_TR(k%sstar(ikbz,2))) ph=cI
 !
 do iv=NR_bands(1),nbf
   do ic=nbf+1,NR_bands(2)
     call DIPOLE_rotate(ic,iv,ikbz,i_sp_pol,"DIP_iR",k,dip)
     r_cv(:,ic,iv)=conjg(ph*dip)
   enddo
 enddo
 !
end subroutine NR_dipoles_bz
