!
! License-Identifier: GPL
!
! Copyright (C) 2016 The Yambo Team
!
! Authors (see AUTHORS file for details): MG
!
!> JGM macroscopic xc field and microscopic xc potential in double precision.
!> In the mixed-precision tdberry the density is rho_0+delta_rho (DP): the micro->macro
!> term is built from rho(G) of the full density and E_xc_0 (equilibrium) is subtracted,
!> so in single precision the induced part (delta_rho/rho ~ 1E-6) would be lost.
subroutine EXC_macroscopic_JGM(en,Pmac,rho,Exc,V_xc)
 !
 use pars,          ONLY: SP,DP,pi_DP,cI_DP,cZERO_DP
 use R_lattice,     ONLY: bare_qpg, g_vec
 use D_lattice,     ONLY: DL_vol, alat
 use fft_m,         ONLY: fft_size,fft_dim,fft_g_table
 use nl_optics,     ONLY: NL_LRC_alpha
 use electrons,     ONLY: levels
#if defined _FFTW
 use fft_m,         ONLY:fftw_plan
#endif
 use wave_func,     ONLY: wf_ng
 !
 implicit none
 real(DP),intent(in)     :: rho(fft_size)
 real(DP),intent(out)    :: V_xc(fft_size)
 complex(DP),intent(in)  :: Pmac(3)
 complex(DP),intent(out) :: Exc(3)
 type(levels),intent(in) ::en
 !
 ! Work Space
 !
 complex(DP) :: rhog(fft_size),alpha(fft_size),Vxc_tmp(fft_size)
 complex(DP) :: E_g(3)
 real(DP)    :: alpha_0,G_cart(3),vol,Egap,fft_size_DP
 integer     :: ir, ig
 !
 vol        =real(DL_vol,DP)
 Egap       =real(en%E_ind_gap(1),DP)
 fft_size_DP=real(fft_size,DP)
 !
 ! Calculate alpha from the JGM in DL
 !
!$omp parallel do default(shared), private(ir)
 do ir = 1,fft_size
   alpha(ir)=  Alpha_JGM_R(rho(ir),Egap)
 end do
!$omp end parallel do
 !
 ! FT the alpha:
 !
#if defined _FFTW
 call dfftw_destroy_plan(fftw_plan)
 fftw_plan = 0
 call fft_3d(alpha,fft_dim,-1,fftw_plan)
#else
 call fft_3d(alpha,fft_dim,-1)
#endif
 !
 alpha_0      = real(alpha(fft_g_table(1,1)),DP)/fft_size_DP
 NL_LRC_alpha = real(alpha_0,SP)
 !
 ! First contribution to macroscopic Exc proportional to Macroscopic Polarization through
 !
 Exc = alpha_0*Pmac !note that alpha is not changing very much (possible solution-> alpha at n_0 + FT once
 !
 ! Second contribution prop to microscopic longitudinal polarization:
 ! from div p = -n => p(G) = -iG.n(G)/|G|^2. Need FT of density
 !
 rhog        = rho
#if defined _FFTW
 call dfftw_destroy_plan(fftw_plan)
 fftw_plan = 0
 call fft_3d(rhog,fft_dim,-1,fftw_plan)
#else
 call fft_3d(rhog,fft_dim,-1)
#endif
 !
 ! Contribution Micro->Macro
 !
 do ig = 2,wf_ng
   G_cart(:)=real(g_vec(ig,:),DP)*2._DP*pi_DP/real(alat(:),DP)
   Exc(:) = Exc(:)-cI_DP*alpha(fft_g_table(ig,1))/fft_size_DP*G_cart(:) &
        &            *rhog(fft_g_table(ig,1))/vol/real(bare_qpg(1,ig),DP)**2/2._DP
 end do
 !
 ! Contribution Macro->Micro
 !
 ! The microscopic potential is related
 ! to the microscopic electric field  E_mic = - grad V
 ! Therefore V(g) = i E_g G /|G^2|
 !
 Vxc_tmp=cZERO_DP
!$omp parallel do default(shared), private(ig,E_g,G_cart)
 do ig = 2,wf_ng
   ! Macro->Micro
   G_cart(:)=real(g_vec(ig,:),DP)*2._DP*pi_DP/real(alat(:),DP)
   E_g(:)=conjg(alpha(fft_g_table(ig,1)))/fft_size_DP*Pmac(:)/2._DP
   Vxc_tmp(fft_g_table(ig,1)) = -cI_DP*sum(E_g(:)*G_cart(:))/real(bare_qpg(1,ig),DP)**2
 enddo
!$omp end parallel do
 !
#if defined _FFTW
 call dfftw_destroy_plan(fftw_plan)
 fftw_plan = 0
 call fft_3d(Vxc_tmp,fft_dim,1,fftw_plan)
#else
 call fft_3d(Vxc_tmp,fft_dim,1)
#endif
 !
 V_xc(:)=real(Vxc_tmp,DP)
 !
contains
  !
  real(DP) function Alpha_JGM_R(density_r,Egap)
    !
    real(DP) :: density_r,Egap
    real(DP) :: B, Bgap, Rs, n
    !
    n = density_r/vol*fft_size_DP
    Rs = (3._DP/4._DP/pi_DP/n)**(1._DP/3._DP)
    B = B_QMC(Rs)
    Bgap = (B + Egap)/(1._DP + Egap)
    Alpha_JGM_R =4._DP*pi_DP*Bgap*(1._DP - exp(-Egap**2/(4._DP*pi_DP*n*Bgap)))
    !
  end function Alpha_JGM_R
  !
  real(DP) function B_QMC(Rs)
    !
    ! PRL 75, 689
    !
    real(DP),parameter:: a1=2.15_DP,a2=0.435_DP,b1=1.57_DP,b2=0.409_DP
    real(DP):: Rs, x
    x = sqrt(Rs)
    B_QMC = (1._DP + a1*x + a2*x**3)/(3._DP + b1*x + b2*x**3)
  end function B_QMC
  !
end subroutine EXC_macroscopic_JGM
