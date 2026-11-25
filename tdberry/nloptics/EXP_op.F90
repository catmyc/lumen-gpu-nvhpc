!
! License-Identifier: GPL
!
! Copyright (C) 2019 The Yambo Team
!
! Authors (see AUTHORS file for details): AC MG 
!
subroutine EXP_op(U,H,dT)
  use pars,           ONLY:SP,DP,cI=>cI_DP,cZERO=>cZERO_DP,cONE=>cONE_DP
  use nl_optics,      ONLY:NL_bands
  implicit none
  complex(DP), intent(out) :: U(NL_bands(1):NL_bands(2),NL_bands(1):NL_bands(2))
  complex(DP), intent(in)  :: H(NL_bands(1):NL_bands(2),NL_bands(1):NL_bands(2))
  real(DP),    intent(in)  :: dT
  !
  ! Work Space
  !
  complex(DP)  :: H_tmp(NL_bands(1):NL_bands(2),NL_bands(1):NL_bands(2))
  integer      :: i1
  !
  ! Expand U=exp(-i*dt*H) up to the fourth order
  !
  U=cZERO
  do i1=NL_bands(1),NL_bands(2)
    U(i1,i1)=cONE
  enddo
  !
  H_tmp = matmul(H,H)
  U=U-cI*dT*H+(cI*dT)**2*H_tmp/2._DP-(cI*dT)**3/6._DP* matmul(H_tmp,H)
  U=U+(cI*dT)**4/24._DP*matmul(H_tmp,H_tmp)
    !
    ! H_tmp=matmul(H_tmp,H)
    ! !
    ! U=U-(cI*dT)**5/120._DP*H_tmp
    ! !
    ! H_tmp=matmul(H_tmp,H)
    ! !
    ! U=U+(cI*dT)**6/720._DP*H_tmp
    ! !
    ! H_tmp=matmul(H_tmp,H)
    ! !
    ! U=U-(cI*dT)**7/5040._DP*H_tmp
    ! !
    ! H_tmp=matmul(H_tmp,H)
    ! !
    ! U=U+(cI*dT)**8/40320._DP*H_tmp
    ! !
    ! U_out(ib,:,:)=U(:,:)
    !
end subroutine EXP_op
