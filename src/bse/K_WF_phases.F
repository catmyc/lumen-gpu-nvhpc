!
! License-Identifier: GPL
!
! Copyright (C) 2014 The Yambo Team
!
! Authors (see AUTHORS file for details): AM
!
! headers
!
#include<dev_defs.h>
#include<y_memory.h>
!
subroutine K_WF_phases_groups(En,Xk)
 !
 ! Degenerate sub-spaces of the bands in BS_bands, at each k (IBZ) and spin.
 ! The phases/phase matrices are defined inside each of these groups.
 !
 ! The groups must contain complete symmetry multiplets. The splitting of a multiplet
 ! coming from the DFT can be larger than deg_threshold (e.g. the 4-fold degeneracy on the
 ! BZ boundary planes with non-symmorphic symmetries): groups are built with a larger
 ! threshold. Merging unrelated bands is harmless (the matrices are block diagonal).
 !
 use pars,          ONLY:SP
 use R_lattice,     ONLY:bz_samp
 use electrons,     ONLY:levels,n_sp_pol,deg_threshold
 use BS,            ONLY:BS_bands,WF_phase_grp
 use vec_operate,   ONLY:degeneration_finder
 use y_memory_alloc
 !
 implicit none
 !
 type(levels),  intent(in) :: En
 type(bz_samp), intent(in) :: Xk
 !
 ! Work Space
 !
 integer :: nb,i_sp_pol,i_k,i_grp,n_deg_grp,i_f,i_l,i_trunc
 real(SP), parameter :: dE_grp_min=1.E-3_SP
 real(SP) :: dE_grp
 integer :: first_el(BS_bands(2)-BS_bands(1)+1),n_of_el(BS_bands(2)-BS_bands(1)+1)
 !
 nb=BS_bands(2)-BS_bands(1)+1
 dE_grp=max(deg_threshold,dE_grp_min)
 !
 YAMBO_FREE(WF_phase_grp)
 YAMBO_ALLOC(WF_phase_grp,(3,BS_bands(1):BS_bands(2),Xk%nibz,n_sp_pol))
 WF_phase_grp=0
 !
 do i_sp_pol=1,n_sp_pol
   do i_k=1,Xk%nibz
     !
     call degeneration_finder(nb,first_el,n_of_el,n_deg_grp,Er=En%E(BS_bands(1):BS_bands(2),i_k,i_sp_pol),&
     &                        deg_accuracy=dE_grp,Include_single_values=.true.)
     !
     do i_grp=1,n_deg_grp
       i_f=first_el(i_grp)+BS_bands(1)-1
       i_l=i_f+n_of_el(i_grp)-1
       i_trunc=0
       ! the group is cut by the bands range
       if (i_f==BS_bands(1).and.i_f>1) then
         if (abs(En%E(i_f-1,i_k,i_sp_pol)-En%E(i_f,i_k,i_sp_pol))<=dE_grp) i_trunc=1
       endif
       if (i_l==BS_bands(2).and.i_l<En%nb) then
         if (abs(En%E(i_l+1,i_k,i_sp_pol)-En%E(i_l,i_k,i_sp_pol))<=dE_grp) i_trunc=1
       endif
       WF_phase_grp(1,i_f:i_l,i_k,i_sp_pol)=i_f
       WF_phase_grp(2,i_f:i_l,i_k,i_sp_pol)=i_l
       WF_phase_grp(3,i_f:i_l,i_k,i_sp_pol)=i_trunc
     enddo
     !
   enddo
 enddo
 !
