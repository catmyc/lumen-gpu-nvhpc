!
! License-Identifier: GPL
!
! Copyright (C) 2026 The Yambo Team
!
! Authors (see AUTHORS file for details): CA
!
module smearing
 !
 implicit none
 !
 abstract interface
   function real_smearing(x, damp) result(res)
     use pars,  ONLY:SP
     real(SP), intent(in) :: x, damp
     real(SP)             :: res
   end function real_smearing
 end interface
 !
 procedure(real_smearing), pointer :: smear_r => null()
 !
  abstract interface
   function smear_FT(W, pole, ordering) result(res)
     use pars,  ONLY:SP
     complex(SP), intent(in) :: pole, W
     character(*)            :: ordering
     complex(SP)             :: res
   end function smear_FT
 end interface
 !
 procedure(smear_FT), pointer :: Green_F => null()

 !
end module smearing
