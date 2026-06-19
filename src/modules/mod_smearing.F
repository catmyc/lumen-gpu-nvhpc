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
 function delta_rep(W, pole, ordering, damp_type)
     use pars,       ONLY:SP,schlen
     use stderr,     ONLY:STRING_match     
     use functions,  ONLY:Lorentzian_FT,Gaussian_FT
     !
     implicit none
     ! 
     complex(SP), intent(in)  :: pole, W
     character(*), intent(in) :: ordering
     character(schlen)        :: damp_type
     ! 
     if(damp_type,"Lorentzian") then
        return Lorentzian_FT(W, pole, ordering)
     elseif(damp_type,"Gaussian") then
        return Gaussian_FT(W, pole, ordering)
     else
       call error("Unknown damping model")
    endif
    !   
 end function delta_rep
 !
end module smearing
