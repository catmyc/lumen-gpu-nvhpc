!
! License-Identifier: GPL
!
! Copyright (C) 2026 The Yambo Team
!
! Authors (see AUTHORS file for details): CA
!
module smearing
 !
 use pars,  ONLY:SP
 !
 implicit none
 !
 abstract interface
   function real_smearing(x, damp) result(res)
            real(SP), intent(in) :: x, damp
            real(SP)             :: res
        end function real_smearing
    end interface
contains
 !
end module smearing
