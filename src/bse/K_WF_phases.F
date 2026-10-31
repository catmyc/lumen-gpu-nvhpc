!
! License-Identifier: GPL
!
! Copyright (C) 2014 The Yambo Team
!
! Authors (see AUTHORS file for details): AM
!
! headers
!
#include<y_memory.h>
!
subroutine K_WF_phases_groups(En,Xk)
 !
 ! Degenerate sub-spaces of the bands in BS_bands, at each k (IBZ) and spin.
 ! The phases/phase matrices are defined inside each of these groups.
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
 integer :: first_el(BS_bands(2)-BS_bands(1)+1),n_of_el(BS_bands(2)-BS_bands(1)+1)
 !
 nb=BS_bands(2)-BS_bands(1)+1
 !
 YAMBO_FREE(WF_phase_grp)
 YAMBO_ALLOC(WF_phase_grp,(3,BS_bands(1):BS_bands(2),Xk%nibz,n_sp_pol))
 WF_phase_grp=0
 !
 do i_sp_pol=1,n_sp_pol
   do i_k=1,Xk%nibz
     !
     call degeneration_finder(nb,first_el,n_of_el,n_deg_grp,Er=En%E(BS_bands(1):BS_bands(2),i_k,i_sp_pol),&
     &                        deg_accuracy=deg_threshold,Include_single_values=.true.)
     !
     do i_grp=1,n_deg_grp
       i_f=first_el(i_grp)+BS_bands(1)-1
       i_l=i_f+n_of_el(i_grp)-1
       i_trunc=0
       ! the group is cut by the bands range
       if (i_f==BS_bands(1).and.i_f>1) then
         if (abs(En%E(i_f-1,i_k,i_sp_pol)-En%E(i_f,i_k,i_sp_pol))<=deg_threshold) i_trunc=1
       endif
       if (i_l==BS_bands(2).and.i_l<En%nb) then
         if (abs(En%E(i_l+1,i_k,i_sp_pol)-En%E(i_l,i_k,i_sp_pol))<=deg_threshold) i_trunc=1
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
 use BS,            ONLY:WF_phase,WF_phase_mat,WF_phase_grp,BS_res_K_corr,BS_bands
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
 logical     :: l_ok
 
 if (.not.BS_res_K_corr) return 
 !
 call timing("K_WF_phases","start")
 call section('=','Wave-Function Phases')
 !
 call K_WF_phases_groups(En,Xk)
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
         else if (WF_phase_grp(3,i_b,i_k,i_sp_pol)==1) then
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
