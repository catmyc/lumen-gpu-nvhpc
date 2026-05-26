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
   function delta_approx_type(W, pole, ordering) result(res)
     use pars,  ONLY:SP
     complex(SP), intent(in)  :: pole, W
     character(*), intent(in) :: ordering
     complex(SP)              :: res
   end function delta_approx_type
 end interface
 !
 procedure(delta_approx_type), pointer :: delta_rep => null()

 !
end module smearing
