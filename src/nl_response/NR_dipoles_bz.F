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
 ! For a BZ point obtained with the operation dl_sop(:,:,is):
 !   - spatial symmetry R (dl_sop = R) : u'(r) =       u(R^-1 r)   ->  <v'|ir|c'> = R DIP_iR
 !   - with time reversal (dl_sop = -R): u'(r) = conjg[u(R^-1 r)]  ->  <v'|ir|c'> = i R conjg(r_vc)
 !                                                                  = conjg(-R DIP_iR)
 ! DIPOLE_rotate returns dl_sop*DIP_iR, conjugated when is contains TR, which is exactly
 ! <v'|ir|c'> in both cases (Yambo stores dl_sop = -R for the TR operations). Hence
 ! r'_vc = -i * DIPOLE_rotate(...) on every BZ point, with no extra sign.
 ! (An earlier version flipped the sign on TR points: that was wrong, it broke the
 !  symmetry of the shift current whenever time reversal was used to unfold the BZ.)
 ! Band-independent phases (fractional translations, G-shifts) cancel in all the
 ! gauge-invariant products used by Shift_Current / Injection_Current.
 !
 use pars,           ONLY:SP,cI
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
 complex(SP) :: dip(3)
 !
 do iv=NR_bands(1),nbf
   do ic=nbf+1,NR_bands(2)
     call DIPOLE_rotate(ic,iv,ikbz,i_sp_pol,"DIP_iR",k,dip)
     r_cv(:,ic,iv)=conjg(-cI*dip)        ! r_cv = conjg(r_vc), r_vc = -i <v|ir|c>
   enddo
 enddo
 !
end subroutine NR_dipoles_bz
