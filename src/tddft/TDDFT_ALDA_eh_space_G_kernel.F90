!
! License-Identifier: GPL
!
! Copyright (C) 2015 The Yambo Team
!
! Authors (see AUTHORS file for details): DS
!
! headers
!
#include<dev_defs.h>
!
!
function TDDFT_ALDA_eh_space_G_kernel(BS_n_g_fxc, BS_T_grp_ip, i_Tp, BS_T_grp_ik, i_Tk) result(H_x)
 !
 ! It calculates the F_xc matrix elements from the product O_L(k)*O_R(p)
 !
 use pars,           ONLY:SP,pi,cZERO,rZERO
 use FFT_m,          ONLY:fft_size
 use BS,             ONLY:BS_T_group
 use wrapper_omp,    ONLY:Vstar_dot_V_omp
 use electrons,      ONLY:n_spinor,spin_occ
 !
 implicit none
 !
 integer,                  intent(in) :: BS_n_g_fxc,i_Tp,i_Tk
 type(BS_T_group), target, intent(in) :: BS_T_grp_ip,BS_T_grp_ik
 !
 complex(SP) :: H_x
 !
 integer     :: i_sp_xc,o_sp_xc,i_sp_c,i_sp_v
#ifdef _GPU
 complex(SP), pointer DEV_ATTR :: O_L_p(:,:,:,:)
 complex(SP), pointer DEV_ATTR :: O_R_p(:,:,:,:)
 integer     :: ig,iL1,iL2,iR1,iR2
 real(SP)    :: H_x_r,H_x_i
#endif
 !
 i_sp_c=BS_T_grp_ik%table(i_Tk,4)
 i_sp_v=BS_T_grp_ik%table(i_Tk,5)
 !
#ifdef _GPU
 !
 O_L_p => DEV_VAR(BS_T_grp_ik%O_tddft_L)
 O_R_p => DEV_VAR(BS_T_grp_ip%O_tddft_R)
 !
 H_x_r=rZERO
 H_x_i=rZERO
 !
 do i_sp_xc=1,n_spinor
   do o_sp_xc=1,n_spinor
     !
     ! n_spinor==1: O_tddft_L(:,:,1,1) with O_tddft_R(:,:,i_sp_c,i_sp_v)
     ! n_spinor==2: spinorial components of L and R are matched
     iL1=i_sp_xc ; iL2=o_sp_xc
     iR1=i_sp_xc ; iR2=o_sp_xc
     if (n_spinor==1) then
       iR1=i_sp_c ; iR2=i_sp_v
     endif
     !
     !DEV_ACC_DEBUG data present(O_L_p,O_R_p)
     !DEV_ACC parallel loop private(ig,H_x) reduction(+:H_x_r,H_x_i)
     !DEV_CUF kernel do(1) <<<*,*>>>
     !DEV_OMPGPU target map(present,alloc:O_L_p,O_R_p)
     !DEV_OMPGPU teams loop private(ig,H_x) reduction(+:H_x_r,H_x_i)
     do ig = 1, BS_n_g_fxc
       H_x=conjg(O_L_p(ig,i_Tk,iL1,iL2))*O_R_p(ig,i_Tp,iR1,iR2)
       H_x_r=H_x_r+real(H_x,SP)
       H_x_i=H_x_i+aimag(H_x)
     enddo
     !DEV_OMPGPU end target
     !DEV_ACC_DEBUG end data
     !
   enddo
 enddo
 !
 H_x=cmplx(H_x_r,H_x_i,kind=SP)
 !
#else
 !
 if (n_spinor==1) then
   H_x=Vstar_dot_V_omp(BS_n_g_fxc,BS_T_grp_ik%O_tddft_L(:,i_Tk,  1   ,  1   ),&
   &                              BS_T_grp_ip%O_tddft_R(:,i_Tp,i_sp_c,i_sp_v) )
 else if (n_spinor==2) then
   H_x=cZERO
   do i_sp_xc=1,n_spinor
     do o_sp_xc=1,n_spinor
       H_x=H_x+Vstar_dot_V_omp(BS_n_g_fxc,BS_T_grp_ik%O_tddft_L(:,i_Tk,i_sp_xc,o_sp_xc),&
       &                                  BS_T_grp_ip%O_tddft_R(:,i_Tp,i_sp_xc,o_sp_xc) )
     enddo
   enddo
 endif
 !
#endif
 !
 ! tddft_alda_r_space should be mutiplied by X, it is mutiplied by Co in K
 ! X  =      spin_occ/DL_vol/Nq 
 ! Co = 4*pi*spin_occ/DL_vol/Nq
 ! --> X/Co = 1/4/pi
 !
 H_x=H_x/4._SP/pi
 !
