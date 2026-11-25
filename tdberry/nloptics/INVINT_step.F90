!
! License-Identifier: GPL
!
! Copyright (C) 2019 The Yambo Team
!
! Authors (see AUTHORS file for details): AC MG 
!
subroutine INVINT_step(V_out,V_in,H_in,I_in,nbf,dT)
  !

  use pars,           ONLY:SP,DP,cI=>cI_DP,cZERO=>cZERO_DP,cONE=>cONE_DP
  use nl_optics,      ONLY:NL_bands,NL_nbands
  use openmp,         ONLY:OPENMP_update,master_thread
  !
  implicit none
  !
  integer,     intent(in)  :: nbf
  complex(DP), intent(in)  :: V_in(NL_bands(2),nbf)
  complex(DP), intent(out) :: V_out(NL_bands(2),nbf)
  complex(DP), intent(in)  :: H_in(NL_bands(1):NL_bands(2),NL_bands(1):NL_bands(2))
  complex(DP), intent(in)  :: I_in(NL_bands(1):NL_bands(2),NL_bands(1):NL_bands(2))
  real(DP),    intent(in)  :: dT
  !
  ! Workspace
  !
  complex(DP)   :: Hp(NL_bands(1):NL_bands(2),NL_bands(1):NL_bands(2))
  complex(DP)   :: Hm(NL_bands(1):NL_bands(2),NL_bands(1):NL_bands(2))
  complex(DP)   :: M(NL_bands(1):NL_bands(2),NL_bands(1):NL_bands(2))
  complex(DP)   :: tmp_det
  integer       :: i1
  logical       :: l_use_inv,l_use_lin
  !
  l_use_inv=.false.
  l_use_lin=.true.
  !
  ! Hp = I + i*dt/2*H and Hm = I - i*dt/2*H are band-independent:
  ! build and solve once to get the propagator M = Hp^{-1}*Hm, then
  ! apply to all bands at once via a single matrix-matrix multiply (ZGEMM).
  !
  Hp=cZERO
  forall (i1=NL_bands(1):NL_bands(2)) Hp(i1,i1)=cONE
  Hm=Hp
  !
  Hm=Hm-cI*dT/2._DP*(H_in+I_in)
  Hp=Hp+cI*dT/2._DP*(H_in+I_in)
  !
  if (l_use_inv) then
    !
    call SERIAL_inversion_DP(NL_nbands,Hp,tmp_det,.false.)
    M=matmul(Hm,Hp)
    !
  else if (l_use_lin) then
    !
    ! SERIAL_lin_system solves Hp*X=Hm and overwrites Hm with X=Hp^{-1}*Hm
    !
    call SERIAL_lin_system_DP(NL_nbands,NL_nbands,Hp,Hm)
    M=Hm
    !
  endif
  !
  ! Apply propagator M to all bands at once
  !
  V_out(NL_bands(1):,1:nbf)=matmul(M,V_in(NL_bands(1):,1:nbf))
  !
  if(NL_bands(1)/=1) V_out(:NL_bands(1)-1,1:nbf)=V_in(:NL_bands(1)-1,1:nbf)
  !
  call OPENMP_update(master_thread)
  !
end subroutine INVINT_step
