!
! License-Identifier: GPL
!
! Copyright (C) 2014 The Yambo Team
!
! Authors (see AUTHORS file for details): AM DS
!
! headers
!
#include<dev_defs.h>
#include<y_memory.h>
!
!> @brief Candidate degenerate groups of the BSE bands
!>
!> For each k-point of the IBZ and each spin the bands in `BS_bands` are clustered in energy.
!> Two bands are put in the same group when their energy difference is below
!> `max(deg_threshold, 1e-3 Ha)`. Bands that are alone in their cluster form a group of one element.
!>
!> The energy window is wider than `deg_threshold` because the DFT can split a symmetry multiplet
!> by more than that (e.g. the 4-fold degeneracy on the BZ boundary planes of non-symmorphic space groups).
!> A cluster is therefore only a *candidate* group: it gives the bands whose wave-functions are
!> loaded together (see `K_Transitions_setup`) and inside which the phase matrices of
!> `K_WF_phases` are looked for. The groups finally used are defined there.
!>
!> @param[in] En  band energies
!> @param[in] Xk  k-points
!>
!> Output (module `BS`): `WF_phase_grp(1:3,ib,ik,isp)` = first band and last band of the group of
!> `ib`, and a flag that is 0.
subroutine K_WF_phases_groups(En,Xk)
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
 integer :: nb,i_sp_pol,i_k,i_grp,n_deg_grp,i_f,i_l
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
       WF_phase_grp(1,i_f:i_l,i_k,i_sp_pol)=i_f
       WF_phase_grp(2,i_f:i_l,i_k,i_sp_pol)=i_l
       WF_phase_grp(3,i_f:i_l,i_k,i_sp_pol)=0
     enddo
     !
   enddo
 enddo
 !
end subroutine K_WF_phases_groups
!
!> @brief Marks the wave-functions needed by K_WF_phases on this task.
!>
!> K_WF_phases computes the overlaps between all the bands of a degenerate group
!> for each band of the group that belongs to this task (`PAR_IND_WF_linear`).
!> The other bands of the group may not be in the set of states loaded on this task
!> (random/unbalanced parallel structures): they are added to `states_to_load`.
!> It must be called before `WF_load`.
!
subroutine K_WF_phases_load_groups(En,Xk)
 !
 use R_lattice,     ONLY:bz_samp
 use electrons,     ONLY:levels,n_sp_pol
 use BS,            ONLY:BS_bands,WF_phase_grp
 use wave_func,     ONLY:states_to_load
 use parallel_m,    ONLY:PAR_IND_WF_linear
 !
 implicit none
 !
 type(levels),  intent(in) :: En
 type(bz_samp), intent(in) :: Xk
 !
 integer :: i_sp_pol,i_k,i_b
 !
 if (.not.allocated(states_to_load)) return
 !
 call K_WF_phases_groups(En,Xk)
 !
 do i_sp_pol=1,n_sp_pol
   do i_k=1,Xk%nibz
     do i_b=BS_bands(1),BS_bands(2)
       if (.not.PAR_IND_WF_linear%element_2D(i_b,i_k)) cycle
       states_to_load(WF_phase_grp(1,i_b,i_k,i_sp_pol):WF_phase_grp(2,i_b,i_k,i_sp_pol),i_k,i_sp_pol)=.TRUE.
     enddo
   enddo
 enddo
 !