end function TDDFT_ALDA_eh_space_G_kernel
!
!
!
!
function TDDFT_ALDA_eh_space_G_kernel_coupling(BS_n_g_fxc, BS_T_grp_ip, i_Tp, BS_T_grp_ik, i_Tk) result(H_x)
 !
 ! This is used only at q=0
 !
 ! It calculates the F_xc matrix elements from the product O_L(k)*Coupling(O_R(p))
 !
 ! The Coupling(O) operation uses the relation O_{cvk}(G)=O*_{vck}(-G)
 !
 use pars,           ONLY:SP,pi,cZERO,rZERO
 use FFT_m,          ONLY:fft_size
 use R_lattice,      ONLY:minus_G,DEV_VAR(minus_G)
 use BS,             ONLY:BS_T_group
 use wrapper_omp,    ONLY:V_dot_V_omp
 use electrons,      ONLY:n_spinor,spin_occ
 !
 implicit none
 !
 integer,                  intent(in) :: BS_n_g_fxc,i_Tp,i_Tk
 type(BS_T_group), target, intent(in) :: BS_T_grp_ip,BS_T_grp_ik
 !
 complex(SP) :: H_x
 !
 integer     :: i_sp_xc,o_sp_xc,i_sp_c,i_sp_v
#ifdef _GPU
 complex(SP), pointer DEV_ATTR :: O_L_p(:,:,:,:)
 complex(SP), pointer DEV_ATTR :: O_R_p(:,:,:,:)
 integer     :: ig,iL1,iL2,iR1,iR2
 real(SP)    :: H_x_r,H_x_i
#endif
 !
 i_sp_c=BS_T_grp_ik%table(i_Tk,4)
 i_sp_v=BS_T_grp_ik%table(i_Tk,5)
 !
#ifdef _GPU
 !
 O_L_p => DEV_VAR(BS_T_grp_ik%O_tddft_L)
 O_R_p => DEV_VAR(BS_T_grp_ip%O_tddft_R)
 !
 H_x_r=rZERO
 H_x_i=rZERO
 !
 do i_sp_xc=1,n_spinor
   do o_sp_xc=1,n_spinor
     !
     iL1=i_sp_xc ; iL2=o_sp_xc
     iR1=i_sp_xc ; iR2=o_sp_xc
     if (n_spinor==1) then
       iR1=i_sp_c ; iR2=i_sp_v
     endif
     !
     !DEV_ACC_DEBUG data present(O_L_p,O_R_p,minus_G)
     !DEV_ACC parallel loop private(ig,H_x) reduction(+:H_x_r,H_x_i)
     !DEV_CUF kernel do(1) <<<*,*>>>
     !DEV_OMPGPU target map(present,alloc:O_L_p,O_R_p,minus_G)
     !DEV_OMPGPU teams loop private(ig,H_x) reduction(+:H_x_r,H_x_i)
     do ig = 1, BS_n_g_fxc
       H_x=O_L_p(DEV_VAR(minus_G)(ig),i_Tk,iL1,iL2)*O_R_p(ig,i_Tp,iR1,iR2)
       H_x_r=H_x_r+real(H_x,SP)
       H_x_i=H_x_i+aimag(H_x)
     enddo
     !DEV_OMPGPU end target
     !DEV_ACC_DEBUG end data
     !
   enddo
 enddo
 !
 H_x=cmplx(H_x_r,H_x_i,kind=SP)
 !
#else
 !
 if (n_spinor==1) then
   H_x=V_dot_V_omp(BS_n_g_fxc,BS_T_grp_ik%O_tddft_L(minus_G(:BS_n_g_fxc),i_Tk,  1   ,  1   ),&
   &                              BS_T_grp_ip%O_tddft_R(:,i_Tp,i_sp_c,i_sp_v) )
 else if (n_spinor==2) then
   H_x=cZERO
   do i_sp_xc=1,n_spinor
     do o_sp_xc=1,n_spinor
       H_x=H_x+V_dot_V_omp(BS_n_g_fxc,BS_T_grp_ik%O_tddft_L(minus_G(:BS_n_g_fxc),i_Tk,i_sp_xc,o_sp_xc),&
       &                                  BS_T_grp_ip%O_tddft_R(:,i_Tp,i_sp_xc,o_sp_xc) )
     enddo
   enddo
 endif
 !
#endif
 !
 ! tddft_alda_r_space should be mutiplied by X, it is mutiplied by Co in K
 ! X  =      spin_occ/DL_vol/Nq 
 ! Co = 4*pi*spin_occ/DL_vol/Nq
 ! --> X/Co = 1/4/pi
 !
 ! Compared to the implementation of the exchange, there is a conjg operation.
 ! This is due to the use of ik "on the left", and ip "on the right", which gives a conjg
 H_x=conjg(H_x)/4._SP/pi
 !
end function TDDFT_ALDA_eh_space_G_kernel_coupling
