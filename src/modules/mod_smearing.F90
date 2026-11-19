!
! License-Identifier: GPL
!
! Copyright (C) 2026 The Yambo Team
!
! Authors (see AUTHORS file for details): CA
!
module smearing
 !
 contains
 !
 elemental function smear_r(x ,damp, damp_type)
   use pars,       ONLY:SP,schlen
   use stderr,     ONLY:STRING_match     
   use functions,  ONLY:Fermi_fnc_derivative,Lorentzian_func,Gaussian_func
   real(SP), intent(in)          :: x, damp
   character(schlen), intent(in) :: damp_type
   !
   real(SP) :: smear_r
   !
   if(trim(damp_type)=="Lorentzian") then
     smear_r=Lorentzian_func(x ,damp)
   elseif(trim(damp_type)=="Gaussian") then
     smear_r=Gaussian_func(x, damp)  
   elseif(trim(damp_type)=="FermiDer") then
     smear_r=Fermi_fnc_derivative(x, damp)
   endif
 end function smear_r
 !
 elemental function delta_rep(W, pole, ordering, damp_type)
     use pars,       ONLY:SP,schlen
     use stderr,     ONLY:STRING_match     
     use functions,  ONLY:Lorentzian_FT,Gaussian_FT
     !
     implicit none
     ! 
     complex(SP), intent(in)       :: pole, W
     character(*), intent(in)      :: ordering
     character(schlen), intent(in) :: damp_type
     !
     complex(SP)              :: delta_rep
     ! 
     if (trim(damp_type)=="Lorentzian") then
        delta_rep=Lorentzian_FT(W, pole, ordering)
     elseif (trim(damp_type)=="Gaussian") then
        delta_rep=Gaussian_FT(W, pole, ordering)
     endif
     !   
 end function delta_rep
 !
 elemental function delta_rep_der(W, pole, ordering, damp_type)
     !
     ! Derivative of delta_rep with respect to the real frequency Re(W), at fixed damping.
     ! Lorentzian: d/dW 1/(W-pole) = -1/(W-pole)^2 ; Gaussian: gauss_pole_der.
     ! Same orderings as Lorentzian_FT / Gaussian_FT (W and conjg(W) have the same real part).
     !
     use pars,       ONLY:SP,schlen
     use functions,  ONLY:gauss_pole_der
     !
     implicit none
     ! 
     complex(SP), intent(in)       :: pole, W
     character(*), intent(in)      :: ordering
     character(schlen), intent(in) :: damp_type
     !
     complex(SP)              :: delta_rep_der
     !
     delta_rep_der=(0._SP,0._SP)
     select case(trim(ordering))
     case("T")
       delta_rep_der=pder(W-pole)-pder(conjg(W)+pole)
     case("t")
       delta_rep_der=pder(W-pole)-pder(W+pole)
     case("R")
       delta_rep_der=pder(W-pole)-pder(W+conjg(pole))
     case("r")
       delta_rep_der=pder(W-pole)
     case("Ta")
       delta_rep_der=-pder(conjg(W)+pole)
     case("Ra")
       delta_rep_der=-pder(W+conjg(pole))
     end select
     !
     contains
       !
       pure complex(SP) function pder(Z)
         complex(SP), intent(in) :: Z
         pder=(0._SP,0._SP)
         if (trim(damp_type)=="Lorentzian") pder=-1._SP/Z**2
         if (trim(damp_type)=="Gaussian")   pder=gauss_pole_der(Z)
       end function pder
       !
 end function delta_rep_der
 !
end module smearing
