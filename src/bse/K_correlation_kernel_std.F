 !
! License-Identifier: GPL
 !
! Copyright (C) 2018 The Yambo Team
 !
! Authors (see AUTHORS file for details): AM, DS
 !
! headers
 !
#include<dev_defs.h>
#include<y_memory.h>
 !
 !
function K_correlation_kernel_std(i_block,i_p,i_pmq,                               &
&                                 i_k_s,i_kp_s,i_n_k,i_n_p,i_kmq_s,i_kp_mq_s,i_m_k,i_m_p,  &
&                                 i_kmq_t,i_pmq_t,i_k_sp_pol_n,i_p_sp_pol_n,i_k_sp_pol_m,i_p_sp_pol_m, &
&                                 iq_W,iq_W_s,ig_W,i_k_s_m1,iq_W_s_mq,ig_W_mq,i_kmq_s_m1,&
&                                 BS_n_g_W,O1,O2,O_times_W,i_p_s,i_pmq_s,q_W_rot)
 !
 ! Standard implementation. This is the default algorithm.
 !
 ! Alternative implementation to K_correlation_kernel_dir
 ! Numerically more efficient,
 ! although more complex than the direct implementation
 !
 use pars,         ONLY:SP,cZERO,cONE,pi
 use BS,           ONLY:BS_blk,BS_W,BS_W_is_diagonal,WF_phase,WF_phase_mat,WF_phase_grp,WF_phase_idG,DEV_VAR(WF_phase_dG_map)
 use D_lattice,    ONLY:nsym,S_contains_TR,dl_tra,dl_sop
 use R_lattice,    ONLY:rl_sop,k_pt
 use vec_operate,  ONLY:c2a
 use R_lattice,    ONLY:DEV_VAR(G_m_G),DEV_VAR(g_rot),DEV_VAR(g_phs)
 use wrapper,      ONLY:V_by_V_pwise_gpu,Vstar_dot_V_gpu
 use devxlib,      ONLY:devxlib_conjg_d,devxlib_xgemv_gpu,devxlib_memset_d
 use y_memory_alloc
 !
 implicit none
 !
 integer,     intent(in) :: i_block,i_p,i_pmq,                                            &