end subroutine K_WF_phases_load_groups
!
!
!> @brief Reciprocal lattice shift between the k-points reached with S' and S_star
!>
!> For a symmetry S' and the symmetry S_star=`Xk%s_table(ik,S')`, that is the one used to define the
!> wave-functions at the k-point of the BZ, the two k-points are equal up to a reciprocal lattice
!> vector dG:
!>
!>   S' k = S_star k + dG
!>
!> The periodic parts of the wave-functions rotated with S' and with S_star differ by the
!> phase \f$ e^{i\,dG\cdot r} \f$, i.e. the Fourier components are shifted by dG.
!> The set of the different dG is built and each (k,S') is assigned the index of its dG.
!>
!> @param[in] Xk  k-points
!>
!> Output (module `BS`):
!>
!> - `WF_phase_idG(ik,S')`: index in `WF_phase_dG_list` of dG, 0 if dG is not a lattice vector
!>   (the pair cannot be used);
!> - `WF_phase_dG_list(:,j)`: the vectors dG;
!> - `WF_phase_dG_map(ig,j)`: index of the G-vector `g_vec(ig)-dG_list(j)`, 0 if outside the
!>   `O_ng` oscillator components (copied on the device when a GPU is used).
subroutine K_WF_phases_dG(Xk)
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
!> @brief Phase matrices relating the wave-functions rotated with S' and with S_star
!>
!> The correlation collisions at a k-point of the BZ are obtained from those at the k-point of the IBZ
!> by rotating the wave-functions. For a given k of the IBZ the symmetries S' and S_star lead to the
!> same k-point of the BZ,
!>
!>   S_star k = S' k  (up to a reciprocal lattice vector, see `K_WF_phases_dG`),
!>
!> but the wave-functions are defined by S_star. For a non degenerate band n the two rotated states
!> differ by the phase
!>
!>   \f$ \langle n\,S_\star k | n\,S' k \rangle \f$.
!>
!> Inside a degenerate sub-space the two sets of states are related by a unitary matrix
!>
!>   \f$ |n\,S' k\rangle = \sum_m M_{m,n}\,|m\,S_\star k\rangle , \qquad
!>   M_{m,n} = \langle m\,S_\star k | n\,S' k \rangle \f$
!>
!> where m runs on the bands of the group of n. The overlaps are evaluated in real space.
!>
!> Degenerate groups
!>
!> Starting from the candidate groups of `K_WF_phases_groups`, two bands are put in the same group
!> when, for at least one S', the overlap \f$ |M_{m,n}|^2 \f$ is larger than `1e-3`, i.e. when the
!> symmetries mix them. A group is the interval of bands spanned by the bands connected in this way.
!> Bands that are not mixed by any symmetry form groups of one element, so that M is just a phase.
!>
!> Validity of M
!>
!> M is accepted when it is unitary in the group, i.e. when for each n the norm
!> \f$ \sum_m |M_{m,n}|^2 \f$ differs from 1 by less than 5e-3 (the accuracy of the real-space
!> overlaps). Then the columns are normalised. The test fails when the group is not closed under the
!> symmetries, for example when it is cut by the range `BS_bands`. In this case, and when no dG is
!> available for the pair (k,S'), the whole group is flagged with `WF_phase=-99` for that S' and
!> the correlation collisions use S' directly.
!>
!> For S'=S_star M is the identity.
!>
!> @param[in] Xk  k-points
!> @param[in] En  band energies
!> @param[in] l_skip  do not compute the matrices (input flag `SkipPhases`)
!>
!> Output (module `BS`), with ik in the IBZ, S' running on the symmetries (including the spinor ones)
!> and ib on `BS_bands`:
!>
!> - `WF_phase_grp(1:3,ib,ik,isp)`: first and last band of the group of `ib`, and a flag that is 0;
!> - `WF_phase_mat(m,ik,S',ib,isp)`: the matrix element \f$ M_{m,ib} \f$, with m = 1...(size of
!>   the group), counting from the first band of the group;
!> - `WF_phase(ik,S',ib,isp)`: the diagonal element \f$ M_{ib,ib} \f$ (the phase for a non degenerate
!>   band), or -99 when M cannot be used.
!>
!> The fraction of the (ik,S',ib,isp) with a valid M is reported in the log.
!> The work is distributed on the bands and k-points of the wave-functions
!> (`PAR_IND_WF_linear`) and the results are reduced on all the tasks.
!> Nothing is done if the correlation kernel is not requested (`BS_res_K_corr`).
!>
!> The routine is called by `K_kernel` with the standard correlation algorithm only (not with
!> `ImposeDirAlg`). With `l_skip` (input flag `SkipPhases`) no matrix is computed: `WF_phase` is set
!> to -99, so that the collisions never use the phase matrices, and no WF is needed. The group and dG
!> tables are still set up (the routine returns before the WF rotations and overlaps). This is meant as a
!> diagnostic of the phase treatment.
subroutine K_WF_phases(Xk,En,l_skip)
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
 logical       :: l_skip
 !
 complex(SP) :: wf_cmp,WF_symm1(fft_size,n_spinor)
 complex(SP), allocatable :: WF_symm2(:,:,:)
 real(SP)    :: norm
 integer     :: i_k,i_s,i_s_star,i_b,i_b2,i_sp_pol,i_m,n_m,i_f,i_l,i_f_cache,n_phases(1),n_max_grp
 logical     :: l_ok,l_shift
 complex(SP), allocatable :: phase_r(:)
 real(SP)    :: dGa(3),arg
 integer     :: i1,i2,i3,ifft
 integer     :: i_c,i_g,g_f,g_l,n_g
 integer, allocatable :: lab(:)
 complex(SP), allocatable :: Mtmp(:,:)
 real(SP), parameter :: tol_couple=1.E-3_SP
 
 if (.not.BS_res_K_corr) return 
 !
 call timing("K_WF_phases","start")
 call section('=','Wave-Function Phases')
 !
 call K_WF_phases_groups(En,Xk)
 call K_WF_phases_dG(Xk)
 n_max_grp=maxval(WF_phase_grp(2,:,:,:)-WF_phase_grp(1,:,:,:))+1
 !
 YAMBO_FREE(WF_phase)
 YAMBO_ALLOC(WF_phase,(Xk%nibz,nsym*n_spinor,BS_bands(1):BS_bands(2),n_sp_pol))
 WF_phase=cZERO
 YAMBO_FREE(WF_phase_mat)
 YAMBO_ALLOC(WF_phase_mat,(n_max_grp,Xk%nibz,nsym*n_spinor,BS_bands(1):BS_bands(2),n_sp_pol))
 WF_phase_mat=cZERO
 !
 if (l_skip) then
   ! SkipPhases: no matrices, S' is used directly. No WF is needed here.
   WF_phase=-99._SP
   call msg('r','[BSE] WF phases ignored as imposed in input')
   call timing("K_WF_phases","stop")
   return
 endif
 !
 allocate(phase_r(fft_size))
 allocate(WF_symm2(fft_size,n_spinor,n_max_grp))
 allocate(lab(n_max_grp),Mtmp(n_max_grp,n_max_grp))
 !
 n_phases=0
 !
 ! Pass 1: overlaps M_{m,n}=<m S_star k|n S' k> between all the bands of the candidate groups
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
           WF_phase(i_k,i_s,i_b,i_sp_pol)=1._SP
           WF_phase_mat(i_b-i_f+1,i_k,i_s,i_b,i_sp_pol)=cONE
           !
         else if (WF_phase_idG(i_k,i_s)==0) then
           !
           WF_phase(i_k,i_s,i_b,i_sp_pol)=-99._SP
           !
         else
           !
           ! S_star rotated WFs of the candidate group (computed once per group)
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
           do i_m=1,n_m
             WF_phase_mat(i_m,i_k,i_s,i_b,i_sp_pol)=dot_product((/WF_symm2(:,:,i_m)/),(/WF_symm1(:,:)/))
           enddo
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
 !
 ! Pass 2: the groups. The symmetries mix only the bands of a multiplet: two bands of a candidate group
 ! are in the same group if some S' has a non negligible overlap between them. The group is then
 ! the interval of bands spanned (the bands in between are harmless, M is block diagonal).
 ! M must be unitary inside the group, otherwise the group is not closed (e.g. it is cut by BS_bands, 
 ! or the real-space overlaps are not accurate) and S' is used directly for all its states.
 !
 do i_sp_pol=1,n_sp_pol
   do i_k=1,Xk%nibz
     !
     i_b=BS_bands(1)
     do while (i_b<=BS_bands(2))
       !
       i_f=WF_phase_grp(1,i_b,i_k,i_sp_pol)
       i_l=WF_phase_grp(2,i_b,i_k,i_sp_pol)
       n_m=i_l-i_f+1
       i_b=i_l+1
       !
       lab(1:n_m)=(/(i_m,i_m=1,n_m)/)
       do i_s=1,nsym*n_spinor
         if (i_s==Xk%s_table(i_k,i_s).or.WF_phase_idG(i_k,i_s)==0) cycle
         do i_b2=1,n_m
           do i_m=1,n_m
             if (i_m==i_b2) cycle
             if (abs(WF_phase_mat(i_m,i_k,i_s,i_f+i_b2-1,i_sp_pol))**2<=tol_couple) cycle
             lab(1:n_m)=merge(min(lab(i_m),lab(i_b2)),lab(1:n_m),lab(1:n_m)==max(lab(i_m),lab(i_b2)))
           enddo
         enddo
       enddo
       l_ok=.true.
       do while (l_ok)
         l_ok=.false.
         do i_b2=1,n_m
           i_m=minval(pack((/(i_c,i_c=1,n_m)/),lab(1:n_m)==lab(i_b2)))
           i_g=maxval(pack((/(i_c,i_c=1,n_m)/),lab(1:n_m)==lab(i_b2)))
           do i_c=i_m,i_g
             if (lab(i_c)==lab(i_b2)) cycle
             lab(1:n_m)=merge(min(lab(i_c),lab(i_b2)),lab(1:n_m),lab(1:n_m)==max(lab(i_c),lab(i_b2)))
             l_ok=.true.
           enddo
         enddo
       enddo
       !
       ! Groups inside the candidate group
       !
       i_b2=1
       do while (i_b2<=n_m)
         i_m=i_b2
         i_g=i_b2
         do while (i_g<n_m)
           if (lab(i_g+1)/=lab(i_b2)) exit
           i_g=i_g+1
         enddo
         i_b2=i_g+1
         !
         ! group [g_f,g_l] (absolute band indexes), relative indexes i_m:i_g in the candidate group
         !
         g_f=i_f+i_m-1
         g_l=i_f+i_g-1
         n_g=g_l-g_f+1
         WF_phase_grp(1,g_f:g_l,i_k,i_sp_pol)=g_f
         WF_phase_grp(2,g_f:g_l,i_k,i_sp_pol)=g_l
         WF_phase_grp(3,g_f:g_l,i_k,i_sp_pol)=0
         !
         do i_s=1,nsym*n_spinor
           !
           i_s_star=Xk%s_table(i_k,i_s)
           !
           if (i_s==i_s_star) then
             WF_phase_mat(:,i_k,i_s,g_f:g_l,i_sp_pol)=cZERO
             do i_c=g_f,g_l
               WF_phase_mat(i_c-g_f+1,i_k,i_s,i_c,i_sp_pol)=cONE
             enddo
             cycle
           endif
           !
           if (WF_phase_idG(i_k,i_s)==0) cycle
           !
           Mtmp(1:n_g,1:n_g)=WF_phase_mat(i_m:i_g,i_k,i_s,g_f:g_l,i_sp_pol)
           l_ok=.true.
           do i_c=1,n_g
             if (abs(sqrt(sum(abs(Mtmp(1:n_g,i_c))**2))-1._SP)>5.E-3_SP) l_ok=.false.
           enddo
           WF_phase_mat(:,i_k,i_s,g_f:g_l,i_sp_pol)=cZERO
           if (l_ok) then
             do i_c=1,n_g
               WF_phase_mat(1:n_g,i_k,i_s,g_f+i_c-1,i_sp_pol)=Mtmp(1:n_g,i_c)/sqrt(sum(abs(Mtmp(1:n_g,i_c))**2))
               WF_phase(i_k,i_s,g_f+i_c-1,i_sp_pol)=WF_phase_mat(i_c,i_k,i_s,g_f+i_c-1,i_sp_pol)
             enddo
           else
             WF_phase(i_k,i_s,g_f:g_l,i_sp_pol)=-99._SP
           endif
           !
         enddo
         !
       enddo
       !
     enddo
   enddo
 enddo
 !
 deallocate(lab,Mtmp)
 n_phases(1)=count(WF_phase/=-99._SP)
 !
 call msg('r','[BSE] WF phases found       ',real(n_phases(1),SP)/real(size(WF_phase),SP)*100._SP,"[o/o]")
 !
 call timing("K_WF_phases","stop")
 !
end subroutine K_WF_phases
