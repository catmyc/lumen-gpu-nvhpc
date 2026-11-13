!
! License-Identifier: GPL
!
! Copyright (C) 2024 The Yambo Team
!
! Authors (see AUTHORS file for details): AM, CA, DS
!
subroutine LEVELS_mirror_bands_nl(E, X, Dip, l_USER_field)
  use levels_mirror_m, ONLY: num_user_fields, &
    idx_BndsRnXx, idx_BndsRnXs, idx_BndsRnXd, idx_BndsRnXp, idx_BndsRnXm, &
    idx_DipBands, idx_BSEBands, idx_RTBands, idx_SCBands, idx_NLBands, &
    idx_COLLBands, idx_el_photon_corr
  use electrons,     ONLY: levels
  use X_m,           ONLY: X_t
  use DIPOLES,       ONLY: DIPOLE_t
  use BS,            ONLY: BS_bands
  use QP_m,          ONLY: QP_n_G_bands
  use real_time,     ONLY: RT_bands,RT_bands_frozen
  use collision_ext, ONLY: COLL_bands,COLL_bands_frozen
  use hamiltonian,   ONLY: H_ref_bands,H_ref_bands_frozen
  use nl_optics,      ONLY: NL_bands,NL_bands_frozen

  implicit none

  type(levels)   :: E
  type(DIPOLE_t) :: Dip
  type(X_t)      :: X(5) 
  logical        :: l_USER_field(num_user_fields), dip_bands_defined

  integer :: i1, SCATT_bands(2), SCATT_hole_bands(2), DIP_bands(2)
  logical :: SCATT_bands_frozen(E%nb)

  ! Bands (Electronic levels)
  !---------------------------
  SCATT_bands = -1
  SCATT_bands_frozen = .false.
  do i1 = idx_RTBands, idx_el_photon_corr
    if (.not.(l_USER_field(i1))) cycle
    call set_scatt_bands(i1)
  enddo
  !
  ! Bands (Dipoles)
  !----------------
  DIP_bands = -1
  dip_bands_defined = .false.
  ! Start from input if present
  if (l_USER_field(idx_DipBands)) call def_dip_bands(Dip%ib)
  !
  ! Test scatt bands
  if( all((/SCATT_bands /= -1/))) call def_dip_bands(SCATT_bands)
  !
  ! Test other fields
  do i1 = idx_BndsRnXx, idx_BndsRnXm
    if (.not.(l_USER_field(i1))) cycle
    call def_dip_bands(X(i1)%ib)
  enddo
  !
  if (l_USER_field(idx_BSEBands)) call def_dip_bands(BS_bands)
  !
  if (l_USER_field(idx_RTBands)) call def_dip_bands(RT_bands)
  if (l_USER_field(idx_NLBands)) call def_dip_bands(NL_bands)
  !
  ! Any negative bands?
  !---------------------
  call fix_me(SCATT_bands)
  call fix_me(DIP_bands)
  !
  ! Now MIRROR in related bands ranges
  !------------------------------------
  COLL_bands = SCATT_bands
  COLL_bands_frozen = SCATT_bands_frozen
  H_ref_bands = SCATT_bands     
  H_ref_bands_frozen = SCATT_bands_frozen
  Dip%ib = DIP_bands

contains

  subroutine set_scatt_bands(i1)
    integer, intent(in) :: i1
    if (i1 == idx_RTBands) then
      SCATT_bands = RT_bands
      SCATT_bands_frozen = RT_bands_frozen
    endif
    if (i1 == idx_NLBands) then
      SCATT_bands = NL_bands
      SCATT_bands_frozen = NL_bands_frozen
    endif
    if (i1 == idx_COLLBands) then
      RT_bands = COLL_bands
      RT_bands_frozen = COLL_bands_frozen
      SCATT_bands = COLL_bands
      SCATT_bands_frozen = COLL_bands_frozen
    endif
  end subroutine set_scatt_bands

  subroutine fix_me(bands)
    integer :: bands(2)
    if (bands(2)>E%nb) call error("Number of bands in input larger than bands available")
    if (bands(1)<=0) bands(1)=1
    if (bands(2)<=0) bands(2)=E%nb
  end subroutine fix_me

  subroutine def_dip_bands(bands_in)
    integer, intent(in) :: bands_in(2)
    if (dip_bands_defined) then
      DIP_bands(1) = min(DIP_bands(1), bands_in(1))
      DIP_bands(2) = max(DIP_bands(2), bands_in(2))
    else
      dip_bands_defined = .true.
      DIP_bands = bands_in
    endif
  end subroutine def_dip_bands

end subroutine LEVELS_mirror_bands_nl
!
!
subroutine LEVELS_frozen_nl(en)
 !
 use electrons,     ONLY:levels
 use BS,            ONLY:BS_bands,BS_bands_frozen,BS_bands_frozen_ch
 use real_time,     ONLY:RT_bands,RT_bands_frozen,RT_bands_frozen_ch
 use collision_ext, ONLY:COLL_bands,COLL_bands_frozen,COLL_bands_frozen_ch
 use hamiltonian,   ONLY:H_ref_bands,H_ref_bands_frozen
 use nl_optics,     ONLY:NL_bands,NL_bands_frozen,NL_bands_frozen_ch
 !
 implicit none
 !
 type(levels), intent(in) :: en          
 !
 if(allocated(BS_bands_frozen)) deallocate(BS_bands_frozen)
 allocate(BS_bands_frozen(BS_bands(1):BS_bands(2)))
 call LEVELS_frozen_local(BS_bands,BS_bands_frozen,BS_bands_frozen_ch,"BSE",BS_bands(2)-BS_bands(1)+1)
 !
 if(allocated(H_ref_bands_frozen)) deallocate(H_ref_bands_frozen)
 allocate(H_ref_bands_frozen(en%nb))
 H_ref_bands_frozen=0
 if(allocated(COLL_bands_frozen)) deallocate(COLL_bands_frozen)
 allocate(COLL_bands_frozen(en%nb))
 call LEVELS_frozen_local((/1,COLL_bands(2)/),COLL_bands_frozen,COLL_bands_frozen_ch,"COLL",en%nb)
 if(allocated(RT_bands_frozen)) deallocate(RT_bands_frozen)
 allocate(RT_bands_frozen(en%nb))
 call LEVELS_frozen_local((/1,RT_bands(2)/),RT_bands_frozen,RT_bands_frozen_ch,"RT",en%nb)
 if(allocated(NL_bands_frozen)) deallocate(NL_bands_frozen)
 allocate(NL_bands_frozen(en%nb))
 call LEVELS_frozen_local((/1,NL_bands(2)/),NL_bands_frozen,NL_bands_frozen_ch,"NL",en%nb)
 !
end subroutine LEVELS_frozen_nl