&                                 i_k_s,i_kp_s,i_n_k,i_n_p,i_kmq_s,i_kp_mq_s,i_m_k,i_m_p, &
&                                 i_kmq_t,i_pmq_t,i_k_sp_pol_n,i_p_sp_pol_n,i_k_sp_pol_m,i_p_sp_pol_m, &
&                                 iq_W,iq_W_s,ig_W,i_k_s_m1,iq_W_s_mq,ig_W_mq,i_kmq_s_m1
 integer,     intent(in) :: BS_n_g_W,i_p_s,i_pmq_s
 real(SP),    intent(in) :: q_W_rot(3)
 complex(SP), intent(inout) DEV_ATTR  :: O1(BS_n_g_W),O2(BS_n_g_W),O_times_W(BS_n_g_W)
 !
 complex(SP)  :: K_correlation_kernel_std
 !
 integer      :: iO1,i_block_1,iO2,i_block_2,i_g1,i_g2,i_g3,i_g2p,i_g3p
 integer      :: i_m,i_f1,i_l1,i_f2,i_l2,idG1,idG2,i_g2s,i_g3s
 logical      :: l_dir1,l_dir2
 complex(SP)  :: coef
 complex(SP)  :: PHASE_1,PHASE_2,PHASE_1m,PHASE_2m,gphase1,gphase2,W_G_phase1,W_G_phase2
 integer      :: i_gW1,i_gW2
 real(SP)     :: arg1,arg2
 real(SP)     :: L1(3),L2(3),pk(3),sgn_k,sgn_kmq,arg_q
 complex(SP)  :: PHASE_q1,PHASE_q2
 complex(SP), pointer DEV_ATTR :: O_c1_p(:,:), O_c2_p(:,:)
 !
 if (i_k_sp_pol_n/=i_p_sp_pol_n .or. i_k_sp_pol_m/=i_p_sp_pol_m) then
   K_correlation_kernel_std=cZERO
   return
 endif
 !
 !
 !
 ! WF phases/phase matrices: the state (i_n_p,S') is the combination
 !   sum_m WF_phase_mat(m) (m,S_star)
 ! of the states of the degenerate sub-space (see K_WF_phases).
 ! If the matrix is not available (-99) S' is used directly, i.e. a single oscillator with no phase.
 !
 l_dir1=WF_phase(i_p,i_kp_s,i_n_p,i_p_sp_pol_n)==-99._SP .or. WF_phase(i_p,i_kp_s,i_n_p,i_p_sp_pol_n)==cZERO
 i_f1=i_n_p ; i_l1=i_n_p
 idG1=1
 if (.not.l_dir1) idG1=max(WF_phase_idG(i_p,i_kp_s),1)
 if (.not.l_dir1) then
   i_f1=WF_phase_grp(1,i_n_p,i_p,i_p_sp_pol_n)
   i_l1=WF_phase_grp(2,i_n_p,i_p,i_p_sp_pol_n)
 endif
 !
 l_dir2=WF_phase(i_pmq,i_kp_mq_s,i_m_p,i_p_sp_pol_m)==-99._SP .or. WF_phase(i_pmq,i_kp_mq_s,i_m_p,i_p_sp_pol_m)==cZERO
 i_f2=i_m_p ; i_l2=i_m_p
 idG2=1
 if (.not.l_dir2) idG2=max(WF_phase_idG(i_pmq,i_kp_mq_s),1)
 if (.not.l_dir2) then
   i_f2=WF_phase_grp(1,i_m_p,i_pmq,i_p_sp_pol_m)
   i_l2=WF_phase_grp(2,i_m_p,i_pmq,i_p_sp_pol_m)
 endif
 !
 !
 !
 ! The composite symmetry S_k^-1 S_p is identified by its rotation only, i.e. from the symmetry table.
 ! Its fractional translation can differ from the true composite one by a lattice vector L.
 ! In this case the WF rotated with the tabulated symmetry differs from the exact one by exp(i p'.L),
 ! where p' is the momentum of the rotated state.
 !
 sgn_k  =1._SP
 if (S_contains_TR(i_k_s)  ) sgn_k  =-1._SP
 sgn_kmq=1._SP
 if (S_contains_TR(i_kmq_s)) sgn_kmq=-1._SP
 L1=sgn_k  *matmul(dl_sop(:,:,i_k_s_m1)  ,dl_tra(:,i_p_s)  -dl_tra(:,i_k_s)  )-dl_tra(:,i_kp_s)
 L2=sgn_kmq*matmul(dl_sop(:,:,i_kmq_s_m1),dl_tra(:,i_pmq_s)-dl_tra(:,i_kmq_s))-dl_tra(:,i_kp_mq_s)
 pk=matmul(rl_sop(:,:,i_kp_s),k_pt(i_p,:))
 call c2a(v_in=pk,mode='ki2c')
 PHASE_1=cmplx(cos(dot_product(pk,L1)),sin(dot_product(pk,L1)))
 pk=matmul(rl_sop(:,:,i_kp_mq_s),k_pt(i_pmq,:))
 call c2a(v_in=pk,mode='ki2c')
 PHASE_2=cmplx(cos(dot_product(pk,L2)),sin(dot_product(pk,L2)))
 !
 ! The oscillators are obtained from the IBZ collisions by rotating them with S_k (S_{k-q} for the
 ! valence pair). A rotation with a fractional translation t acts on the total momentum (q_W+G) of the
 ! oscillator, i.e. on the density, as exp(-i t.(q_W+G)). The G-dependent part is in g_phs (gphase1/2).
 ! The part depending on q_W, exp(-i t.R_W q_W), is the same for O1 and O2 when S_k=S_{k-q} (it cancels in the
 ! kernel, in particular at q=0) but not otherwise.
 !
 arg_q=-sgn_k*dot_product(q_W_rot,dl_tra(:,i_k_s))
 PHASE_q1=cmplx(cos(arg_q),sin(arg_q),SP)
 arg_q=-sgn_kmq*dot_product(q_W_rot,dl_tra(:,i_kmq_s))
 PHASE_q2=cmplx(cos(arg_q),sin(arg_q),SP)
 !
 call devxlib_memset_d(O1,val=cZERO,range1=(/1,BS_n_g_W/))
 call devxlib_memset_d(O2,val=cZERO,range1=(/1,BS_n_g_W/))
 !
 ! The G dependent phase does not depend on the state of the degenerate sub-space:
 ! it is evaluated once and stored in O_times_W (used as work space, it is overwritten below).
 !
 !DEV_ACC_DEBUG data present(G_m_G,g_rot,g_phs,O_times_W)
 !DEV_ACC parallel loop private(i_g2,i_g2p,gphase1,i_gW1,arg1,W_G_phase1)
 !DEV_CUF kernel do(1) <<<*,*>>>
 !DEV_OMP parallel do default(shared), private(i_g1,i_g2,i_g2p,gphase1,i_gW1,arg1,W_G_phase1)
 do i_g1=1,BS_n_g_W
   i_g2=DEV_VAR(G_m_G)(DEV_VAR(g_rot)(i_g1,iq_W_s)   ,ig_W   )
   gphase1=cmplx(cos(DEV_VAR(g_phs)(i_g2,iq_W_s)   ),-sin(DEV_VAR(g_phs)(i_g2,iq_W_s)   ))
   i_g2p=DEV_VAR(g_rot)(i_g2,i_k_s_m1  )
   gphase1=cmplx(cos(DEV_VAR(g_phs)(i_g2p,i_k_s_m1)  ),-sin(DEV_VAR(g_phs)(i_g2p,i_k_s_m1)  ))*gphase1
   !
   ! The phases above contain a term exp(-i(t_q-t_k).G_W) that depends on the shift G_W (ig_W) of the
   ! oscillator. It is a constant for each oscillator, but O1 and O2 can have different G_W.
   ! It is removed here (it is 1 for symmorphic symmetries).
   ! It is evaluated inside the loop since the device arrays cannot be read from the host.
   i_gW1=DEV_VAR(g_rot)(ig_W   ,i_k_s_m1)
   arg1=DEV_VAR(g_phs)(ig_W   ,iq_W_s)   +DEV_VAR(g_phs)(i_gW1,i_k_s_m1)
   W_G_phase1=cmplx(cos(arg1),-sin(arg1))
   O_times_W(i_g1)=gphase1*W_G_phase1
 enddo
 !DEV_OMP end parallel do
 !DEV_ACC_DEBUG end data
 !
 do i_m=i_f1,i_l1
   !
   coef=cONE
   if (.not.l_dir1) coef=WF_phase_mat(i_m-i_f1+1,i_p,i_kp_s,i_n_p,i_p_sp_pol_n)
   if (coef==cZERO) cycle
   !
   iO1       = BS_blk(i_block)%O_table(1,i_kp_s,1,1,i_n_k,i_m,i_k_sp_pol_n)
   i_block_1 = BS_blk(i_block)%O_table(2,i_kp_s,1,1,i_n_k,i_m,i_k_sp_pol_n)
   O_c1_p => DEV_VAR(BS_blk(i_block_1)%O_c)(:,:)
   PHASE_1m=PHASE_1*PHASE_q1*coef
   !
   !DEV_ACC_DEBUG data present(O_c1_p,G_m_G,g_rot,O1,O_times_W)
   !DEV_ACC parallel loop private(i_g2,i_g2p,i_g2s)
   !DEV_CUF kernel do(1) <<<*,*>>>
   !DEV_OMP parallel do default(shared), private(i_g1,i_g2,i_g2p,i_g2s)
   do i_g1=1,BS_n_g_W
     i_g2=DEV_VAR(G_m_G)(DEV_VAR(g_rot)(i_g1,iq_W_s)   ,ig_W   )
     i_g2p=DEV_VAR(g_rot)(i_g2,i_k_s_m1  )
     ! O_{S'}(G) = O_{S_star}(G-dG), see K_WF_phases_dG
     i_g2s=DEV_VAR(WF_phase_dG_map)(i_g2p,idG1)
     if (i_g2s>0) O1(i_g1)=O1(i_g1)+O_c1_p(i_g2s,iO1)*PHASE_1m*O_times_W(i_g1)
   enddo
   !DEV_OMP end parallel do
   !DEV_ACC_DEBUG end data
   !
 enddo
 !
 ! Same for the second oscillator (O_times_W is not needed anymore for O1)
 !
 !DEV_ACC_DEBUG data present(G_m_G,g_rot,g_phs,O_times_W)
 !DEV_ACC parallel loop private(i_g3,i_g3p,gphase2,i_gW2,arg2,W_G_phase2)
 !DEV_CUF kernel do(1) <<<*,*>>>
 !DEV_OMP parallel do default(shared), private(i_g1,i_g3,i_g3p,gphase2,i_gW2,arg2,W_G_phase2)
 do i_g1=1,BS_n_g_W
   i_g3=DEV_VAR(G_m_G)(DEV_VAR(g_rot)(i_g1,iq_W_s_mq),ig_W_mq)
   gphase2=cmplx(cos(DEV_VAR(g_phs)(i_g3,iq_W_s_mq)),-sin(DEV_VAR(g_phs)(i_g3,iq_W_s_mq)))
   i_g3p=DEV_VAR(g_rot)(i_g3,i_kmq_s_m1)
   gphase2=cmplx(cos(DEV_VAR(g_phs)(i_g3p,i_kmq_s_m1)),-sin(DEV_VAR(g_phs)(i_g3p,i_kmq_s_m1)))*gphase2
   i_gW2=DEV_VAR(g_rot)(ig_W_mq,i_kmq_s_m1)
   arg2=DEV_VAR(g_phs)(ig_W_mq,iq_W_s_mq)+DEV_VAR(g_phs)(i_gW2,i_kmq_s_m1)
   W_G_phase2=cmplx(cos(arg2),-sin(arg2))
   O_times_W(i_g1)=gphase2*W_G_phase2
 enddo
 !DEV_OMP end parallel do
 !DEV_ACC_DEBUG end data
 !
 do i_m=i_f2,i_l2
   !
   coef=cONE
   if (.not.l_dir2) coef=WF_phase_mat(i_m-i_f2+1,i_pmq,i_kp_mq_s,i_m_p,i_p_sp_pol_m)
   if (coef==cZERO) cycle
   !
   iO2       = BS_blk(i_block)%O_table(1,i_kp_mq_s,i_kmq_t,i_pmq_t,i_m_k,i_m,i_k_sp_pol_m)
   i_block_2 = BS_blk(i_block)%O_table(2,i_kp_mq_s,i_kmq_t,i_pmq_t,i_m_k,i_m,i_k_sp_pol_m)
   O_c2_p => DEV_VAR(BS_blk(i_block_2)%O_c)(:,:)
   PHASE_2m=PHASE_2*PHASE_q2*coef
   !
   !DEV_ACC_DEBUG data present(O_c2_p,G_m_G,g_rot,O2,O_times_W)
   !DEV_ACC parallel loop private(i_g3,i_g3p,i_g3s)
   !DEV_CUF kernel do(1) <<<*,*>>>
   !DEV_OMP parallel do default(shared), private(i_g1,i_g3,i_g3p,i_g3s)
   do i_g1=1,BS_n_g_W
     i_g3=DEV_VAR(G_m_G)(DEV_VAR(g_rot)(i_g1,iq_W_s_mq),ig_W_mq)
     i_g3p=DEV_VAR(g_rot)(i_g3,i_kmq_s_m1)
     i_g3s=DEV_VAR(WF_phase_dG_map)(i_g3p,idG2)
     if (i_g3s>0) O2(i_g1)=O2(i_g1)+O_c2_p(i_g3s,iO2)*PHASE_2m*O_times_W(i_g1)
   enddo
   !DEV_OMP end parallel do
   !DEV_ACC_DEBUG end data
   !
 enddo
 !
 if (S_contains_TR(i_k_s)  ) call devxlib_conjg_d(O1,range1=(/1,BS_n_g_W/))
 if (S_contains_TR(i_kmq_s)) call devxlib_conjg_d(O2,range1=(/1,BS_n_g_W/))
 !
 if (     BS_W_is_diagonal) call V_by_V_pwise_gpu(BS_n_g_W,O_times_W,O1,BS_W(:,1,iq_W))
 if (.not.BS_W_is_diagonal) call devxlib_xgemv_gpu('T',BS_n_g_W,BS_n_g_W,cONE, &
&                                        BS_W(:,:,iq_W),BS_n_g_W,O1,1,cZERO,O_times_W,1)
 !
 K_correlation_kernel_std=Vstar_dot_V_gpu(BS_n_g_W,O2,O_times_W)*4._SP*pi
 !
end function K_correlation_kernel_std
