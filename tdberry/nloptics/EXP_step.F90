!
! License-Identifier: GPL
!
! Copyright (C) 2019 The Yambo Team
!
! Authors (see AUTHORS file for details): AC MG 
!
subroutine EXP_step(K_out,V_in,H_in,I_in,nbf,dT)
  use pars,           ONLY:SP,DP,cZERO=>cZERO_DP
  use nl_optics,      ONLY:NL_bands
  implicit none
  integer,     intent(in)  :: nbf
  complex(DP), intent(in)  :: V_in(NL_bands(2),nbf)
  complex(DP), intent(out) :: K_out(NL_bands(2),nbf)
  complex(DP), intent(in)  :: H_in(NL_bands(1):NL_bands(2),NL_bands(1):NL_bands(2))
  complex(DP), intent(in)  :: I_in(NL_bands(1):NL_bands(2),NL_bands(1):NL_bands(2))
  real(DP),    intent(in)  :: dT
  !
  ! Work Space
  !
  complex(DP)  :: U(NL_bands(1):NL_bands(2),NL_bands(1):NL_bands(2))
  complex(DP)  :: H(NL_bands(1):NL_bands(2),NL_bands(1):NL_bands(2))
  !
  ! H and U=exp(-i*dt*H) are band-independent: compute once, then
  ! apply to all bands at once via a single matrix-matrix multiply (ZGEMM).
  !
  H=H_in+I_in
  !
  call EXP_op(U,H,dT)
  !
  K_out(NL_bands(1):,1:nbf)=matmul(U,V_in(NL_bands(1):,1:nbf))-V_in(NL_bands(1):,1:nbf)
  !
  if(NL_bands(1)/=1) K_out(:NL_bands(1)-1,:)=cZERO
  !
end subroutine