end subroutine K_WF_phases_groups
!
!
subroutine K_WF_phases_dG(Xk)
 !
 ! Reciprocal lattice shift between the k-points reached with S' and with
 ! S_star=s_table(S'):  S' k = S_star k + dG.
 ! The WFs (periodic parts) rotated with S' and S_star differ by exp(i dG.r).
 !
 use pars,          ONLY:SP
 use D_lattice,     ONLY:nsym
 use R_lattice,     ONLY:bz_samp,rl_sop,k_pt,g_vec
 use BS,            ONLY:O_ng,WF_phase_idG,WF_phase_dG_list,WF_phase_dG_map,DEV_VAR(WF_phase_dG_map)
 use electrons,     ONLY:n_spinor
 use vec_operate,   ONLY:c2a
 use gpu_m,         ONLY:have_gpu
 use devxlib,       ONLY:devxlib_memcpy_h2d
 use y_memory_alloc
 !
 implicit none
 !
 type(bz_samp), intent(in) :: Xk
 !
 ! Work Space
 !
 integer, external :: G_index
 integer  :: i_k,i_s,i_s_star,i_j,i_g,n_dG,ig
 real(SP) :: k1(3),k2(3),dG(3),dGa(3)
 real(SP) :: dG_tmp(3,Xk%nibz*nsym*n_spinor+1)
 !
 YAMBO_FREE(WF_phase_idG)
 YAMBO_FREE(WF_phase_dG_list)
 YAMBO_FREE_GPU(DEV_VAR(WF_phase_dG_map))
 YAMBO_FREE(WF_phase_dG_map)
 YAMBO_ALLOC(WF_phase_idG,(Xk%nibz,nsym*n_spinor))
 WF_phase_idG=0
 !
 n_dG=1
 dG_tmp(:,1)=0._SP
 !
 do i_k=1,Xk%nibz
   do i_s=1,nsym*n_spinor
     !
     i_s_star=Xk%s_table(i_k,i_s)
     !
     ! rl_sop contains the time reversal sign for the TR-derived symmetries
     k1=matmul(rl_sop(:,:,i_s     ),k_pt(i_k,:))
     k2=matmul(rl_sop(:,:,i_s_star),k_pt(i_k,:))
     dG=k1-k2
     !
     dGa=dG
     call c2a(v_in=dGa,mode='ki2a')
     if (maxval(abs(dGa-nint(dGa)))>1.E-3_SP) cycle
     !
     do i_j=1,n_dG
       if (maxval(abs(dG-dG_tmp(:,i_j)))<1.E-4_SP) exit
     enddo
     if (i_j>n_dG) then
       n_dG=n_dG+1
       dG_tmp(:,n_dG)=dG
       i_j=n_dG
     endif
     WF_phase_idG(i_k,i_s)=i_j
     !
   enddo
 enddo
 !
 YAMBO_ALLOC(WF_phase_dG_list,(3,n_dG))
 WF_phase_dG_list=dG_tmp(:,1:n_dG)
 !
 YAMBO_ALLOC(WF_phase_dG_map,(O_ng,n_dG))
 WF_phase_dG_map=0
 do i_j=1,n_dG
   do i_g=1,O_ng
     ig=G_index(g_vec(i_g,:)-WF_phase_dG_list(:,i_j),.true.)
     if (ig>=1.and.ig<=O_ng) WF_phase_dG_map(i_g,i_j)=ig
   enddo
 enddo
 !
 if (have_gpu) then
   YAMBO_ALLOC_GPU(DEV_VAR(WF_phase_dG_map),(O_ng,n_dG))
   call devxlib_memcpy_h2d(DEV_VAR(WF_phase_dG_map),WF_phase_dG_map)
 endif
 !
end subroutine K_WF_phases_dG
!
!
subroutine K_WF_phases(Xk,En)
 !
 ! This routine evaluates the WF phases needed to evaluate the correlation
 ! collisions in the standard algorithm:
 !   PHASE_{m,k_i^ibz}(S_l,S') = <m S_l k_i^ibz | m S' k_i^ibz >      (1)
 !
 ! under the condition:
 !   S_l * k_i^ibz = S' * k_i^ibz = k_i^bz,                           (2)
 !
 ! i.e. the two symmetries S_l and S' lead to the same k-point in the BZ.
 !
 ! However, S_l is the default one used by lumen to define the WFs(:,k_i^bz)
 !
 ! In a degenerate sub-space S' and S_l are related by a matrix
 !   |n S' k> = sum_m  M_{m,n} |m S_l k>,   M_{m,n}=<m S_l k|n S' k>   (3)
 ! (see also WF_phase_matrices). M is stored in WF_phase_mat(m,k,S',n),
 ! with m running on the degenerate group of n (WF_phase_grp).
 ! For non degenerate states M is the simple phase of eq. (1).
 !
 ! WF_phase(k,S',n) is set to -99 when the matrix cannot be used,
 ! i.e. when the degenerate group is cut by BS_bands or when M is not unitary.
 ! The collisions are then evaluated using directly S'.
 !
 ! The WFs of all the bands of a degenerate group are loaded together
 ! (see K_Transitions_setup).
 !
 use pars,          ONLY:SP,cZERO,cONE
 use FFT_m,         ONLY:fft_size
 use D_lattice,     ONLY:nsym
 use R_lattice,     ONLY:bz_samp
 use BS,            ONLY:WF_phase,WF_phase_mat,WF_phase_grp,WF_phase_idG,WF_phase_dG_list,BS_res_K_corr,BS_bands
 use FFT_m,         ONLY:fft_dim
 use pars,          ONLY:pi
 use vec_operate,   ONLY:c2a
 use parser_m,      ONLY:parser
 use com,           ONLY:msg
 use parallel_m,    ONLY:PAR_IND_WF_linear
 use parallel_int,  ONLY:PP_redux_wait
 use electrons,     ONLY:n_sp_pol,n_spinor,levels
 use interfaces,    ONLY:WF_apply_symm
 use timing_m,      ONLY:timing
 use y_memory_alloc
 !
 implicit none
 !
 ! Work Space
 !
 type(bz_samp) :: Xk
 type(levels)  :: En
 !
 complex(SP) :: wf_cmp,WF_symm1(fft_size,n_spinor)
 complex(SP), allocatable :: WF_symm2(:,:,:)
 real(SP)    :: norm
 integer     :: i_k,i_s,i_s_star,i_b,i_b2,i_sp_pol,i_m,n_m,i_f,i_l,i_f_cache,n_phases(1),n_max_grp
 logical     :: l_ok,l_shift
 complex(SP), allocatable :: phase_r(:)
 real(SP)    :: dGa(3),arg
 integer     :: i1,i2,i3,ifft
 
 if (.not.BS_res_K_corr) return 
 !
 call timing("K_WF_phases","start")
 call section('=','Wave-Function Phases')
 !
 call K_WF_phases_groups(En,Xk)
 call K_WF_phases_dG(Xk)
 allocate(phase_r(fft_size))
 !
 n_max_grp=maxval(WF_phase_grp(2,:,:,:)-WF_phase_grp(1,:,:,:))+1
 !
 YAMBO_FREE(WF_phase)
 YAMBO_ALLOC(WF_phase,(Xk%nibz,nsym*n_spinor,BS_bands(1):BS_bands(2),n_sp_pol))
 WF_phase=cZERO
 YAMBO_FREE(WF_phase_mat)
 YAMBO_ALLOC(WF_phase_mat,(n_max_grp,Xk%nibz,nsym*n_spinor,BS_bands(1):BS_bands(2),n_sp_pol))
 WF_phase_mat=cZERO
 !
 allocate(WF_symm2(fft_size,n_spinor,n_max_grp))
 !
 n_phases=0
 !
 do i_sp_pol=1,n_sp_pol
   !
   do i_k=1,Xk%nibz
     !
     do i_s=1,nsym*n_spinor
       !
       i_s_star=Xk%s_table(i_k,i_s)
       !
       i_f_cache=0
       !
       l_shift=WF_phase_idG(i_k,i_s)>1
       if (l_shift) then
         dGa=WF_phase_dG_list(:,WF_phase_idG(i_k,i_s))
         call c2a(v_in=dGa,mode='ki2a')
         dGa=nint(dGa)
         do ifft=1,fft_size
           i3=(ifft-1)/(fft_dim(1)*fft_dim(2))
           i2=((ifft-1)-i3*fft_dim(1)*fft_dim(2))/fft_dim(1)
           i1=(ifft-1)-i3*fft_dim(1)*fft_dim(2)-i2*fft_dim(1)
           arg=2._SP*pi*(dGa(1)*real(i1,SP)/real(fft_dim(1),SP)+dGa(2)*real(i2,SP)/real(fft_dim(2),SP)&
&                       +dGa(3)*real(i3,SP)/real(fft_dim(3),SP))
           phase_r(ifft)=cmplx(cos(arg),sin(arg),SP)
         enddo
       endif
       !
       do i_b=BS_bands(1),BS_bands(2)
         !
         if (.not.PAR_IND_WF_linear%element_2D(i_b,i_k)) cycle
         !
         i_f=WF_phase_grp(1,i_b,i_k,i_sp_pol)
         i_l=WF_phase_grp(2,i_b,i_k,i_sp_pol)
         n_m=i_l-i_f+1
         !
         if (i_s==i_s_star) then
           !
           ! Same symmetry, M is the identity
           !
           n_phases=n_phases+1
           WF_phase(i_k,i_s,i_b,i_sp_pol)=1._SP
           WF_phase_mat(i_b-i_f+1,i_k,i_s,i_b,i_sp_pol)=cONE
           !
         else if (WF_phase_grp(3,i_b,i_k,i_sp_pol)==1.or.WF_phase_idG(i_k,i_s)==0) then
           !
           WF_phase(i_k,i_s,i_b,i_sp_pol)=-99._SP
           !
         else
           !
           ! S_star rotated WFs of the degenerate group (computed once per group)
           !
           if (i_f_cache/=i_f) then
             do i_m=1,n_m
               call WF_apply_symm((/i_f+i_m-1,i_k,i_s_star,i_sp_pol/),WF_symm2(:,:,i_m))
             enddo
             i_f_cache=i_f
           endif
           !
           call WF_apply_symm((/i_b,i_k,i_s,i_sp_pol/),WF_symm1)
           if (l_shift) then
             do i_m=1,n_spinor
               WF_symm1(:,i_m)=WF_symm1(:,i_m)*phase_r(:)
             enddo
           endif
           !
           norm=0._SP
           do i_m=1,n_m
             wf_cmp=dot_product((/WF_symm2(:,:,i_m)/),(/WF_symm1(:,:)/))
             WF_phase_mat(i_m,i_k,i_s,i_b,i_sp_pol)=wf_cmp
             norm=norm+abs(wf_cmp)**2
           enddo
           !
           ! The rotated WFs are compared in real space: the overlaps are accurate to a few 1.E-3
           l_ok=abs(sqrt(norm)-1._SP)<=5.E-3_SP
           !
           if (l_ok) then
             n_phases=n_phases+1
             ! M is unitary up to the accuracy of the real-space overlaps
             WF_phase_mat(1:n_m,i_k,i_s,i_b,i_sp_pol)=WF_phase_mat(1:n_m,i_k,i_s,i_b,i_sp_pol)/sqrt(norm)
             WF_phase(i_k,i_s,i_b,i_sp_pol)=WF_phase_mat(i_b-i_f+1,i_k,i_s,i_b,i_sp_pol)
           else
             WF_phase(i_k,i_s,i_b,i_sp_pol)=-99._SP
             WF_phase_mat(:,i_k,i_s,i_b,i_sp_pol)=cZERO
           endif
           !
         endif
         !
       enddo
     enddo
   enddo
 enddo
 !
 deallocate(WF_symm2)
 deallocate(phase_r)
 !
 call PP_redux_wait(WF_phase)
 call PP_redux_wait(WF_phase_mat)
 call PP_redux_wait(n_phases)
 !
 ! If the matrix of one state fails the whole group is treated directly
 !
 do i_sp_pol=1,n_sp_pol
   do i_k=1,Xk%nibz
     do i_s=1,nsym*n_spinor
       do i_b=BS_bands(1),BS_bands(2)
         if (WF_phase(i_k,i_s,i_b,i_sp_pol)/=-99._SP) cycle
         i_f=WF_phase_grp(1,i_b,i_k,i_sp_pol)
         i_l=WF_phase_grp(2,i_b,i_k,i_sp_pol)
         do i_b2=i_f,i_l
           WF_phase(i_k,i_s,i_b2,i_sp_pol)=-99._SP
           WF_phase_mat(:,i_k,i_s,i_b2,i_sp_pol)=cZERO
         enddo
       enddo
     enddo
   enddo
 enddo
 !
 call msg('r','[BSE] WF phases found       ',real(n_phases(1),SP)/real(size(WF_phase),SP)*100._SP,"[o/o]")
 !
 call timing("K_WF_phases","stop")
 !
end subroutine K_WF_phases
