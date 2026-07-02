!
!        Copyright (C) 2000-2021 the YAMBO team
!              http://www.yambo-code.org
!
! Authors (see AUTHORS file for details): AM FP DS
!
! headers
!
#include<y_memory.h>
!
subroutine EXCPH_gkkp_eval(iq_s,iq_bz,il,k,q,beta_range)
 !! **EXCPH_gkkp_eval - Core Exciton-Phonon Matrix Element Computation**
 !!
 !! Computes the exciton-phonon matrix element for a specific q-point and phonon
 !! branch by combining electron-phonon scattering with excitonic wavefunctions.
 !!
 !! **Physical Formula**:
 !!
 !! G^exc_{\alpha,\beta}(q,\nu) = \sum_H A^*_{H}(\beta) [\xi^hole_H - \xi^elec_H] A_{H}(\alpha)
 !!
 !! where H indexes electron-hole pairs, \xi^{hole} and \xi^{elec} are partial sums over
 !! individual scattering channels, and A are exciton expansion coefficients.
 !!
 !! **Two-Step Algorithm**:
 !!
 !!   1. Compute xi Terms (intermediate results):
 !!      - \xi^{hole}: Hole scattering contribution
 !!        \xi^{hole}_H = \sum_{v'} g_{c,v'}(k,q) * A*_{H'}(\beta)
 !!      - \xi^{elec}: Electron scattering contribution
 !!        \xi^{elec}_H = \sum_{c'} g_{c',c}(k+q,q) * A*_{H'}(\beta)
 !!      where g are electron-phonon matrix elements normalized by \sqrt{(2\omega_\nu)}
 !!      Both contributions are accumulated with opposite signs into a single
 !!      Xi(H,beta)=\xi^{hole}-\xi^{elec}, and g is looked up once per scattering
 !!      channel and reused for all beta states.
 !!
 !!   2. Compute Final Coupling (single GEMM over the H index):
 !!      G^{exc}_{\alpha,\beta} = \sum_H A_{H}(\alpha) * Xi(H,\beta)
 !!
 !! **Input Parameters**:
 !!   - iq_s: Symmetry-related q-point index
 !!   - iq_bz: q-point in full Brillouin zone
 !!   - il: Phonon branch index
 !!   - k: k-point grid
 !!   - q: q-point grid
 !!   - beta_range: first/last scattered exciton state (beta) handled by this MPI
 !!                 task; the union over tasks must cover EXCPH_sum, and
 !!                 EXCPH_Gkkp must be reduced (PP_redux) afterwards.
 !!                 An empty range (beta_range(2)<beta_range(1)) returns at once.
 !!
 !! **Output**:
 !!   - Updates module array EXCPH_gkkp with computed matrix elements
 !!
 !! **Key Implementation Details**:
 !!   - The gkkp fragment for iq_bz (GKKP%dVc) and the phonon frequencies must be
 !!     read by the CALLER before this routine is invoked (once per q-point,
 !!     not once per branch as in earlier versions - no I/O happens here).
 !!   - Handles asymmetric momentum transfers: electrons gain q, holes lose q
 !!   - Uses inverse BSS table for efficient index lookups
 !!   - Normalizes by √(2ω_ν) to account for phonon zero-point motion
 !!   - Optional absolute value operations for debugging
 !!
 !! **References**:
 !!   - Paleari PhD thesis
 !
 use pars,           ONLY:SP,cZERO,cONE
 use R_lattice,      ONLY:bz_samp
 use BS_solvers,     ONLY:BSS_eh_table_m1,BSS_eh_table
 use BS,             ONLY:BS_H_dim,BS_bands
 use ELPH,           ONLY:ph_freqs_sq,FAN_deltaE_treshold,GKKP,Q_io_map,K_io_map
 use EXCPH,          ONLY:BS_mat_in,BS_mat_out,EXCPH_gkkp,BSS_eh_table_in,&
&                         EXCPH_states,k_plus_q_table,EXCPH_kthresh,&
&                         l_const_elph,l_abs_elph,l_abs_exc,l_elec_only,l_hole_only
 use wrapper,        ONLY:M_by_M
 !
 use y_memory_alloc
 !
 implicit none
 !
 type(bz_samp) ::k,q
 integer, intent(in)    :: iq_s,iq_bz,il
 integer, intent(in)    :: beta_range(2)
 !
 ! Work Space
 !
 integer                 :: i_H,i_Hp,i_alpha,iq_db,ik_db,&
&                           iv,ic,ik_bz,ivp,icp,i_beta,ik_plus_iq_bz,&
&                           i_sp_c,i_sp_v,n_beta,n_alpha,ib1,ib2,nb_here,nb_alloc
 real(SP)                :: ph_E,sq2E_m1
 complex(SP)             :: elph_gkkp,EXC_out
 complex(SP),allocatable :: Xi(:,:),Gkkp_blk(:,:)
 logical, save           :: l_tables_checked=.FALSE.
 !
 ! Beta block width: the local beta states are processed in blocks of (at
 ! most) n_beta_blk, so that the Xi work array stays bounded to
 ! BS_H_dim*n_beta_blk complex numbers whatever the number of MPI tasks.
 ! The el-ph elements are still fetched once per scattering channel and
 ! reused for all the states of a block, and the final contraction stays
 ! BLAS-3 (one GEMM per block).
 !
 integer, parameter      :: n_beta_blk=32
 !
 ! Loop scheme, for each (iq_bz,il) coming from the caller:
 !  -> beta blocks of (at most) n_beta_blk states:
 !     -> i_H (OpenMP)  ->ivp [hole contribution,     Xi(i_H,b)+=g*A*(beta)]
 !                      ->icp [electron contribution, Xi(i_H,b)-=g*A*(beta)]
 !     -> GEMM: Gkkp(il,beta,alpha) = sum_H A_in(H,alpha)*Xi(H,b)
 !
 n_beta =beta_range(2)-beta_range(1)+1
 n_alpha=EXCPH_states(2)-EXCPH_states(1)+1
 if (n_beta<=0) return
 !
 ! elph_gkkp(:,ib,ob,ik_bz) = < ib k | dV_ql | ob k - q >
 !
 ! with k and q in the BZ
 !
 ! El-ph rotated or nosym. The wfc gauge and rotation phases must match WF_phases.
 !
 iq_db=Q_io_map(iq_bz)
 !
 ph_E=sqrt(abs(ph_freqs_sq(iq_db,il)))
 !
 if (ph_E<FAN_deltaE_treshold) return
 !
 sq2E_m1=1._SP/sqrt(2._SP*ph_E)
 !
 ! One-time consistency check between the Lin and Lout transition tables
 ! (was previously repeated for every matrix element)
 !
 if (.not.l_tables_checked) then
   do i_H=1,BS_H_dim
     if (any(BSS_eh_table(i_H,1:5)/=BSS_eh_table_in(i_H,1:5))) &
&      call error(" Wrong Lin/Lout transition correspondence")
   enddo
   l_tables_checked=.TRUE.
 endif
 !
 nb_alloc=min(n_beta,n_beta_blk)
 YAMBO_ALLOC(Xi,(BS_H_dim,nb_alloc))
 YAMBO_ALLOC(Gkkp_blk,(nb_alloc,n_alpha))
 !
 ! Loop over the beta blocks: [ib1:ib2] global state indices,
 ! stored in the local columns 1:nb_here of Xi
 !
 do ib1=beta_range(1),beta_range(2),n_beta_blk
 !
 ib2=min(ib1+n_beta_blk-1,beta_range(2))
 nb_here=ib2-ib1+1
 !
 Xi(:,1:nb_here)=cZERO
 !
 !$omp parallel do default(shared), schedule(dynamic), &
 !$omp &   private(i_H,ik_bz,iv,ic,i_sp_c,i_sp_v,ik_plus_iq_bz, &
 !$omp &           ivp,icp,i_Hp,ik_db,elph_gkkp,i_beta,EXC_out)
 do i_H=1,BS_H_dim
   !
   ! K = (ik_bz,iv,ic)
   !
   ik_bz = BSS_eh_table(i_H,1)
   iv    = BSS_eh_table(i_H,2)
   ic    = BSS_eh_table(i_H,3)
   i_sp_c= BSS_eh_table(i_H,4)
   i_sp_v= BSS_eh_table(i_H,5)
   !
   ! only sum k-points up to the shell with radius EXCPH_kthresh (debug only)
   if (EXCPH_kthresh>0._SP) then
     if (norm2(k%ptbz(ik_bz,:)) > EXCPH_kthresh ) cycle
   endif
   !
   ik_plus_iq_bz  = k_plus_q_table(ik_bz,iq_bz) ! K_bz+Q_bz
   !
   ! 1=DOWN (hole contribution, sign +)
   !========
   !
   if (.not.l_elec_only) then
     do ivp=BS_bands(1),BS_bands(2)
       !
       i_Hp=BSS_eh_table_m1(ik_bz,ivp,ic,i_sp_c,i_sp_v)
       if (i_Hp==0) cycle
       !
       elph_gkkp=cONE
       if (.not.l_const_elph) then
         ik_db=K_io_map(ik_bz)
         if(.not.l_abs_elph) elph_gkkp=    GKKP%dVc(il,iv,ivp,ik_db,1) *sq2E_m1
         if(     l_abs_elph) elph_gkkp=abs(GKKP%dVc(il,iv,ivp,ik_db,1))*sq2E_m1
       endif
       !
       do i_beta=ib1,ib2
         if (     l_abs_exc) EXC_out=  abs(BS_mat_out(i_Hp,i_beta))
         if (.not.l_abs_exc) EXC_out=conjg(BS_mat_out(i_Hp,i_beta))
         Xi(i_H,i_beta-ib1+1)=Xi(i_H,i_beta-ib1+1)+elph_gkkp*EXC_out
       enddo
       !
     enddo
   endif
   !
   ! 2=UP (electron contribution, sign -)
   !======
   !
   if (.not.l_hole_only) then
     do icp=BS_bands(1),BS_bands(2)
       !
       i_Hp=BSS_eh_table_m1(ik_plus_iq_bz,iv,icp,i_sp_c,i_sp_v)
       if (i_Hp==0) cycle
       !
       elph_gkkp=cONE
       if (.not.l_const_elph) then
         ik_db=K_io_map(ik_plus_iq_bz)
         if(.not.l_abs_elph) elph_gkkp=    GKKP%dVc(il,icp,ic,ik_db,1) *sq2E_m1
         if(     l_abs_elph) elph_gkkp=abs(GKKP%dVc(il,icp,ic,ik_db,1))*sq2E_m1
       endif
       !
       do i_beta=ib1,ib2
         if (     l_abs_exc) EXC_out=  abs(BS_mat_out(i_Hp,i_beta))
         if (.not.l_abs_exc) EXC_out=conjg(BS_mat_out(i_Hp,i_beta))
         Xi(i_H,i_beta-ib1+1)=Xi(i_H,i_beta-ib1+1)-elph_gkkp*EXC_out
       enddo
       !
     enddo
   endif
   !
 enddo
 !$omp end parallel do
 !
 ! Gkkp m.e.
 !=============
 !
 ! EXC_IN: "Left" part of exciton-phonon coupling. The "right" part is its conjugate
 !
 ! FIX ME ! Any reason why we use hole-electron instead of the standard elec-hole?
 !
 if (.not.l_abs_exc) then
   !
   ! Gkkp_blk(beta,alpha) = sum_H Xi(H,beta)*BS_mat_in(H,alpha)
   !
   call M_by_M('T','N',nb_here,n_alpha,BS_H_dim,cONE,Xi,BS_H_dim,&
&              BS_mat_in,BS_H_dim,cZERO,Gkkp_blk,nb_alloc)
   !
   do i_alpha=EXCPH_states(1),EXCPH_states(2)
     do i_beta=ib1,ib2
       EXCPH_Gkkp(il,i_beta,i_alpha)=Gkkp_blk(i_beta-ib1+1,i_alpha-EXCPH_states(1)+1)
     enddo
   enddo
   !
 else
   !
   ! Debug fallback (AbsExc): |A_in| replaces A_in, no BLAS
   !
   do i_alpha=EXCPH_states(1),EXCPH_states(2)
     do i_beta=ib1,ib2
       do i_H=1,BS_H_dim
         EXCPH_Gkkp(il,i_beta,i_alpha)=EXCPH_Gkkp(il,i_beta,i_alpha)+&
&                                      abs(BS_mat_in(i_H,i_alpha))*Xi(i_H,i_beta-ib1+1)
       enddo
     enddo
   enddo
   !
 endif
 !
 enddo ! ib1 (beta blocks)
 !
 YAMBO_FREE(Gkkp_blk)
 YAMBO_FREE(Xi)
 !
end subroutine
