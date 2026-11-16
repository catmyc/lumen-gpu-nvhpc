!
! License-Identifier: GPL
!
! Copyright (C) 2026 The Lumen Team
!
! Authors (see AUTHORS file for details): CA
!
subroutine NR_dipoles_bz(ikbz,i_sp_pol,nv1,nbf,nc2,k,r_cv)
 !
 ! Interband position matrix elements r_cv = <u_{c,k}| r |u_{v,k}> (v in [nv1,nbf], c in [nbf+1,nc2])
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
 ! gauge-invariant products used by Shift_Current / Injection_Current / SHG.
 !
 ! Non-periodic directions: the Cartesian components along directions not sampled by the
 ! k-grid (e.g. z in a 2D slab, where DIP_iR^z comes from the real-space x-operator) are set to
 ! zero. Along those directions there are no k-derivatives, so r^z cannot enter the generalized
 ! derivative consistently; in a slab with a horizontal mirror the products with an odd number
 ! of z indices must vanish, and with r^z they did not (MoS2 test, Nov 2026).
 ! Cartesian direction ia is periodic if some reduced direction i with more than one k-point
 ! has a(i,ia) /= 0 (d/dk_a = sum_i a(i,a)/(2 pi) d/dkappa_i).
 !
 use pars,           ONLY:SP,cI,cZERO
 use R_lattice,      ONLY:bz_samp,k_map
 use D_lattice,      ONLY:a
 !
 implicit none
 !
 integer,       intent(in)  :: ikbz,i_sp_pol,nv1,nbf,nc2
 type(bz_samp), intent(in)  :: k
 complex(SP),   intent(out) :: r_cv(3,nbf+1:nc2,nv1:nbf)
 !
 ! Work Space
 !
 integer     :: ic,iv,ia
 complex(SP) :: dip(3)
 logical     :: l_periodic(3)
 !
 do ia=1,3
   l_periodic(ia)=any(k_map%max_kdir(:)>1.and.abs(a(:,ia))>1.E-5_SP)
 enddo
 !
 do iv=nv1,nbf
   do ic=nbf+1,nc2
     call DIPOLE_rotate(ic,iv,ikbz,i_sp_pol,"DIP_iR",k,dip)
     r_cv(:,ic,iv)=conjg(-cI*dip)        ! r_cv = conjg(r_vc), r_vc = -i <v|ir|c>
     where(.not.l_periodic) r_cv(:,ic,iv)=cZERO
   enddo
 enddo
 !
end subroutine NR_dipoles_bz
