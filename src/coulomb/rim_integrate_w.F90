!
! License-Identifier: GPL
!        Copyright (C) 2000-2022 the YAMBO team
!              http://www.yambo-code.org
!
! Copyright (C) 2006 The Yambo Team
!
! Authors (see AUTHORS file for details): AM AG GS AF NS
!
! This work has been developed by Giacomo Sesti et al.
! Please cite this work arXiv:2508.06930:https://arxiv.org/abs/2508.06930
!
! AF: This file needs cleanup
!     - proper indentation
!     - explicit handling of precision (e.g. 2.0_SP instead of 2.0)
!     - too long, splitting ??
!
! headers
!
#include<dev_defs.h>
#include<y_memory.h>
!
!> @brief Random Integration Method (RIM) average of the screened interaction W around \(\mathbf{q}=0\) (RIM-W)
!!
!! For each q-point `iq` and frequency of `Xw` the screened interaction \(W_{GG'}(\mathbf{q},\omega)\) is averaged over the
!! cell of the q-grid centred on \(\mathbf{q}\), by a Monte Carlo sum over the `RIM_n_rand_pts` random points `qr`
!! \(\mathbf{q}'\) (generated in `rim`). The result is stored in `RIM_W(iw,iq,G,G')`.
!! The method is the W-av scheme of G. Sesti et al ([arXiv:2508.06930](https://arxiv.org/abs/2508.06930)), see also
!! the equations quoted below from NPJ Comput. Mater. 9, 44 (2023) (slab truncation).
!!
!! The function \(f_{GG'}(\mathbf{q},\omega)\), computed on the q-grid, is interpolated in the cell by a Taylor expansion
!! around the cell centre with coefficients `f_coeff`
!! \[ f_{GG'}(\mathbf{q}+\mathbf{q}') \simeq f_{GG'}(\mathbf{q})+\bar f_{GG'}(\mathbf{q})\cdot\mathbf{q}'+\mathbf{q}'\cdot\bar{\bar f}_{GG'}(\mathbf{q})\cdot\mathbf{q}' + \dots \]
!! (Sesti et al, Eq. 12). In the code the polynomial is cubic and has 20 coefficients:
!! `f_coeff(1)` is the constant term, `2:4` the linear, `5:10` the quadratic and `11:20` the cubic terms.
!! The accumulated quantity is
!! \[ \frac{8\,\Omega_{uc}}{N_{out}(2\pi)^4}\sum_{\mathbf{q}'}\frac{v_G(\mathbf{q}+\mathbf{q}')\,f_{GG'}\,v_{G'}(\mathbf{q}+\mathbf{q}')}{1-\sqrt{v_G(\mathbf{q}+\mathbf{q}')}\,f_{GG'}\sqrt{v_{G'}(\mathbf{q}+\mathbf{q}')}} \]
!! where `vslab` stores \(\sqrt{v_G}\). \(v_G\) is the bare Coulomb potential \(4\pi/|\mathbf{q}+\mathbf{G}|^2\),
!! or its slab truncated version \(4\pi\left[1-e^{-q_\parallel L}\cos(q_z L)\right]/|\mathbf{q}+\mathbf{G}|^2\)
!! with \(L=\)`alat(idir(1))/2` when `cut_is_slab` (eq. 7 of NPJ Comput. Mater. 9, 44 (2023)).
!!
!! The routine is organized in three parts:
!!
!! 1. Body (all \(\mathbf{q}\) points): the \(G,G'\) blocks are integrated with the full polynomial; if `RIM_W_is_diagonal`
!!    only \(G=G'\) is computed. The loop on the random points can be offloaded to GPU.
!! 2. Head (\(G=G'=0\)) for `iq==1` only. The \(\mathbf{q}'\to 0\) singularity of \(v\) is integrated analytically
!!    with the regularization `q0_def_norm`; the model for \(f\) depends on `rimw_type`:
!!    `semiconductor`, `Dirac` or `metal`. The static (`iw==1`) and finite frequency cases are treated separately.
!!    `RIM_id_epsm1_reference` selects whether the isotropic result or the one weighted
!!    with the anisotropy `em1_anis` is stored; the latter is accumulated in the static case (`iw==1`) only.
!! 3. Wings (\(G=0,G'\ne 0\) and \(G\ne 0,G'=0\)) for `iq==1` only. Both wings are computed (`s1`,`s2` select the
!!    element); for `metal` the \(\mathbf{q}'\to 0\) limit is treated separately, using the non-analytic behaviour of \(f\) along the
!!    directions of the q-grid basis (`q_grid_b_iku`).
!!
!! **Note:** The file needs a cleanup, see the comment at the top. Quantities named `rlu` are in reduced (lattice) units,
!! quantities named `iku` in internal Cartesian units (\(2\pi/\)`alat`).
subroutine rim_integrate_w(iq,qr,qr_d,N_out,em1_anis,Xw)
 !
 use pars,          ONLY:SP,DP,pi,zero_dfl
 use com,           ONLY:msg
 use vec_operate,   ONLY:c2a,iku_v_norm
 use R_lattice,     ONLY:g_vec,RIM_n_rand_pts,k_grid_b,k_grid_uc_vol,q0_def_norm,&
&                        RIM_W_ng,q_pt,RIM_W_is_diagonal,idir,RIM_W,RIM_W_d,eps_env,&
&                        aux_RIM_W,f_coeff,DEV_VAR(f_coeff),cut_is_slab,RIM_id_epsm1_reference,rimw_type
 use D_lattice,     ONLY:alat
 use frequency,     ONLY:w_samp
 use gpu_m,         ONLY:have_gpu
 use devxlib,       ONLY:devxlib_memcpy_d2h,devxlib_memcpy_h2d
 use y_memory_alloc
 !
 implicit none
 !
 integer      :: iq
   !! Index of the q-point
 integer      :: N_out
   !! Total number of random points generated in `rim` (inside and outside the cell), used for the normalization
 real(SP)     :: em1_anis(3)
   !! Anisotropy of \(\epsilon^{-1}-1\) along the three directions (set to zero if `RIM_id_epsm1_reference==0`)
 real(SP)     :: qtmp(3),qr_rlu(3)
 real(SP)     :: qr(3,RIM_n_rand_pts)
   !! Random points in the cell of the q-grid around \(\mathbf{q}=0\), in internal Cartesian units; for slabs the out-of-plane component is zero
 real(SP) DEV_ATTR :: qr_d(3,RIM_n_rand_pts)
   !! Copy of `qr` on the device
 real(SP)     :: v1(3),q_grid_b_rlu(3,3),q_grid_b_iku(3,3)
 type(w_samp) :: Xw
   !! Frequency sampling, `Xw%n_freqs` frequencies are computed
 !
 ! Work Space
 !
 integer    :: i1,i1min,i2,i3,iw,j,s1,s2
 real(DP), allocatable :: vslab(:,:)
   !! \(\sqrt{v_G(\mathbf{q}+\mathbf{q}')}\) for each random point and \(G\). In the head and wings column 1 is reused for the \(G=0\) component
 real(DP), allocatable DEV_ATTR :: vslab_d(:,:)
 real(DP)   :: r1,rfac
 complex(DP):: RIM_acc,RIM_acc_anis,func
 real(SP)   :: slab_vz1,slab_vplane1,lcut,pre_factor,anis_fact,vslab2
 logical    :: l_anis
   !! .true. if the anisotropic head RIM_acc_anis has been accumulated for the current frequency
 !
 ! define pointers to enable CUF kernels
 ! when compiling using CUDA-Fortran
 !
 complex(DP), pointer DEV_ATTR :: f_coeff_p(:,:,:,:,:)
 !
 ! AF: f_coeff_p needs to be present on GPU memory
 f_coeff_p => DEV_VAR(f_coeff)
 !
 call msg("r","start rimw integration")
 call msg("r", trim(rimw_type))
 !
 rfac=8._SP*k_grid_uc_vol/real(N_out)/(2._SP*pi)**4
 !
 if (cut_is_slab) then
   lcut=alat(idir(1))/2._SP
 ! else
 !  call error('RIM-W without cutoff slab has not been implemented')
 end if
 !
 !Load  q_grid_b
 do j=1,3
   v1 = k_grid_b(j,:)
   call c2a(v_in=v1,mode='kc2a')
   !
   if ((abs(v1(2))<zero_dfl).and.(abs(v1(3))<zero_dfl)) then
     !
     q_grid_b_rlu(:,1) = abs(v1)
     !
   elseif((abs(v1(1))< zero_dfl).and.(abs(v1(3))< zero_dfl)) then
     !
     q_grid_b_rlu(:,2) = abs(v1)
     !
   elseif((abs(v1(1))< zero_dfl).and.(abs(v1(2))< zero_dfl)) then
     !
     q_grid_b_rlu(:,3) = abs(v1)
     !
   else
     call error('Error in loading q_min')
   endif
   !
 enddo
 !
 ! Rounding noise (e.g. 1.E-9) in the components that must vanish is removed: below
 ! q_grid_b_rlu is tested for exact zeros and results would depend on compiler/flags
 where (abs(q_grid_b_rlu)<zero_dfl) q_grid_b_rlu=0._SP
 !
 ! get q_grid_b in iku
 do j=1,3
   call c2a(v_in=q_grid_b_rlu(:,j),v_out=q_grid_b_iku(:,j),mode='ka2i')
 enddo
 !
 ! Evaluate V (we take into account whether truncation applied or not)
 !
 ! For q==0 (iq==1) the G=0 row and column (head and wings) are computed separately below
 i1min=1
 if (iq==1) i1min=2
 YAMBO_ALLOC(vslab,(RIM_n_rand_pts,RIM_W_ng))
 !
 if (have_gpu) then
  !
  YAMBO_ALLOC_GPU(DEV_VAR(vslab),(RIM_n_rand_pts,RIM_W_ng))
  !
 endif
 !
 !
 ! empty i1 range (RIM_W_ng<i1min) must not enter a collapse(2) loop (SIGFPE with nvfortran)
 if (RIM_W_ng>=i1min) then
 !
 !$omp parallel do default(shared), private(i1,i2,slab_vz1,slab_vplane1,pre_factor), &
 !$omp &           collapse(2)
 !
 do i1=i1min,RIM_W_ng
   !
   do i2=1,RIM_n_rand_pts
     !
     if (cut_is_slab) then
       !
       ! System 2D, prefactor of slab truncation
       !
       !r1=iku_v_norm(qpGr+q_sampl)*iku_v_norm(qpGc+q_sampl)
       !kz
       slab_vz1=(qr(idir(1),i2)+q_pt(iq,idir(1))+g_vec(i1,idir(1)))*2._SP*pi/alat(idir(1))
       !kxy
       slab_vplane1=sqrt(((qr(idir(2),i2)+q_pt(iq,idir(2))+g_vec(i1,idir(2)))*2._SP*pi/ &
&                         alat(idir(2)))**2 + ((qr(idir(3),i2)+q_pt(iq,idir(3))      &
&                        +g_vec(i1,idir(3)))*2._SP*pi/alat(idir(3)))**2)
       !
       if (slab_vplane1 < q0_def_norm) slab_vplane1 = q0_def_norm
       pre_factor = 1.-exp(-slab_vplane1*lcut)*cos(slab_vz1*lcut)
       !        
       ! This is the sqrt of eq. 7 in NPJ Mat 9, 44 (2023) 
       ! Accordingly here vslab=sqrt[v_G(q+q')]
       vslab(i2,i1) =sqrt(4._SP*pi*pre_factor/(slab_vplane1**2+slab_vz1**2))
       !
     else 
       !
       ! System 3D, standard bare coulomb
       !
       pre_factor=1._SP
       !
       slab_vplane1=sqrt(((qr(1,i2)+q_pt(iq,1)+g_vec(i1,1))*2._SP*pi/alat(1))**2 + &
&                        ((qr(2,i2)+q_pt(iq,2)+g_vec(i1,2))*2._SP*pi/alat(2))**2 + &
&                        ((qr(3,i2)+q_pt(iq,3)+g_vec(i1,3))*2._SP*pi/alat(3))**2)
       !
       vslab(i2,i1) = sqrt(4._SP*pi*pre_factor/slab_vplane1**2)
       !
     end if
   enddo
   !
 enddo
 !$omp end parallel do
 !
 endif
 !
 ! Here I rescale vslab by a constant dielectric function due to the environment.
 ! A similar rescaling is also done in col_driver for bare_qpg and RIM_qpg
 ! The final goal is to resale RIM_W. However, since RIM_W
 ! is not linear in q+G, I need to rescale vslab
 !
 !vslab=vslab/sqrt(eps_env)
 !
 if (have_gpu) call devxlib_memcpy_h2d(DEV_VAR(vslab),vslab)
 !
 if (RIM_W_is_diagonal) then
   !
   ! Diagonal case: only G=G' is computed, single loop on G
   !
   aux_RIM_W=cmplx(0._DP,0._DP,KIND=SP)
   !
   do iw=1,Xw%n_freqs
     !
     !DEV_OMP parallel do default(shared), private(i1,i3,func,RIM_acc)
     !
     do i1=i1min,RIM_W_ng
       !
       RIM_acc=0.0_DP
       !
       !DEV_CUF kernel do(1) <<<*,*>>>
       do i3=1,RIM_n_rand_pts
         !
         func = f_coeff_p(1,i1,i1,iq,iw)                                                                 &
&             + DEV_VAR(qr)(1,i3)*(f_coeff_p(2,i1,i1,iq,iw)+DEV_VAR(qr)(1,i3)*f_coeff_p(5,i1,i1,iq,iw)   &
&             + 2._DP*DEV_VAR(qr)(2,i3)*f_coeff_p(6,i1,i1,iq,iw))                                        &
&             + DEV_VAR(qr)(2,i3)*(f_coeff_p(3,i1,i1,iq,iw)+DEV_VAR(qr)(2,i3)*f_coeff_p(8,i1,i1,iq,iw)   &
&             + 2._DP*DEV_VAR(qr)(3,i3)*f_coeff_p(9,i1,i1,iq,iw))                                        &
&             + DEV_VAR(qr)(3,i3)*(f_coeff_p(4,i1,i1,iq,iw)+DEV_VAR(qr)(3,i3)*f_coeff_p(10,i1,i1,iq,iw)  &
&             + 2._DP*DEV_VAR(qr)(1,i3)*f_coeff_p(7,i1,i1,iq,iw))                                        &
&             +DEV_VAR(qr)(1,i3)**2*(DEV_VAR(qr)(1,i3)*f_coeff_p(11,i1,i1,iq,iw)+3_DP*DEV_VAR(qr)(2,i3)* &
&              f_coeff_p(12,i1,i1,iq,iw)+3_DP*DEV_VAR(qr)(3,i3)*f_coeff_p(13,i1,i1,iq,iw))               &
&             +DEV_VAR(qr)(2,i3)**2*(DEV_VAR(qr)(2,i3)*f_coeff_p(15,i1,i1,iq,iw)+3_DP*DEV_VAR(qr)(3,i3)* &
&              f_coeff_p(16,i1,i1,iq,iw)+3_DP*DEV_VAR(qr)(1,i3)*f_coeff_p(14,i1,i1,iq,iw))               &
&             +DEV_VAR(qr)(3,i3)**2*(DEV_VAR(qr)(3,i3)*f_coeff_p(19,i1,i1,iq,iw)+3_DP*DEV_VAR(qr)(1,i3)* &
&              f_coeff_p(17,i1,i1,iq,iw)+3_DP*DEV_VAR(qr)(2,i3)*f_coeff_p(18,i1,i1,iq,iw))               &
&             +6*DEV_VAR(qr)(1,i3)*DEV_VAR(qr)(2,i3)*DEV_VAR(qr)(3,i3)*f_coeff_p(20,i1,i1,iq,iw) 
         !
         ! Accumulate Wc
         !
         ! This is eq. 16 + eq 14 in NPJ Mat 9, 44 (2023)
         ! Accordingly here vslab=sqrt[v_G(q+q')]
         RIM_acc = RIM_acc + &
&                  rfac*DEV_VAR(vslab)(i3,i1)**2*func*DEV_VAR(vslab)(i3,i1)**2 / &
&                  (1._DP- DEV_VAR(vslab)(i3,i1)*func*DEV_VAR(vslab)(i3,i1) )
         !
       enddo
       !
       aux_RIM_W(iw,i1,i1)=cmplx(RIM_acc,KIND=SP)
       !
     enddo
     !
     !DEV_OMP end parallel do
     !
   enddo
   !
 else
   !
   ! Full G,G' matrix, double loop
   !
   do iw=1,Xw%n_freqs
     !
     if (RIM_W_ng>=i1min) then
     !
     !DEV_OMP parallel do default(shared), private(i1,i2,i3,func,RIM_acc), &
     !DEV_OMP & collapse(2)
     !
     do i1=i1min,RIM_W_ng
       do i2=i1min,RIM_W_ng
         !
         RIM_acc=0.0_DP
         !
         !DEV_CUF kernel do(1) <<<*,*>>>
         do i3=1,RIM_n_rand_pts
           !
           func = f_coeff_p(1,i1,i2,iq,iw)                                                                 &
&             + DEV_VAR(qr)(1,i3)*(f_coeff_p(2,i1,i2,iq,iw)+DEV_VAR(qr)(1,i3)*f_coeff_p(5,i1,i2,iq,iw)   &
&             + 2._DP*DEV_VAR(qr)(2,i3)*f_coeff_p(6,i1,i2,iq,iw))                                        &
&             + DEV_VAR(qr)(2,i3)*(f_coeff_p(3,i1,i2,iq,iw)+DEV_VAR(qr)(2,i3)*f_coeff_p(8,i1,i2,iq,iw)   &
&             + 2._DP*DEV_VAR(qr)(3,i3)*f_coeff_p(9,i1,i2,iq,iw))                                        &
&             + DEV_VAR(qr)(3,i3)*(f_coeff_p(4,i1,i2,iq,iw)+DEV_VAR(qr)(3,i3)*f_coeff_p(10,i1,i2,iq,iw)  &
&             + 2._DP*DEV_VAR(qr)(1,i3)*f_coeff_p(7,i1,i2,iq,iw))                                        &
&             +DEV_VAR(qr)(1,i3)**2*(DEV_VAR(qr)(1,i3)*f_coeff_p(11,i1,i2,iq,iw)+3_DP*DEV_VAR(qr)(2,i3)* &
&              f_coeff_p(12,i1,i2,iq,iw)+3_DP*DEV_VAR(qr)(3,i3)*f_coeff_p(13,i1,i2,iq,iw))               &
&             +DEV_VAR(qr)(2,i3)**2*(DEV_VAR(qr)(2,i3)*f_coeff_p(15,i1,i2,iq,iw)+3_DP*DEV_VAR(qr)(3,i3)* &
&              f_coeff_p(16,i1,i2,iq,iw)+3_DP*DEV_VAR(qr)(1,i3)*f_coeff_p(14,i1,i2,iq,iw))               &
&             +DEV_VAR(qr)(3,i3)**2*(DEV_VAR(qr)(3,i3)*f_coeff_p(19,i1,i2,iq,iw)+3_DP*DEV_VAR(qr)(1,i3)* &
&              f_coeff_p(17,i1,i2,iq,iw)+3_DP*DEV_VAR(qr)(2,i3)*f_coeff_p(18,i1,i2,iq,iw))               &
&             +6*DEV_VAR(qr)(1,i3)*DEV_VAR(qr)(2,i3)*DEV_VAR(qr)(3,i3)*f_coeff_p(20,i1,i2,iq,iw) 
           !
           ! Accumulate Wc
           !
           ! This is eq. 16 + eq 14 in NPJ Mat 9, 44 (2023)
           ! Accordingly here vslab=sqrt[v_G(q+q')]
           RIM_acc = RIM_acc + &
&                  rfac*DEV_VAR(vslab)(i3,i1)**2*func*DEV_VAR(vslab)(i3,i2)**2 / &
&                  (1._DP- DEV_VAR(vslab)(i3,i1)*func*DEV_VAR(vslab)(i3,i2) )
           !
         enddo
         !
         aux_RIM_W(iw,i1,i2)=cmplx(RIM_acc,KIND=SP)
         !
       enddo
     enddo
     !
     !DEV_OMP end parallel do
     !
     endif
     !
   enddo
   !
 endif
 !
 !if (have_gpu) call devxlib_memcpy_d2h(aux_RIM_W,DEV_VAR(aux_RIM_W))
 !
 RIM_W(:,iq,:,:)=aux_RIM_W(:,:,:)
 !
#ifdef _GPU
 YAMBO_FREE_GPU(DEV_VAR(vslab))
#endif
 !
 if (iq>1) return
 !
 ! head q == 0
 !
 do iw=1,Xw%n_freqs
   !
   RIM_acc=0._DP
   RIM_acc_anis=0._DP
   l_anis=.false.
   !
   if (iw==1) then
     select case (trim(rimw_type))
     !
     !~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
     !
     case("semiconductor")
     l_anis=.true.
     do i1=1,RIM_n_rand_pts
       !
       call c2a(v_in=qr(:,i1),v_out=qr_rlu(:),mode='ki2a')
       !
       slab_vplane1=sqrt((qr(idir(2),i1)*2._SP*pi/alat(idir(2)))**2 + &
&                        (qr(idir(3),i1)*2._SP*pi/alat(idir(3)))**2)
       !kxy
       r1=sqrt((qr(1,i1)*2._SP*pi/alat(1))**2+(qr(2,i1)*2._SP*pi/alat(2))**2 + &
&              (qr(3,i1)*2._SP*pi/alat(3))**2)
       !
       !Regularization
       if (r1 < 1.e-5) then
         !
         if (cut_is_slab) then
           !
           ! System 2D, prefactor of slab truncation
           !
           vslab(i1,1) = sqrt(4._DP*pi*(1.-exp(-q0_def_norm*lcut))/q0_def_norm**2)
           ! Again, rescaling of vslab due to epsilon environment
           !vslab(i1,1) = vslab(i1,1)/sqrt(eps_env)
           RIM_acc= RIM_acc + rfac*f_coeff(1,1,1,1,iw)*(4*pi*lcut)**2
           RIM_acc_anis= RIM_acc_anis + rfac*f_coeff(1,1,1,1,iw)*(4.0_DP*pi*lcut)**2 &
&                        *0.5_DP*(em1_anis(idir(2))+em1_anis(idir(3)))
           !
         else
           !
           ! System 3D, standard bare coulomb
           !
           vslab(i1,1) = sqrt(4._DP*pi/q0_def_norm**2)
           RIM_acc= RIM_acc +rfac*f_coeff(1,1,1,1,iw)/(1.0-(4._DP*pi)*f_coeff(1,1,1,1,iw)) &
&                   *(4._DP*pi)**2/q0_def_norm**2
           RIM_acc_anis= RIM_acc_anis + rfac*f_coeff(1,1,1,1,iw)/(1.0_DP-(4._DP*pi) &
                         *f_coeff(1,1,1,1,iw))*(4._DP*pi)**2/q0_def_norm**2      &
&                        *(em1_anis(1)+em1_anis(2)+em1_anis(3))/3.0_SP
           !
         endif
         !
         cycle
       endif
       !
       !Evaluate v_slab and interpolation function
       !
       if (cut_is_slab) then
         !
         vslab2 = 4._DP*pi*(1.-exp(-slab_vplane1*lcut))
         ! Again, rescaling of vslab due to epsilon environment
         !vslab(i1,1) = vslab(i1,1)/sqrt(eps_env)
         func = f_coeff(1,1,1,1,iw)*exp(sign(1._DP,real(f_coeff(idir(2)+1,1,1,1,iw),DP)) &
&               *sqrt((f_coeff(idir(2)+1,1,1,1,iw)*qr_rlu(idir(2)))**2                   &
&               +(f_coeff(idir(3)+1,1,1,1,iw)*qr_rlu(idir(3)))**2))
         !
         ! Again, rescaling of vslab due to environment.
         ! Notice that here this is not the sqrt.
         !vslab2 = vslab2/eps_env
         !
       else
         !
         vslab2 = 4._DP*pi
         func = f_coeff(1,1,1,1,iw)*exp(sign(1._DP,real(f_coeff(2,1,1,1,iw),DP))  &
&               *sqrt((f_coeff(2,1,1,1,iw)*qr_rlu(1))**2 + (f_coeff(3,1,1,1,iw)   &
&               *qr_rlu(2))**2 + (f_coeff(4,1,1,1,iw)*qr_rlu(3))**2))
         !
       end if
       !
       !Evaluate W
       RIM_acc = RIM_acc + rfac*vslab2*func*vslab2/(1-vslab2*func)/r1**2
       !
       !Anisotropy contribution
       anis_fact=dot_product(em1_anis,(2._SP*pi*qr(:,i1)/(alat(:)*r1))**2)
       func = func*anis_fact
       RIM_acc_anis = RIM_acc_anis + rfac*vslab2*func*vslab2/(r1**2*(1-vslab2*func))
       !
       !Store the square root of vslab
       ! Here vlsab2 is already rescaled
       vslab(i1,1) = sqrt(vslab2)/r1
       !
     enddo
     !
     !~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
     !
     case("Dirac")
     do i1=1,RIM_n_rand_pts
       !
       call c2a(v_in=qr(:,i1),v_out=qr_rlu(:),mode='ki2a')
       !
       slab_vplane1=sqrt((qr(idir(2),i1)*2._SP*pi/alat(idir(2)))**2 + &
&                        (qr(idir(3),i1)*2._SP*pi/alat(idir(3)))**2)
       !kxy
       r1=sqrt((qr(1,i1)*2._SP*pi/alat(1))**2+(qr(2,i1)*2._SP*pi/alat(2))**2 + &
&              (qr(3,i1)*2._SP*pi/alat(3))**2)
       !
       if (r1 < 1.e-5) then
         vslab2 = 4._DP*pi/q0_def_norm**2
         !
         ! System 2D, prefactor of slab truncation
         !
         if (cut_is_slab) vslab2 = vslab2*sqrt(1.-exp(-q0_def_norm*lcut))
         !
         vslab(i1,1) = sqrt(vslab2)
         func = f_coeff(1,1,1,1,1)*q0_def_norm
         RIM_acc = RIM_acc + rfac*vslab(i1,1)**2*func*vslab(i1,1)**2    &
&                            /(1._DP-vslab(i1,1)**2*func)
         cycle
         !
       endif
       !
       !Evaluate v_slab
       vslab2 = 4._DP*pi/r1**2
       !
       ! System 2D, prefactor of slab truncation
       !
       if (cut_is_slab) vslab2 = vslab2*(1.-exp(-slab_vplane1*lcut))
       !
       !Evaluate func
       !
       func = f_coeff(1,1,1,1,iw)*r1*exp(sign(1._DP,real(f_coeff(idir(2)+1,1,1,1,iw),DP)) &
&               *sqrt((f_coeff(idir(2)+1,1,1,1,iw)*qr_rlu(idir(2)))**2                    &
&               +(f_coeff(idir(3)+1,1,1,1,iw)*qr_rlu(idir(3)))**2))
       !
       RIM_acc = RIM_acc+rfac*vslab2*func*vslab2/(1._DP-vslab2*func)
       !
       !Store the square root of vslab
       vslab(i1,1) = sqrt(vslab2)
       !
     enddo
     !
     !~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
     !
     case("metal")
     do i1=1,RIM_n_rand_pts
       !
       call c2a(v_in=qr(:,i1),v_out=qr_rlu(:),mode='ki2a')
       !
       func = f_coeff(1,1,1,1,1) + f_coeff(2,1,1,1,1)*abs(qr_rlu(1)) + f_coeff(3,1,1,1,1)  &
&            *abs(qr_rlu(2)) + f_coeff(4,1,1,1,1)*abs(qr_rlu(3)) + f_coeff(5,1,1,1,1)      &
&            *qr_rlu(1)**2 + f_coeff(6,1,1,1,1)*qr_rlu(2)**2 + f_coeff(7,1,1,1,1)*qr_rlu(3)**2
       !
       slab_vplane1=sqrt((qr(idir(2),i1)*2._SP*pi/alat(idir(2)))**2+&
&                          (qr(idir(3),i1)*2._SP*pi/alat(idir(3)))**2)
       !
       r1=sqrt((qr(1,i1)*2._SP*pi/alat(1))**2+(qr(2,i1)*2._SP*pi/alat(2))**2 + &
&             (qr(3,i1)*2._SP*pi/alat(3))**2)
       !
       if (r1 < 1.e-5) then
          !
          vslab(i1,1) = sqrt(4._DP*pi/q0_def_norm**2)
          !
          if (cut_is_slab)  vslab(i1,1) = vslab(i1,1)*sqrt(1.-exp(-q0_def_norm*lcut))
          !
       else
          !
          vslab(i1,1) =sqrt(4._DP*pi/r1**2)
          !
          if (cut_is_slab) vslab(i1,1) = vslab(i1,1)*sqrt(1.-exp(-slab_vplane1*lcut))
          !
       endif
       !
       RIM_acc = RIM_acc + rfac*func*vslab(i1,1)**4/(1._DP-func*vslab(i1,1)**2)
       !
     enddo
     !
     end select
     !
   else
     !
     ! Compute at finite frequency
     !
     select case (trim(rimw_type))
     !
     !~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
     !
     case("semiconductor","Dirac")
       ! GS: Identical to static case, merge of the two cases?
       ! The anisotropic average is computed for the semiconductor only, as in the static case
     l_anis=(trim(rimw_type)=="semiconductor")
     do i1=1,RIM_n_rand_pts
       !
       call c2a(v_in=qr(:,i1),v_out=qr_rlu(:),mode='ki2a')
       !
       slab_vplane1=sqrt((qr(idir(2),i1)*2._SP*pi/alat(idir(2)))**2 + &
&                        (qr(idir(3),i1)*2._SP*pi/alat(idir(3)))**2)
       !kxy
       r1=sqrt((qr(1,i1)*2._SP*pi/alat(1))**2+(qr(2,i1)*2._SP*pi/alat(2))**2 + &
&              (qr(3,i1)*2._SP*pi/alat(3))**2)
       !
       !Regularization
       if (r1 < 1.e-5) then
         if (cut_is_slab) then
           !
           ! System 2D, prefactor of slab truncation
           !
           vslab(i1,1) = sqrt(4._DP*pi*(1.-exp(-q0_def_norm*lcut))/q0_def_norm**2)
           RIM_acc = RIM_acc + rfac*f_coeff(1,1,1,1,iw)*(4*pi*lcut)**2
           RIM_acc_anis = RIM_acc_anis + rfac*f_coeff(1,1,1,1,iw)*(4.0_DP*pi*lcut)**2 &
&                        *0.5_DP*(em1_anis(idir(2))+em1_anis(idir(3)))
           !
         else
           !
           ! System 3D, standard bare coulomb
           !
           vslab(i1,1) = sqrt(4._DP*pi/q0_def_norm**2)
           RIM_acc = RIM_acc + rfac*f_coeff(1,1,1,1,iw)/(1.0-(4._DP*pi)* &
&                  f_coeff(1,1,1,1,iw))*(4*pi)**2/q0_def_norm**2
           RIM_acc_anis = RIM_acc_anis + rfac*f_coeff(1,1,1,1,iw)/(1.0_DP-(4._DP*pi) &
&                         *f_coeff(1,1,1,1,iw))*(4._DP*pi)**2/q0_def_norm**2        &
&                        *(em1_anis(1)+em1_anis(2)+em1_anis(3))/3.0_SP
           !
         endif
         !
         cycle
         !
       endif
       !
       !Evaluate v_slab and interpolation function
       !
       if (cut_is_slab) then
         !
         vslab2 = 4._DP*pi*(1.-exp(-slab_vplane1*lcut))
         func = f_coeff(1,1,1,1,iw)*exp(sign(1._DP,real(f_coeff(idir(2)+1,1,1,1,iw),DP)) &
&               *sqrt((f_coeff(idir(2)+1,1,1,1,iw)*qr_rlu(idir(2)))**2                   &
&               +(f_coeff(idir(3)+1,1,1,1,iw)*qr_rlu(idir(3)))**2))
         !
       else
         !
         vslab2 = 4._DP*pi
         func = f_coeff(1,1,1,1,iw)*exp(sign(1._DP,real(f_coeff(2,1,1,1,iw),DP))  &
&               *sqrt((f_coeff(2,1,1,1,iw)*qr_rlu(1))**2 + (f_coeff(3,1,1,1,iw)   &
&               *qr_rlu(2))**2 + (f_coeff(4,1,1,1,iw)*qr_rlu(3))**2))
         !
       endif
       !
       !Evaluate W
       RIM_acc = RIM_acc + rfac*vslab2*func*vslab2/(1-vslab2*func)/r1**2
       !
       !Anisotropy contribution
       anis_fact=dot_product(em1_anis,(2._SP*pi*qr(:,i1)/(alat(:)*r1))**2)
       RIM_acc_anis = RIM_acc_anis + rfac*vslab2*func*anis_fact*vslab2/(r1**2*(1-vslab2*func*anis_fact))
       !
       !Store the square root of vslab
       vslab(i1,1) = sqrt(vslab2)/r1
       !
     enddo
     !
     !~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
     !
     case("metal")
     !
     do i1=1,RIM_n_rand_pts
       call c2a(v_in=qr(:,i1),v_out=qr_rlu(:),mode='ki2a')
       !
       r1=sqrt((qr(1,i1)*2._SP*pi/alat(1))**2+(qr(2,i1)*2._SP*pi/alat(2))**2 + &
&              (qr(3,i1)*2._SP*pi/alat(3))**2)
       !
       slab_vplane1=sqrt((qr(idir(2),i1)*2._SP*pi/alat(idir(2)))**2 + &
&                        (qr(idir(3),i1)*2._SP*pi/alat(idir(3)))**2)
       !
       func =  f_coeff(1,1,1,1,iw)
       !
       if (r1 < 1.e-5) then
         !
         if (cut_is_slab) then
           !
           ! System 2D, prefactor of slab truncation
           !
           vslab(i1,1) = sqrt(4._DP*pi*(1.0_DP-exp(-q0_def_norm*lcut))/q0_def_norm**2)
           RIM_acc = RIM_acc + rfac*func*(4.0_DP*pi*lcut)**2
           !
         else
           !
           ! System 3D, standard bare coulomb
           !
           vslab(i1,1) = sqrt(4._DP*pi/q0_def_norm**2)
           RIM_acc = RIM_acc + rfac*func/(1.0_DP-(4._DP*pi)*func)*(4*pi)**2/q0_def_norm**2
           !
         endif
         !
         cycle
         !
       endif
       !
       vslab2 = 4._DP*pi
       !
       if (cut_is_slab) then
         vslab2 = vslab2*(1.-exp(-slab_vplane1*lcut))
         func = (func+f_coeff(idir(2)+4,1,1,1,iw)*abs(qr_rlu(idir(2)))+f_coeff(idir(3)+4,1,1,1,iw)    &
&               *abs(qr_rlu(idir(3))))*exp(sign(1._DP,real(f_coeff(idir(2)+1,1,1,1,iw),DP))           &
&               *sqrt((f_coeff(idir(2)+1,1,1,1,iw)*qr_rlu(idir(2)))**2+(f_coeff(idir(3)+1,1,1,1,iw)   &
&               *qr_rlu(idir(3)))**2))
         !
       else
         !
         func = (func+f_coeff(5,1,1,1,iw)*abs(qr_rlu(1)) + f_coeff(6,1,1,1,iw)*abs(qr_rlu(2))      &
&               + f_coeff(7,1,1,1,iw)*abs(qr_rlu(3)))*exp(sign(1._DP,real(f_coeff(3,1,1,1,iw),DP)) &
&               * sqrt((f_coeff(2,1,1,1,iw)*qr_rlu(1))**2 + (f_coeff(3,1,1,1,iw)*qr_rlu(2))**2     &
&               + (f_coeff(4,1,1,1,iw)*qr_rlu(3))**2))
         !
       endif
       !
       !Evaluate W
       RIM_acc = RIM_acc + rfac*vslab2*func*vslab2/(1-vslab2*func)/r1**2
       !
       !Store the square root of vslab
       vslab(i1,1) = sqrt(vslab2)/r1
       !
     enddo
     !
     end select
     !
   endif
   !
   ! The anisotropic average is available for the semiconductor head only
   ! (the isotropic one is used otherwise, instead of a zero)
   if (RIM_id_epsm1_reference /= 0 .and. .not.l_anis .and. iw==1) &
&    call warning('RIM-W head: anisotropic average not available for rimw_type='//trim(rimw_type)//', using the isotropic one')
   !
   if (RIM_id_epsm1_reference == 0 .or. .not.l_anis) then
     RIM_W(iw,1,1,1)=RIM_acc
   else
     RIM_W(iw,1,1,1)=RIM_acc_anis
   endif
   !
 enddo
 !
 !if (RIM_W_is_diagonal) return
 !
 ! wings q == 0
 !
 do iw=1,Xw%n_freqs
   do i2=2,RIM_W_ng
    do i1=0,1 ! loop on both wings
     !
     s1 = i1 - i2 * (i1 - 1)
     s2 = i2 * i1 + (1 - i1)
     !
     RIM_acc=0._DP
     !
     do i3=1,RIM_n_rand_pts
        !
        call c2a(v_in=qr(:,i3),v_out=qr_rlu(:),mode='ki2a')
        !
        r1=sqrt((qr(1,i3)*2._SP*pi/alat(1))**2+(qr(2,i3)*2._SP*pi/alat(2))**2 + &
&              (qr(3,i3)*2._SP*pi/alat(3))**2)
        !
        if ( r1 < 1e-5) then
          !
          !~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
          ! Small q behaviour differs for metals and semiconductors
          !~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
          !
          select case (trim(rimw_type))
          !
          !~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
          !
          case("metal")
          !
          if (cut_is_slab) then
            slab_vz1=g_vec(i2,idir(1))*2._SP*pi/alat(idir(1))
            slab_vplane1=sqrt((g_vec(i2,idir(2))*2._SP*pi/alat(idir(2)))**2 + &
&                         (g_vec(i2,idir(3))*2._SP*pi/alat(idir(3)))**2)
            if (slab_vplane1 < q0_def_norm) slab_vplane1 = q0_def_norm
            vslab2 = 4._DP*pi*(1.-exp(-slab_vplane1*lcut)*cos(slab_vz1*lcut))**0.5
            !
            do j=1,2
              ! Load q_grid_b in iku
              qtmp(:)=q_grid_b_iku(idir(1+j),:)
              !
              if (iw ==1) then
                ! System 2D, real part of f func behaves as fcoeff*q, if imag present as vec(q)
                func = (real(f_coeff(2,s1,s2,iq,iw))*abs(q_grid_b_rlu(idir(1+j),1))  + &
&                       real(f_coeff(3,s1,s2,iq,iw))*abs(q_grid_b_rlu(idir(1+j),2))  + &
&                       real(f_coeff(4,s1,s2,iq,iw))*abs(q_grid_b_rlu(idir(1+j),3))  + &
&                       aimag(f_coeff(2,s1,s2,iq,iw))*q_grid_b_rlu(idir(1+j),1)  + &
&                       aimag(f_coeff(3,s1,s2,iq,iw))*q_grid_b_rlu(idir(1+j),2)  + &
&                       aimag(f_coeff(4,s1,s2,iq,iw))*q_grid_b_rlu(idir(1+j),3))   &
&                      /iku_v_norm(qtmp(:))
                !
                RIM_acc = RIM_acc + rfac*vslab2**2*func/(slab_vplane1**2+slab_vz1**2)/2.0_SP/q0_def_norm
                !
              else
                if ((g_vec(i2,idir(2))==g_vec(i2,idir(3))) .and. (g_vec(i2,idir(2))==0)) then
                  func = ((f_coeff(2,s1,s2,iq,iw)-f_coeff(5,s1,s2,iq,iw))*q_grid_b_rlu(idir(1+j),1)**2 + &
&                        (f_coeff(3,s1,s2,iq,iw)-f_coeff(6,s1,s2,iq,iw))*q_grid_b_rlu(idir(1+j),2)**2  + &
&                        (f_coeff(4,s1,s2,iq,iw)-f_coeff(7,s1,s2,iq,iw))*q_grid_b_rlu(idir(1+j),3)**2 )  &
&                        /iku_v_norm(qtmp(:))**2/2.0_SP
                  !
                  ! AF: is this correct ??
                  ! GS: yes, the out of plane wings do not contribute. In hindsight, this part is superfluous
                  !
                  RIM_acc = RIM_acc
                  !
                else
                  func = ((f_coeff(2,s1,s2,iq,iw)-f_coeff(5,s1,s2,iq,iw))*abs(q_grid_b_rlu(idir(1+j),1))  + &
&                        (f_coeff(3,s1,s2,iq,iw)-f_coeff(6,s1,s2,iq,iw))*abs(q_grid_b_rlu(idir(1+j),2))   + &
&                        (f_coeff(4,s1,s2,iq,iw)-f_coeff(7,s1,s2,iq,iw))*abs(q_grid_b_rlu(idir(1+j),3)) )   &
&                        /iku_v_norm(qtmp(:))/2.0_SP
                  !
                  RIM_acc = RIM_acc + rfac*vslab2**2*func/(slab_vplane1**2+slab_vz1**2) &
&                          /2.0_SP/q0_def_norm
                endif
              endif
              !
            enddo
            !
          else
            !
            ! System 3D, f func behaves as f = fcoeff*q^2
            ! we loop on 3D directions as fcoeff may be anisotropic
            !
            do j=1,3
              ! Load q_grid_b in iku
              qtmp(:)=q_grid_b_iku(j,:)
              !
              func = (qtmp(1)*(qtmp(1)*f_coeff(5,s1,s2,iq,iw) + 2._SP*qtmp(2)*           &
&                     f_coeff(6,s1,s2,iq,iw)) + qtmp(2)*(qtmp(2)*f_coeff(8,s1,s2,iq,iw) &
&                     + 2._SP*qtmp(3)*f_coeff(9,s1,s2,iq,iw)) +qtmp(3)*(qtmp(3)          &
&                     *f_coeff(10,s1,s2,iq,iw) + 2._SP*qtmp(1)*f_coeff(7,s1,s2,iq,iw)))  &
&                     /iku_v_norm(qtmp(:))**2
              !
              slab_vplane1=sqrt((g_vec(i2,1)*2.0_SP*pi/alat(1))**2 + (g_vec(i2,2)*2.0_SP*pi &
&                               /alat(2))**2 + (g_vec(i2,3)*2.*pi/alat(3))**2)
              !
              RIM_acc = RIM_acc + rfac*(4._SP*pi)**2*func/slab_vplane1**2/3.0
              !
            enddo
            !
          endif
          !
          cycle
          !
          end select
          !
        endif
        !
        !Evaluate func
        !
        func = f_coeff(1,s1,s2,iq,iw)                                             &
&             + qr(1,i3)*(f_coeff(2,s1,s2,iq,iw)+qr(1,i3)*f_coeff(5,s1,s2,iq,iw)  &
&             + 2._DP*qr(2,i3)*f_coeff(6,s1,s2,iq,iw))                            &
&             + qr(2,i3)*(f_coeff(3,s1,s2,iq,iw)+qr(2,i3)*f_coeff(8,s1,s2,iq,iw)  &
&             + 2._DP*qr(3,i3)*f_coeff(9,s1,s2,iq,iw))                            &
&             + qr(3,i3)*(f_coeff(4,s1,s2,iq,iw)+qr(3,i3)*f_coeff(10,s1,s2,iq,iw) &
&             + 2._DP*qr(1,i3)*f_coeff(7,s1,s2,iq,iw))                            &
&             +qr(1,i3)**2*(qr(1,i3)*f_coeff(11,s1,s2,iq,iw)+3_DP*qr(2,i3)*       &
&              f_coeff(12,s1,s2,iq,iw)+3_DP*qr(3,i3)*f_coeff(13,s1,s2,iq,iw))     &
&             +qr(2,i3)**2*(qr(2,i3)*f_coeff(15,s1,s2,iq,iw)+3_DP*qr(3,i3)*       &
&              f_coeff(16,s1,s2,iq,iw)+3_DP*qr(1,i3)*f_coeff(14,s1,s2,iq,iw))     &
&             +qr(3,i3)**2*(qr(3,i3)*f_coeff(19,s1,s2,iq,iw)+3_DP*qr(1,i3)*       &
&              f_coeff(17,s1,s2,iq,iw)+3_DP*qr(2,i3)*f_coeff(18,s1,s2,iq,iw))     &
&             +6*qr(1,i3)*qr(2,i3)*qr(3,i3)*f_coeff(20,s1,s2,iq,iw)
        !
        select case (trim(rimw_type))
        !
        case("metal")
        !
        if (cut_is_slab) then
          !
          if (iw ==1) then
            func = real(f_coeff(2,s1,s2,iq,iw))*abs(qr_rlu(1)) + real(f_coeff(3,s1,s2,iq,iw))*abs(qr_rlu(2)) &
&                + real(f_coeff(4,s1,s2,iq,iw))*abs(qr_rlu(3)) + aimag(f_coeff(2,s1,s2,iq,iw))*qr_rlu(1)     &
&                + aimag(f_coeff(3,s1,s2,iq,iw))*qr_rlu(2) + aimag(f_coeff(4,s1,s2,iq,iw))*qr_rlu(3)         &
&                + f_coeff(5,s1,s2,iq,iw)*(qr_rlu(1))**2 + f_coeff(6,s1,s2,iq,iw)*(qr_rlu(2))**2               &
&                + f_coeff(7,s1,s2,iq,iw)*(qr_rlu(3))**2 + f_coeff(8,s1,s2,iq,iw)                              &
&                * sign(qr_rlu(1)**2,qr_rlu(1)) + f_coeff(9,s1,s2,iq,iw)*sign(qr_rlu(2)**2,qr_rlu(2))         &
&                + f_coeff(10,s1,s2,iq,iw)*sign(qr_rlu(3)**2,qr_rlu(3))
          else
            !
            if ( (g_vec(i2,idir(2))==g_vec(i2,idir(3))) .and. (g_vec(i2,idir(2))==0)) then
              func = ((f_coeff(2,s1,s2,iq,iw)+f_coeff(5,s1,s2,iq,iw)+ (f_coeff(2,s1,s2,iq,iw)    &
&                    -f_coeff(5,s1,s2,iq,iw))*sign(1._SP,qr_rlu(1)))*qr_rlu(1)**2    +           &
&                     (f_coeff(3,s1,s2,iq,iw)+f_coeff(6,s1,s2,iq,iw)+ (f_coeff(3,s1,s2,iq,iw)    &
&                    -f_coeff(6,s1,s2,iq,iw))*sign(1._SP,qr_rlu(2)))*qr_rlu(2)**2    +           &
&                     (f_coeff(4,s1,s2,iq,iw)+f_coeff(7,s1,s2,iq,iw)+ (f_coeff(4,s1,s2,iq,iw)    &
&                    -f_coeff(7,s1,s2,iq,iw))*sign(1._SP,qr_rlu(3)))*qr_rlu(3)**2    +           &
&                     (f_coeff(8,s1,s2,iq,iw)+f_coeff(11,s1,s2,iq,iw)+ (f_coeff(8,s1,s2,iq,iw)   &
&                    -f_coeff(11,s1,s2,iq,iw))*sign(1._SP,qr_rlu(1)))*qr_rlu(1)**3   +           &
&                     (f_coeff(9,s1,s2,iq,iw)+f_coeff(12,s1,s2,iq,iw)+ (f_coeff(9,s1,s2,iq,iw)   &
&                    -f_coeff(12,s1,s2,iq,iw))*sign(1._SP,qr_rlu(2)))*qr_rlu(2)**3   +           &
&                     (f_coeff(10,s1,s2,iq,iw)+f_coeff(13,s1,s2,iq,iw)+ (f_coeff(10,s1,s2,iq,iw) &
&                    -f_coeff(13,s1,s2,iq,iw))*sign(1._SP,qr_rlu(3)))*qr_rlu(3)**3)/2.0_SP
            else
              !
              func = ((f_coeff(2,s1,s2,iq,iw)+f_coeff(5,s1,s2,iq,iw)+ (f_coeff(2,s1,s2,iq,iw)    &
&                    -f_coeff(5,s1,s2,iq,iw))*sign(1._SP,qr_rlu(1)))*qr_rlu(1)       +           &
&                     (f_coeff(3,s1,s2,iq,iw)+f_coeff(6,s1,s2,iq,iw)+ (f_coeff(3,s1,s2,iq,iw)    &
&                    -f_coeff(6,s1,s2,iq,iw))*sign(1._SP,qr_rlu(2)))*qr_rlu(2)       +           &
&                     (f_coeff(4,s1,s2,iq,iw)+f_coeff(7,s1,s2,iq,iw)+ (f_coeff(4,s1,s2,iq,iw)    &
&                    -f_coeff(7,s1,s2,iq,iw))*sign(1._SP,qr_rlu(3)))*qr_rlu(3)       +           &
&                     (f_coeff(8,s1,s2,iq,iw)+f_coeff(11,s1,s2,iq,iw)+ (f_coeff(8,s1,s2,iq,iw)   &
&                    -f_coeff(11,s1,s2,iq,iw))*sign(1._SP,qr_rlu(1)))*qr_rlu(1)**2   +           &
&                     (f_coeff(9,s1,s2,iq,iw)+f_coeff(12,s1,s2,iq,iw)+ (f_coeff(9,s1,s2,iq,iw)   &
&                    -f_coeff(12,s1,s2,iq,iw))*sign(1._SP,qr_rlu(2)))*qr_rlu(2)**2   +           &
&                     (f_coeff(10,s1,s2,iq,iw)+f_coeff(13,s1,s2,iq,iw)+ (f_coeff(10,s1,s2,iq,iw) &
&                    -f_coeff(13,s1,s2,iq,iw))*sign(1._SP,qr_rlu(3)))*qr_rlu(3)**2)/2.0_SP
            endif
            !
          endif
          !
        endif
        !
        end select
        !
        r1=sqrt((qr(1,i3)*2.*pi/alat(1))**2+(qr(2,i3)*2.*pi/alat(2))**2 + &
&              (qr(3,i3)*2.*pi/alat(3))**2)
        slab_vplane1=sqrt((qr(idir(2),i3)*2.*pi/alat(idir(2)))**2 + &
&                          (qr(idir(3),i3)*2.*pi/alat(idir(3)))**2)
        !
        if (r1 < 1.e-5) then
          !
          vslab(i3,1) = sqrt(4._DP*pi/q0_def_norm**2)
          !
          if (cut_is_slab)  vslab(i3,1) = vslab(i3,1)*sqrt(1.-exp(-q0_def_norm*lcut))
          !
        else
          !
          vslab(i3,1) =sqrt(4._DP*pi/r1**2)
          !
          if (cut_is_slab) vslab(i3,1) = vslab(i3,1)*sqrt(1.-exp(-slab_vplane1*lcut))
          !
        endif
        !
        ! Accumulate Wc
        !
        RIM_acc = RIM_acc + rfac*vslab(i3,1)**2*func*vslab(i3,i2)**2/(1._DP-  &
&                  vslab(i3,1)*func*vslab(i3,i2))
        !
     enddo
     RIM_W(iw,iq,s1,s2)=RIM_acc
     ! old version symmetrization RIM_W(iw,iq,i2,1)=RIM_W(iw,iq,s1,s2)
    end do 
   enddo
   !
 enddo
 !
 YAMBO_FREE(vslab)
 !
end subroutine
