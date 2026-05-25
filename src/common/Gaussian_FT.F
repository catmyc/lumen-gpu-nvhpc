!
! License-Identifier: GPL
!
! Copyright (C) 2026 The Lumen Team
!
! Authors (see AUTHORS file for details): CA
!
function Gaussian_FT(W,pole,ordering)
 !
 ! Gaussian equivalent of the Lorentzian function
 ! 
 use pars, ONLY:SP
 !
 implicit none
 !
 complex(SP), intent(in)  :: pole,W,Gaussian_FT
 complex(SP)  :: Gaussian_FT
 character(*) :: ordering
 !              
 logical      ::ord_t_ordered,ord_true_t_or,ord_retarded_,ord_resonant_,ord_ares_tord,ord_ares_reta
 !
 ord_t_ordered= trim(ordering)=="T"      ! T-ordered
 ord_true_t_or= trim(ordering)=="t"      ! T-ordered with null damping !DALV: true time ordering for MPA
 ord_retarded_= trim(ordering)=="R"      ! Retarded 
 ord_resonant_= trim(ordering)=="r"      ! Resonant      part of the T-ordered/Retarded
 ord_ares_tord= trim(ordering)=="Ta"     ! Anti-resonant part of the T-ordered
 ord_ares_reta= trim(ordering)=="Ra"     ! Anti-resonant part of the Retarded
 !
 ! Initialize output
 Gaussian_FT = 0._SP
 !
 !                  RESONANT                            ANTIRESONANT
 !
 if ( ord_t_ordered ) Gaussian_FT =  gauss_pole(W - pole) - gauss_pole(conjg(W) + pole)
 if ( ord_true_t_or ) Gaussian_FT =  gauss_pole(W - pole) - gauss_pole(W + pole)
 if ( ord_retarded_ ) Gaussian_FT =  gauss_pole(W - pole) - gauss_pole(W + conjg(pole))
 if ( ord_resonant_ ) Gaussian_FT =  gauss_pole(W - pole)
 if ( ord_ares_tord ) Gaussian_FT =                       - gauss_pole(conjg(W) + pole)
 if ( ord_ares_reta ) Gaussian_FT =                       - gauss_pole(W + conjg(pole))
 !
contains

  !> Maps the bare Lorentzian pole 1/Z to its Kramers-Kronig compliant Gaussian equivalent
  pure function gauss_pole(Z) result(res)
    use pars,	ONLY:SQRT_PI	
    complex(SP), intent(in) :: Z
    complex(SP)             :: res
    real(SP)                :: X, Y, X_over_Y
    real(SP), parameter     :: EPS = 1.0E-12_SP

    X = real(Z, kind=SP)
    Y = aimag(Z)

    if (abs(Y) < EPS) then
        ! Limit of zero broadening -> Principal value 1/X
        res = cmplx(1._SP / X, 0._SP, kind=SP)
    else
        X_over_Y = X / Y
        
        ! The imaginary part provides the pure Gaussian absorption/smearing.
        ! The real part uses Dawson's integral to preserve causality (Kramers-Kronig).
        res = cmplx( 2._SP / Y * dawson(X_over_Y), &
                    -SQRT_PI / Y * exp(-X_over_Y**2), kind=SP)
    end if
  end function gauss_pole

  !> High-precision approximation for Dawson's Integral F(x)
  pure function dawson(x) result(f)
    real(SP), intent(in) :: x
    real(SP)             :: f
    real(SP)             :: abs_x, x2

    abs_x = abs(x)
    x2 = x*x

    if (abs_x <= 2.5_SP) then
        ! Polynomial approximation for the core peak
        f = x * (1.0_SP + x2 * (-0.4_SP + x2 * (0.112_SP + x2 * (-0.024444444444444444_SP &
            + x2 * (0.004419047619047619_SP - x2 * 0.000673015873015873_SP)))))
    else
        ! Asymptotic limit for the tails. Notice how the limit 1/(2x) beautifully 
        ! recovers the 1/w dispersive decay of the original Lorentzian.
        f = sign(1.0_SP, x) * (0.5_SP / abs_x + 0.25_SP / (abs_x * x2) &
            + 0.75_SP / (abs_x * x2 * x2) + 3.75_SP / (abs_x * x2 * x2 * x2))
    end if
  end function dawson

end function Gaussian_FT ! Gaussian equivalent of the Lorentzian one
