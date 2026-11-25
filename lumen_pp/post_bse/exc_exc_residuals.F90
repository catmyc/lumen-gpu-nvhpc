!
! License-Identifier: GPL
!
! Copyright (C) 2021 The Yambo Team
!
! Authors (see AUTHORS file for details): DS AM QT
!
! headers
!
#include<y_memory.h>
!
subroutine exc_exc_residuals(N_dirs,DIP_dir,DIP_dir_table,Xen,Xk,iq_ibz,iq_s,iq_bz,i_l_ref)
 !
 use pars,            ONLY:SP,pi,cI,cZERO,cONE,schlen
 use parser_m,        ONLY:parser
 use units,           ONLY:HA2EV
 use com,             ONLY:msg,of_open_close
 use drivers,         ONLY:l_rt_carriers_in_use
 use stderr,          ONLY:intc
 use R_lattice,       ONLY:bz_samp,q0_def_norm,qindx_X
 use electrons,       ONLY:levels,n_sp_pol,spin,spin_occ
 use X_m,             ONLY:global_gauge
 use LIVE_t,          ONLY:live_timing
 use YPP_post_bse,    ONLY:RES_right,exc_exc_E,Eeh_threshold,&
&                          Exc_Range,logi_EPS,EPS_label,BS_mat_q,Q_r,Q_l,l_exc_exc_trans
 use BS,              ONLY:BS_K_dim,BS_bands
 use BS_solvers,      ONLY:BSS_eh_table,BS_mat,BSS_n_eig
 use YPPm,            ONLY:BS_E,EXCITONS_n_user_states,EXCITONS_user_indexes
 use parallel_m,      ONLY:PAR_IND_DIPk_ibz,PAR_IND_VAL_BANDS_DIP,PAR_IND_CON_BANDS_DIP
 use parallel_int,    ONLY:PP_redux_wait
 use y_memory_alloc
 !
 implicit none
 !
 integer           :: N_trans,N_dirs
 integer, intent(in) :: iq_ibz,iq_s,iq_bz,i_l_ref
 type(levels)      :: Xen
 type(bz_samp)     :: Xk
 real(SP)          :: DIP_dir(3,3)
 !
 ! Work space
 !
 integer           :: i_cv,i_v,i_c,i_kbz,i_kibz,i_spin,i_l,bands(2,2),i_n,i_np,i_dir,j_dir, &
&                     i_cv_p,i_v_p,i_c_p,i_kbz_p,i_spin_p,i_exc,i_exc_p,i_dip,DIP_dir_table(3),i_kmq_bz,&
&                     i_grp,i_first
 !
 ! Degenerate final states are grouped: the printed residuals are summed over
 ! each group since the basis inside a degenerate subspace is arbitrary
 !
 integer,  allocatable :: BS_E_degs_res(:),grp_first(:)
 real(SP), allocatable :: grp_values(:,:,:,:)
 logical,  allocatable :: grp_used(:)
 character(6)      :: DIP_kind
 character(schlen) :: fileroot,filename(3,3),headers(9)
 real(SP)          :: E_eh,values(9),fac
 complex(SP)       :: DIP_f,DIP_rot(3),DIP_bare(3),f_eh(2),DIP_dot,DIP_NN(3),dip_tmp(5,3),dip_gra_right(3),&
 &                    dip_gra_left(3),gra_il_refer(3),gra_il(3)
 !
 if(trim(global_gauge)=="length") then
   !
   DIP_kind="DIP_iR"
   DIP_f=-cI
   !
 else if(trim(global_gauge)=="velocity") then
   !
   ! N.B.: In case the velocity gauge is chosen the definition of the excitonic
   !       dip_tmp <\lambda|v|\lambda> used here is not exact. The reason is that
   !       v=[x,H], and, in the excitonic case, H^{exc} should be used.
   !       However H^{IP} is used in practice by yambo.
   !       For a discussion see PRB 95, 155203 (2017)
   !
   DIP_kind="DIP_v"
   DIP_f=cONE
   !
 endif
 N_trans = 0
 !
 ! EXC-EXC residuals
 ! -------------
   !
   !
   call live_timing("Computing inter/intra exciton dipoles",Exc_Range(2)-Exc_Range(1)+1)
   !
   fileroot="YPP-TR_EE_res_"
   !
   do i_dir=1,N_dirs
     do j_dir=1,N_dirs
       if (.not.logi_EPS(DIP_dir_table(i_dir),DIP_dir_table(j_dir))) cycle
       filename(i_dir,j_dir)=trim(fileroot)//EPS_label(DIP_dir_table(i_dir),DIP_dir_table(j_dir)) &
       &                     //"_q"//trim(intc(iq_bz))//"_l"//trim(intc(i_l_ref))
     enddo
   enddo
   !
   allocate(BS_E_degs_res(BSS_n_eig),grp_first(BSS_n_eig),grp_used(BSS_n_eig))
   allocate(grp_values(9,N_dirs,N_dirs,BSS_n_eig))
   call excitons_find_degeneracies(BS_E,BS_E_degs_res,BSS_n_eig)
   grp_first=0
   grp_used=.false.
   grp_values=0._SP
   !
   headers(1)="E [eV]"
   headers(2)="E-Eo [eV]"
   headers(3)="Res cc'"
   headers(4)="Res vv'"
   headers(5)="Res intra"
   headers(6)="Res nn"
   headers(7)="Res all [Re]"
   headers(8)="Res all [Im]"
   headers(9)="il index"
   !
   !
   do i_dir=1,N_dirs
     do j_dir=1,N_dirs
       if (.not.logi_EPS(DIP_dir_table(i_dir),DIP_dir_table(j_dir))) cycle
       call of_open_close(filename(i_dir,j_dir),'ot')
       call msg("o "//trim(filename(i_dir,j_dir)),'#')
       call msg("o "//trim(filename(i_dir,j_dir)),'# Warning. The components do not sum up to the last column')
       call msg("o "//trim(filename(i_dir,j_dir)),'# Residuals of degenerate final states are summed (see Degen_Step)')
       call msg("o "//trim(filename(i_dir,j_dir)),'#')
       call msg("o "//trim(filename(i_dir,j_dir)),'#',headers,INDENT=0,USE_TABS=.TRUE.)
       call msg("o "//trim(filename(i_dir,j_dir)),'#')
     enddo
   enddo
   ! n - n dipole
   !if (trim(global_gauge)=="velocity") then
     !
     if (PAR_IND_CON_BANDS_DIP%element_1D(BSS_eh_table(1,3))) then
       DIP_nn=cZERO
       do i_spin=1,n_sp_pol
         do i_kbz=1,Xk%nbz
           i_kibz  = Xk%sstar(i_kbz,1)
           if (.not. PAR_IND_DIPk_ibz%element_1D(i_kibz)) cycle
           do i_v=BS_bands(1),Xen%nbf(i_spin)
             if (.not. PAR_IND_VAL_BANDS_DIP%element_1D(i_v)) cycle
             call DIPOLE_rotate(i_v,i_v,i_kbz,i_spin,DIP_kind,Xk,DIP_bare)
             DIP_nn=DIP_nn+conjg(DIP_f*DIP_bare)
           enddo
         enddo
       enddo
     endif
     !
   !endif
   !
   do i_l=Exc_Range(1),Exc_Range(2)
     !
     N_trans=N_trans+1
     exc_exc_E(N_trans) = real(BS_E(i_l)-BS_E(i_l_ref),SP)
     ! ( (i_l>=EXCITONS_user_indexes(1) .and. i_l<=EXCITONS_user_indexes(1)+EXCITONS_n_user_states) & 
     ! &    .or. (abs(exc_exc_E(N_trans))<0.001_SP .and. .not.l_gold_modes )  ) then
     if (l_exc_exc_trans .and. (i_l == i_l_ref .or. abs(exc_exc_E(N_trans)) < 0.001_SP)) then
       call live_timing(steps=1)
       cycle
     endif
     !
     dip_tmp=cZERO
     dip_gra_left=cZERO
     dip_gra_right=cZERO
     !
     do i_cv = 1,BS_K_dim(1)
       !
       i_kbz   = BSS_eh_table(i_cv,1)
       i_v     = BSS_eh_table(i_cv,2)
       i_c     = BSS_eh_table(i_cv,3)
       i_spin  = spin(BSS_eh_table(i_cv,:))
       !
       i_kibz  = Xk%sstar(i_kbz,1)
       !
       i_kmq_bz= get_index_of_kmRq(i_kbz,iq_ibz,iq_s)
       !
       if (.not. PAR_IND_CON_BANDS_DIP%element_1D(i_c)) cycle
       if (.not. PAR_IND_VAL_BANDS_DIP%element_1D(i_v)) cycle
       if (.not. PAR_IND_DIPk_ibz%element_1D(i_kibz)) cycle
       !
       ! c--> cprime term
       !
       do i_cv_p = 1,BS_K_dim(1)
         !
         i_kbz_p   = BSS_eh_table(i_cv_p,1)
         i_v_p     = BSS_eh_table(i_cv_p,2)
         i_c_p     = BSS_eh_table(i_cv_p,3)
         i_spin_p  = spin(BSS_eh_table(i_cv_p,:))
         !
         if (i_spin_p/=i_spin ) cycle
         if (i_kbz_p /=i_kbz  ) cycle
         if (i_v    /=i_v_p   ) cycle
         !
         E_eh=Xen%E(i_c,i_kibz,i_spin)-Xen%E(i_c_p,i_kibz,i_spin)
         if (abs(E_eh) <  Eeh_threshold ) i_dip=3
         if (abs(E_eh) >= Eeh_threshold ) i_dip=1
         !
         call DIPOLE_rotate(i_c,i_c_p,i_kbz,i_spin,DIP_kind,Xk,DIP_bare)
         ! Here we do a conjg to invert the i_c and i_c_p indexes, since
         ! DIP_rotate(i_c,i_c_p) gives <i_c_p| O | i_c>, while we want <i_c| O | i_c_p>
         DIP_rot=conjg(DIP_f*DIP_bare)
         !
         do i_dir=1,N_dirs
           DIP_dot=dot_product(DIP_dir(i_dir,:),DIP_rot)
           dip_tmp(i_dip,i_dir)=dip_tmp(i_dip,i_dir)+conjg(BS_mat_q(i_cv,i_l_ref))*DIP_dot*BS_mat_q(i_cv_p,i_l)
         enddo
         !
       enddo
       !
       ! v --> vprime term
       !
       do i_cv_p = 1,BS_K_dim(1)
         !
         i_kbz_p   = BSS_eh_table(i_cv_p,1)
         i_v_p     = BSS_eh_table(i_cv_p,2)
         i_c_p     = BSS_eh_table(i_cv_p,3)
         i_spin_p  = spin(BSS_eh_table(i_cv_p,:))
         !
         if (i_spin_p/=i_spin ) cycle
         if (i_kbz_p /=i_kbz  ) cycle
         if (i_c    /=i_c_p   ) cycle
         !
         E_eh=Xen%E(i_v,i_kibz,i_spin)-Xen%E(i_v_p,i_kibz,i_spin)
         if (abs(E_eh) <  Eeh_threshold ) i_dip=3
         if (abs(E_eh) >= Eeh_threshold ) i_dip=2
         !
         call DIPOLE_rotate(i_v_p,i_v,i_kmq_bz,i_spin,DIP_kind,Xk,DIP_bare)
         ! Here we do a conjg to invert the i_v and i_v_p indexes, since
         ! DIP_rotate(i_v_p,i_v) gives <i_v| O | i_v_p>, while we want <i_v_p| O | i_v>
         DIP_rot=conjg(DIP_f*DIP_bare)
         !
         do i_dir=1,N_dirs
           DIP_dot=dot_product(DIP_dir(i_dir,:),DIP_rot)
           dip_tmp(i_dip,i_dir)=dip_tmp(i_dip,i_dir)-conjg(BS_mat_q(i_cv,i_l_ref))*DIP_dot*BS_mat_q(i_cv_p,i_l)
         enddo
         !
       enddo
       !
       ! Intraband term (n-n term)
       !
       !
       do i_dir=1,N_dirs
         DIP_dot=dot_product(DIP_dir(i_dir,:),DIP_nn)
         dip_tmp(4,i_dir)=dip_tmp(4,i_dir)+conjg(BS_mat_q(i_cv,i_l_ref))*conjg(DIP_dot)*BS_mat_q(i_cv,i_l)
       enddo
       !
       !
       ! gradient_A
       !
       if (trim(global_gauge)=="length" .and. allocated(Q_r) ) then
         !
         gra_il_refer=gradient_A(Xen,i_kbz,i_kmq_bz,i_c,i_v,i_l_ref,n_sp_pol)
         gra_il=gradient_A(Xen,i_kbz,i_kmq_bz,i_c,i_v,i_l,n_sp_pol)
         do i_dir=1,N_dirs
           DIP_dot=dot_product(DIP_dir(i_dir,:),gra_il)
           dip_gra_right(i_dir)=dip_gra_right(i_dir)+conjg(BS_mat_q(i_cv,i_l_ref))*DIP_dot*cI
           DIP_dot=dot_product(DIP_dir(i_dir,:),gra_il_refer)
           dip_gra_left(i_dir)=dip_gra_left(i_dir)+conjg(BS_mat_q(i_cv,i_l))*DIP_dot*cI
         enddo
         !
       endif
       !
     enddo
     !
     if (trim(global_gauge)=="length" .and. allocated(Q_r) ) then 
       dip_gra_right(:) = ( dip_gra_right(:) + conjg(dip_gra_left(:)) )/2._SP
       dip_tmp(3,:)=dip_tmp(3,:)+dip_gra_right(:)
     endif
     !
     call live_timing(steps=1)
     !
     do i_dir=1,N_dirs
       dip_tmp(5,i_dir)=sum(dip_tmp(1:4,i_dir))
       RES_right(N_trans,i_dir,1)= RES_right(N_trans,i_dir,1)+      dip_tmp(5,i_dir)
     enddo
     !
     call PP_redux_wait(dip_tmp)
     !
     if (trim(global_gauge)=="velocity" ) fac=1._SP !/ exc_exc_E(N_trans)**2
     if (trim(global_gauge)=="length"   ) fac=1._SP !/ q0_def_norm**2
     i_grp=BS_E_degs_res(i_l)
     if (.not.grp_used(i_grp)) then
       grp_used(i_grp)=.true.
       grp_first(i_grp)=i_l
     endif
     do i_dir=1,N_dirs
       do j_dir=1,N_dirs
         if (.not.logi_EPS(DIP_dir_table(i_dir),DIP_dir_table(j_dir))) cycle
         grp_values(3:7,i_dir,j_dir,i_grp)=grp_values(3:7,i_dir,j_dir,i_grp)+&
&                                          real(dip_tmp(:,i_dir)*conjg(dip_tmp(:,j_dir)),SP)*fac
         grp_values(8,i_dir,j_dir,i_grp)  =grp_values(8,i_dir,j_dir,i_grp)+&
&                                          aimag(dip_tmp(5,i_dir)*conjg(dip_tmp(5,j_dir)))*fac
       enddo
     enddo
     !
   enddo
   !
   ! One line per group of degenerate final states, ordered by first index
   !
   do i_l=Exc_Range(1),Exc_Range(2)
     i_grp=BS_E_degs_res(i_l)
     if (.not.grp_used(i_grp)) cycle
     if (grp_first(i_grp)/=i_l) cycle
     values(1)=real(BS_E(i_l),SP)*HA2EV
     values(2)=real(BS_E(i_l)-BS_E(i_l_ref),SP)*HA2EV
     values(9)=real(i_l,SP)
     do i_dir=1,N_dirs
       do j_dir=1,N_dirs
         if (.not.logi_EPS(DIP_dir_table(i_dir),DIP_dir_table(j_dir))) cycle
         values(3:8)=grp_values(3:8,i_dir,j_dir,i_grp)
         call msg("o "//trim(filename(i_dir,j_dir)),'',values,INDENT=-2,USE_TABS=.TRUE.)
       enddo
     enddo
   enddo
   !
   deallocate(BS_E_degs_res,grp_first,grp_used,grp_values)
   !
   do i_dir=1,N_dirs
     do j_dir=1,N_dirs
       if (.not.logi_EPS(DIP_dir_table(i_dir),DIP_dir_table(j_dir))) cycle
       call of_open_close(filename(i_dir,j_dir))
     enddo
   enddo
   !
   call live_timing()
   !
   contains
     ! get the kmRq = R (R(q)-1*k - q) here we name R(q)-1*k as p
     integer function get_index_of_kmRq(ik_in_bz,iq_in_ibz,iq_sym)
       use D_lattice,     ONLY:sop_inv,sop_tab 
       use R_lattice,     ONLY:qindx_X
       implicit none
       integer, intent(in) :: ik_in_bz,iq_in_ibz,iq_sym
       integer             :: ip_in_bz,ik_in_ibz,ik_sym,iq_sym_inv,ip_sym,ipmq_in_bz,ipmq_in_ibz,ipmq_sym,ifinal_sym
       ik_in_ibz = Xk%sstar(ik_in_bz,1) ! ik_in_ibz
       ik_sym = Xk%sstar(ik_in_bz,2)   ! R(k)
       iq_sym_inv = sop_inv(iq_sym)   ! R(q)-1
       ip_sym = sop_tab(iq_sym_inv,ik_sym) ! R(q)-1*R(k)
       ip_in_bz = Xk%k_table(ik_in_ibz,ip_sym) ! R(q)-1*R(k)*k_ibz
       ! 
       ! p-q
       ipmq_in_bz = qindx_X(iq_in_ibz,ip_in_bz,1)
       !
       ! R(q)pmq = R(q)R(pmq)pmq_ibz similar to the first step
       ipmq_in_ibz = Xk%sstar(ipmq_in_bz,1)
       ipmq_sym = Xk%sstar(ipmq_in_bz,2)
       ifinal_sym = sop_tab(iq_sym,ipmq_sym)
       get_index_of_kmRq = Xk%k_table(ipmq_in_ibz,ifinal_sym)
     end function
     !
     function gradient_A(Xen,ik,ikmq,ind_c,ind_v,ind_l,n_sp_pol) result(grad)
       use pars,           ONLY:SP,cI,cZERO,pi
       use D_lattice,      ONLY:a
       use electrons,      ONLY:levels
       use R_lattice,      ONLY:k_map
       use vec_operate,    ONLY:k_periodic_idx
       use BS_solvers,     ONLY:BSS_eh_table_m1
       use BS,             ONLY:BS_bands
       use YPP_post_bse,  ONLY:BS_mat_q,Q_r,Q_l
       !
       implicit none
       !
       type(levels),  intent(in)     :: Xen
       integer, intent(in) :: ik,ikmq,ind_c,ind_v,ind_l,n_sp_pol
       integer             :: ind_cp,ind_vp,ikmqp1,ikmqm1,id_red,iHpp,iHmp,idire,ikp1,ikm1,idx(3)
       complex(SP)         :: H_grad_red,H_p,H_m,grad(3),q_shift
       !
       grad=cZERO
       do id_red=1,3
         if(k_map%max_kdir(id_red)==1) cycle ! Non-periodic direction, skip calculation
         H_p=cZERO
         H_m=cZERO
         H_grad_red=cZERO
         !
         idx=k_map%k_map_inv(ik,:)
         idx(id_red)=idx(id_red)+1
         idx=k_periodic_idx(idx,k_map)
         ikp1=k_map%k_map_dir(idx(1),idx(2),idx(3))
         !
         idx=k_map%k_map_inv(ik,:)
         idx(id_red)=idx(id_red)-1
         idx=k_periodic_idx(idx,k_map)
         ikm1=k_map%k_map_dir(idx(1),idx(2),idx(3))
         !
         do ind_vp = BS_bands(1),Xen%nbm(n_sp_pol)
           do ind_cp = Xen%nbm(n_sp_pol)+1,BS_bands(2)
             iHpp=BSS_eh_table_m1(ikp1,ind_vp,ind_cp,1,1)
             iHmp=BSS_eh_table_m1(ikm1,ind_vp,ind_cp,1,1)
             H_p=H_p+Q_r(ind_c-BS_bands(1)+1,ind_cp-BS_bands(1)+1,ik,id_red)&
&                *BS_mat_q(iHpp,ind_l)&
&                *conjg(Q_r(ind_v-BS_bands(1)+1,ind_vp-BS_bands(1)+1,ikmq,id_red))
             H_m=H_m+Q_l(ind_c-BS_bands(1)+1,ind_cp-BS_bands(1)+1,ik,id_red)&
&                *BS_mat_q(iHmp,ind_l)&
&                *conjg(Q_l(ind_v-BS_bands(1)+1,ind_vp-BS_bands(1)+1,ikmq,id_red))
           enddo
         enddo
         q_shift=(2._SP*pi)/k_map%max_kdir(id_red)
         H_grad_red=(H_p-H_m)*1._SP/(2._SP*q_shift)
         do idire=1,3
           grad(idire)=grad(idire)+H_grad_red*a(id_red,idire)
         enddo
       enddo
     end function
     !
end subroutine exc_exc_residuals
!
!
subroutine fix_exciton_dipole(DIP_kind,DIP_dir,DIP_f,Xen,Xk)
 !
 ! In Intra/Inter excitons absorption the system is initially in an excitonic state
 ! The state is chosen setting in input the excitonic state and the polarization
 ! If the excitonic state belongs to a degenerate space, the state with 
 ! excitonic dipole along the input variable needs to be selected.
 !
 ! The present subroutine does this operation. BS_mat modified
 !
 use pars,            ONLY:SP,cZERO,cONE
 use com,             ONLY:msg
 use R_lattice,       ONLY:bz_samp
 use stderr,          ONLY:intc
 use electrons,       ONLY:levels,spin,spin_occ
 use X_m,             ONLY:global_gauge
 use YPP_post_bse,    ONLY:Eeh_threshold,Single_Exc_Pol
 use BS,              ONLY:BS_K_dim,BS_bands
 use BS_solvers,      ONLY:BSS_eh_table,BS_mat,BSS_n_eig
 use YPPm,            ONLY:BS_E,EXCITONS_n_user_states,EXCITONS_user_indexes
 use vec_operate,     ONLY:v_norm,v_norm_c,cross_product
 use matrix_operate,  ONLY:m3inv_c,m3det_c
 use parallel_m,      ONLY:PAR_IND_DIPk_ibz,PAR_IND_VAL_BANDS_DIP,PAR_IND_CON_BANDS_DIP
 use parallel_int,    ONLY:PP_redux_wait
 !
 use y_memory_alloc
 !
 implicit none
 !
 type(levels),  intent(in) :: Xen
 type(bz_samp), intent(in) :: Xk
 complex(SP),   intent(in) :: DIP_f
 real(SP),   intent(inout) :: DIP_dir(3,3)
 !
 ! Work space
 !
 integer           :: i_cv,i_v,i_c,i_kbz,i_kibz,i_spin,i_l,i_lp,i_dir,j_dir,i_exc,i_exc_p
 character(6)      :: DIP_kind
 real(SP)          :: E_eh,DIP_proj(3,2)
 complex(SP)       :: DIP_ver(3,3),DIP_exc(3,3),DIP_inv(3,3),U(3,3),E_ver(3,3)
 complex(SP)       :: DIP_rot(3),f_eh(2),DIP_dot,DIP_tmp(3)
 complex(SP), allocatable :: A_vec_tmp(:,:)
 !
 if (EXCITONS_n_user_states>3) then
   call msg("s","No rotation performed. Too many excitons selected in input ")
   return 
 endif
 !
 ! I need to select the exciton with the dipole in the direction asked from input
 !
 ! Step 1: compute the dipoles of the degenerate excitons
 !
 do i_exc=1,EXCITONS_n_user_states
   !
   i_l=EXCITONS_user_indexes(i_exc)
   !
   DIP_tmp=0._SP
   !
   do i_cv = 1,BS_K_dim(1)
     !
     i_kbz   = BSS_eh_table(i_cv,1)
     i_v     = BSS_eh_table(i_cv,2)
     i_c     = BSS_eh_table(i_cv,3)
     i_spin  = spin(BSS_eh_table(i_cv,:))
     !
     i_kibz  = Xk%sstar(i_kbz,1)
     !
     if (.not. PAR_IND_CON_BANDS_DIP%element_1D(i_c)) cycle
     if (.not. PAR_IND_VAL_BANDS_DIP%element_1D(i_v)) cycle
     if (.not. PAR_IND_DIPk_ibz%element_1D(i_kibz)) cycle
     !
     E_eh=Xen%E(i_c,i_kibz,i_spin)-Xen%E(i_v,i_kibz,i_spin)
     if (abs(E_eh) < Eeh_threshold.and. trim(global_gauge)=="length") cycle
     !
     f_eh=(Xen%f(i_v,i_kibz,i_spin)-Xen%f(i_c,i_kibz,i_spin))/spin_occ
     !
     call DIPOLE_rotate(i_c,i_v,i_kbz,i_spin,trim(DIP_kind),Xk,DIP_rot)
     !
     DIP_tmp= DIP_tmp+DIP_f*DIP_rot(:)*BS_mat(i_cv,i_l)*sqrt(f_eh(1))
     !
   enddo
   !
   DIP_exc(:,i_exc)=DIP_tmp
   !
 enddo
 !
 call PP_redux_wait(DIP_exc)
 !
 do i_exc=1,EXCITONS_n_user_states
   DIP_ver(:,i_exc)=DIP_exc(:,i_exc)/v_norm_c(DIP_exc(:,i_exc))
 enddo
 !
 if (EXCITONS_n_user_states==1) then
   call msg("s","No rotation performed since exciton is not degenerate to anything ")
   return 
 endif
 !
 if (EXCITONS_n_user_states==2) then
   DIP_ver(:,3) = cross_product(DIP_ver(:,1),DIP_ver(:,2))
   DIP_ver(:,3) = DIP_ver(:,3)/v_norm_c(DIP_ver(:,3))
   DIP_exc(:,3) = DIP_ver(:,3)*(v_norm_c(DIP_exc(:,1))+v_norm_c(DIP_exc(:,2)))/2._SP
 endif
 !
 call msg("s","checking initial dipoles relative modulus ")
 call msg("s","Dipole modules ",(/v_norm_c(DIP_exc(:,1)),v_norm_c(DIP_exc(:,2)),v_norm_c(DIP_exc(:,3))/))
 !
 call msg("s","checking initial versors ortogonality ")
 do i_exc=1,EXCITONS_n_user_states
   i_l=EXCITONS_user_indexes(i_exc)
   do i_exc_p=i_exc+1,EXCITONS_n_user_states
     i_lp=EXCITONS_user_indexes(i_exc_p)
     DIP_proj(1,1)= real(dot_product(DIP_ver(:,i_exc),DIP_ver(:,i_exc_p)))
     DIP_proj(1,2)=aimag(dot_product(DIP_ver(:,i_exc),DIP_ver(:,i_exc_p)))
     call msg("s","States "//trim(intc(i_l))//" - "//trim(intc(i_lp)),(/DIP_proj(1,1),DIP_proj(1,2)/))
   enddo
 enddo
 call msg("s"," ")
 !
 ! Step 2: Define versors in the degenerate space
 !
 Single_Exc_Pol=Single_Exc_Pol/v_norm(Single_Exc_Pol)
 !
 E_ver(:,1) = cONE*Single_Exc_Pol
 E_ver(:,2)=(/cZERO,cONE,cZERO/)
 E_ver(:,3)=(/cZERO,cZERO,cONE/)
 !
 if (EXCITONS_n_user_states==3) then
   !
   if( (1._SP-abs(dot_product( E_ver(:,1),E_ver(:,2) )))<1.E-5_SP) E_ver(:,2)=(/cONE,cZERO,cZERO/)
   E_ver(:,2) = E_ver(:,2)-dot_product( E_ver(:,1),E_ver(:,2) )*E_ver(:,1)
   E_ver(:,2) = E_ver(:,2)/v_norm_c(E_ver(:,2))
   !
 else if (EXCITONS_n_user_states==2) then
   !
   E_ver(:,2) = DIP_ver(:,1)-dot_product(E_ver(:,1),DIP_ver(:,1))*E_ver(:,1)+ &
   &            DIP_ver(:,2)-dot_product(E_ver(:,1),DIP_ver(:,2))*E_ver(:,1)
   E_ver(:,2) = E_ver(:,2)/v_norm_c(E_ver(:,2))
   !
 endif
 !
 if( (1._SP-abs(dot_product( E_ver(:,1),E_ver(:,3) )))<1.E-5) E_ver(:,3)=(/cONE,cZERO,cZERO/)
 E_ver(:,3) = E_ver(:,3)-dot_product( E_ver(:,1),E_ver(:,3) )*E_ver(:,1) &
 &                      -dot_product( E_ver(:,2),E_ver(:,3) )*E_ver(:,2)
 E_ver(:,3) = E_ver(:,3)/v_norm_c(E_ver(:,3))
 !!
 !! Make the versors real by removing the phase
 !!
 do j_dir=1,3
   do i_dir=1,3
     if(abs(aimag(E_ver(i_dir,j_dir)))<1.E-5) cycle
     !write(*,*) j_dir,E_ver(:,j_dir)
     !write(*,*) j_dir,E_ver(:,j_dir)*conjg(E_ver(i_dir,j_dir))/abs(E_ver(i_dir,j_dir))
     E_ver(:,j_dir) = E_ver(:,j_dir)*conjg(E_ver(i_dir,j_dir))/abs(E_ver(i_dir,j_dir))
     exit
   enddo
 enddo
 !
 DIP_dir=real(transpose(E_ver),SP)
 !
 call msg("s","Projection versors ")
 do i_dir=1,3
   call msg("s","Versors "//trim(intc(i_dir))//" Re",real(E_ver(:,i_dir)))
   call msg("s","          Im",                   aimag(E_ver(:,i_dir)))
 enddo
 call msg("s"," ")
 !
 call msg("s","Excitonic dipole projections before rotation ")
 do i_exc=1,EXCITONS_n_user_states
   i_l=EXCITONS_user_indexes(i_exc)
   do i_dir=1,3
     DIP_proj(i_dir,1)= real(dot_product(DIP_ver(:,i_exc),E_ver(:,i_dir)))
     DIP_proj(i_dir,2)=aimag(dot_product(DIP_ver(:,i_exc),E_ver(:,i_dir)))
   enddo
   call msg("s","Exciton "//trim(intc(i_l))//" Re",DIP_proj(:,1))
   call msg("s","          Im",                    DIP_proj(:,2))
 enddo
 call msg("s","Exciton dipoles determinant ",abs(m3det_c(DIP_ver)))
 call msg("s"," ")
 !
 !DEBUG <
 !write(*,*) " "
 !write(*,*) "E_dir"
 !do i_dir=1,3
 !   write(*,*) E_ver(i_dir,:)
 !enddo
 !write(*,*) "m3det= ",abs(m3det_c(E_ver))
 !!
 !write(*,*) " "
 !write(*,*) "DIP_ver"
 !do i_dir=1,3
 !   write(*,*) DIP_ver(:,i_dir),dot_product(DIP_ver(:,i_dir),DIP_ver(:,1))
 !enddo
 !write(*,*) "m3det= ",abs(m3det_c(DIP_ver))
 !DEBUG <
 !
 ! Step 3: find the proper rotations in the degenerate space
 !
 DIP_inv=transpose(DIP_ver)
 call m3inv_c(DIP_inv)
 U=matmul(transpose(E_ver),DIP_inv)
 !write(*,*) "inv check ",matmul(transpose(DIP_ver),DIP_inv)
 !write(*,*) "  U check ",matmul(U,transpose(DIP_ver))
 !U=U/(abs(m3det_c(U)))**(1/3._SP)
 !
 !DEBUG <
 !write(*,*) " "
 !write(*,*) "U"
 !do i_dir=1,3
 !   write(*,*) U(i_dir,:)
 !enddo
 !write(*,*) "m3det= ",abs(m3det_c(U))
 !!
 !call m3inv_c(DIP_ver)
 !DIP_ver(:,3)=cZERO
 !E_ver=matmul(DIP_ver,U)
 !write(*,*) " "
 !write(*,*) "DIP_rot"
 !do i_dir=1,3
 !   write(*,*) E_ver(i_dir,:)
 !enddo
 !write(*,*) "m3det= ",abs(m3det_c(E_ver))
 !DEBUG >
 !
 ! Step 4: rotate the excitons
 !
 allocate(A_vec_tmp(BS_K_dim(1),EXCITONS_n_user_states))
 !
 A_vec_tmp=cZERO
 do i_exc=1,EXCITONS_n_user_states
   do i_exc_p=1,EXCITONS_n_user_states
     i_l=EXCITONS_user_indexes(i_exc_p)
     A_vec_tmp(:,i_exc)= A_vec_tmp(:,i_exc)+U(i_exc,i_exc_p)*BS_mat(:,i_l)
   enddo
 enddo
 do i_exc=1,EXCITONS_n_user_states
   i_l=EXCITONS_user_indexes(i_exc)
   BS_mat(:,i_l)=A_vec_tmp(:,i_exc)
 enddo
 !
 deallocate(A_vec_tmp)
 !
 ! Step 5: Check new excitonic dipoles
 !
 DIP_exc(:,:EXCITONS_n_user_states)=cZERO
 !
 do i_exc=1,EXCITONS_n_user_states
   !
   i_l=EXCITONS_user_indexes(i_exc)
   !
   do i_cv = 1,BS_K_dim(1)
     !
     i_kbz   = BSS_eh_table(i_cv,1)
     i_v     = BSS_eh_table(i_cv,2)
     i_c     = BSS_eh_table(i_cv,3)
     i_spin  = spin(BSS_eh_table(i_cv,:))
     !
     i_kibz  = Xk%sstar(i_kbz,1)
     !
     if (.not. PAR_IND_CON_BANDS_DIP%element_1D(i_c)) cycle
     if (.not. PAR_IND_VAL_BANDS_DIP%element_1D(i_v)) cycle
     if (.not. PAR_IND_DIPk_ibz%element_1D(i_kibz)) cycle
     !
     E_eh=Xen%E(i_c,i_kibz,i_spin)-Xen%E(i_v,i_kibz,i_spin)
     if (abs(E_eh) < Eeh_threshold.and. trim(global_gauge)=="length") cycle
     !
     f_eh=(Xen%f(i_v,i_kibz,i_spin)-Xen%f(i_c,i_kibz,i_spin))/spin_occ
     !
     call DIPOLE_rotate(i_c,i_v,i_kbz,i_spin,trim(DIP_kind),Xk,DIP_rot)
     !
     DIP_exc(:,i_exc)= DIP_exc(:,i_exc)+DIP_f*DIP_rot(:)*BS_mat(i_cv,i_l)*sqrt(f_eh(1))
     !
   enddo
   !
 enddo
 !
 call PP_redux_wait(DIP_exc)
 !
 do i_exc=1,EXCITONS_n_user_states
   DIP_ver(:,i_exc)=DIP_exc(:,i_exc)/v_norm_c(DIP_exc(:,i_exc))
 enddo
 !
 call msg("s","Excitonic dipole projections after rotation ")
 do i_exc=1,EXCITONS_n_user_states
   i_l=EXCITONS_user_indexes(i_exc)
   do i_dir=1,3
     DIP_proj(i_dir,1)= real(dot_product(DIP_ver(:,i_exc),E_ver(:,i_dir)))
     DIP_proj(i_dir,2)=aimag(dot_product(DIP_ver(:,i_exc),E_ver(:,i_dir)))
   enddo
   call msg("s","Exciton "//trim(intc(i_l))//" Re",DIP_proj(:,1))
   call msg("s","          Im",                    DIP_proj(:,2))
 enddo
 call msg("s","Exciton dipoles determinant ",abs(m3det_c(DIP_ver)))
 call msg("s"," ")
 !
 !write(*,*) " "
 !write(*,*) "DIP_ver"
 !do i_dir=1,3
 !   write(*,*) DIP_ver(i_dir,:)
 !enddo
 !write(*,*) "m3det= ",abs(m3det_c(DIP_ver))
 !
end subroutine fix_exciton_dipole

subroutine equilibrium_residuals(N_dirs,DIP_dir,Xen,Xk)
 !
 use pars,            ONLY:SP,pi,cI,cZERO,cONE,schlen
 use parser_m,        ONLY:parser
 use units,           ONLY:HA2EV
 use com,             ONLY:msg,of_open_close
 use drivers,         ONLY:l_rt_carriers_in_use
 use stderr,          ONLY:intc
 use R_lattice,       ONLY:bz_samp,q0_def_norm,qindx_X
 use electrons,       ONLY:levels,n_sp_pol,spin,spin_occ
 use X_m,             ONLY:global_gauge
 use LIVE_t,          ONLY:live_timing
 use YPP_post_bse,    ONLY:RES_right,exc_exc_E,Eeh_threshold,eq_res,&
&                          Exc_Range,logi_EPS,EPS_label,BS_mat_q,Q_r,Q_l,l_exc_exc_trans
 use BS,              ONLY:BS_K_dim,BS_bands
 use BS_solvers,      ONLY:BSS_eh_table,BS_mat,BSS_n_eig
 use YPPm,            ONLY:BS_E,EXCITONS_n_user_states,EXCITONS_user_indexes
 use parallel_m,      ONLY:PAR_IND_DIPk_ibz,PAR_IND_VAL_BANDS_DIP,PAR_IND_CON_BANDS_DIP
 use parallel_int,    ONLY:PP_redux_wait
 use y_memory_alloc
 !
 implicit none
 !
 integer           :: N_dirs
 type(levels)      :: Xen
 type(bz_samp)     :: Xk
 real(SP)          :: DIP_dir(3,3)
 !
 ! Work space
 !
 integer           :: i_cv,i_v,i_c,i_kbz,i_kibz,i_spin,i_l,bands(2,2),i_n,i_np,i_dir,j_dir, &
&                     i_cv_p,i_v_p,i_c_p,i_kbz_p,i_spin_p,i_exc,i_exc_p,i_dip,DIP_dir_table(3),i_kmq_bz
 character(6)      :: DIP_kind
 real(SP)          :: E_eh,values(9),fac
 complex(SP)       :: DIP_f,DIP_rot(3),DIP_bare(3),f_eh(2),DIP_dot
 !
 if(trim(global_gauge)=="length") then
   !
   DIP_kind="DIP_iR"
   DIP_f=-cI
   !
 else if(trim(global_gauge)=="velocity") then
   !
   ! N.B.: In case the velocity gauge is chosen the definition of the excitonic
   !       dip_tmp <\lambda|v|\lambda> used here is not exact. The reason is that
   !       v=[x,H], and, in the excitonic case, H^{exc} should be used.
   !       However H^{IP} is used in practice by yambo.
   !       For a discussion see PRB 95, 155203 (2017)
   !
   DIP_kind="DIP_v"
   DIP_f=cONE
   !
 endif
 do i_l=Exc_Range(1),Exc_Range(2)
   do i_cv = 1,BS_K_dim(1)
     !
     i_kbz   = BSS_eh_table(i_cv,1)
     i_v     = BSS_eh_table(i_cv,2)
     i_c     = BSS_eh_table(i_cv,3)
     i_spin  = spin(BSS_eh_table(i_cv,:))
     !
     i_kibz  = Xk%sstar(i_kbz,1)
     !
     if (.not. PAR_IND_CON_BANDS_DIP%element_1D(i_c)) cycle
     if (.not. PAR_IND_VAL_BANDS_DIP%element_1D(i_v)) cycle
     if (.not. PAR_IND_DIPk_ibz%element_1D(i_kibz)) cycle
     call DIPOLE_rotate(i_v,i_c,i_kbz,i_spin,DIP_kind,Xk,DIP_bare)
     DIP_rot=conjg(DIP_f*DIP_bare)
     do i_dir=1,N_dirs
       DIP_dot=dot_product(DIP_dir(i_dir,:),DIP_rot)
       eq_res(i_l,i_dir)=eq_res(i_l,i_dir)+BS_mat_q(i_cv,i_l)*DIP_dot
     enddo
   enddo
enddo
end subroutine equilibrium_residuals
!
subroutine equilibrium_residuals_gra_eqdipole(N_dirs,DIP_dir,Xen,Xk)
 !
 use pars,            ONLY:SP,cI,cZERO,pi
 use R_lattice,       ONLY:bz_samp,k_map
 use D_lattice,       ONLY:a
 use electrons,       ONLY:levels,n_sp_pol,spin
 use X_m,             ONLY:global_gauge
 use YPP_post_bse,    ONLY:eq_res_gra,Exc_Range,BS_mat_q
 use BS,              ONLY:BS_K_dim
 use BS_solvers,      ONLY:BSS_eh_table,BSS_eh_table_m1
 use parallel_m,      ONLY:PAR_IND_DIPk_ibz,PAR_IND_VAL_BANDS_DIP,PAR_IND_CON_BANDS_DIP
 use vec_operate,     ONLY:k_periodic_idx
 !
 implicit none
 !
 integer              :: N_dirs
 type(levels)         :: Xen
 type(bz_samp)        :: Xk
 real(SP)             :: DIP_dir(3,3)
 !
 integer              :: i_cv,i_v,i_c,i_kbz,i_kibz,i_spin,i_l,i_dir
 character(6)         :: DIP_kind
 complex(SP)          :: DIP_f,gra_eqdipole(N_dirs)
 !
 if (trim(global_gauge)/="length") return
 DIP_kind="DIP_iR"
 DIP_f=-cI
 !
 do i_l=Exc_Range(1),Exc_Range(2)
   do i_cv = 1,BS_K_dim(1)
     !
     i_kbz   = BSS_eh_table(i_cv,1)
     i_v     = BSS_eh_table(i_cv,2)
     i_c     = BSS_eh_table(i_cv,3)
     i_spin  = spin(BSS_eh_table(i_cv,:))
     !
     i_kibz  = Xk%sstar(i_kbz,1)
     !
     if (.not. PAR_IND_CON_BANDS_DIP%element_1D(i_c)) cycle
     if (.not. PAR_IND_VAL_BANDS_DIP%element_1D(i_v)) cycle
     if (.not. PAR_IND_DIPk_ibz%element_1D(i_kibz)) cycle
     !
     gra_eqdipole=gra_eqdipole_no_Q(i_kbz,i_v,i_c,i_l,i_spin)
     do i_dir=1,N_dirs
       eq_res_gra(i_l,i_dir)=eq_res_gra(i_l,i_dir)+gra_eqdipole(i_dir)
     enddo
     !
   enddo
 enddo
 !
 contains
   !
   function gra_eqdipole_no_Q(ik,ind_v,ind_c,ind_l,i_spin) result(gra_eqdipole_out)
     !
     implicit none
     !
     real(SP)            :: b(3,3),volume
     integer, intent(in) :: ik,ind_v,ind_c,ind_l,i_spin
     integer             :: id_red,i_dir,ikp1,ikm1,iHpp,iHmp,idx(3)
     complex(SP)         :: H_grad_red,H_p,H_m,gra_eqdipole_out(N_dirs),DIP_bare(3),DIP_rot(3),DIP_red
     !
     gra_eqdipole_out=cZERO
     ! b1 = 2*pi*(a2 cross a3)/volume
     b(1,1) = a(2,2)*a(3,3)-a(2,3)*a(3,2)
     b(1,2) = a(2,3)*a(3,1)-a(2,1)*a(3,3)
     b(1,3) = a(2,1)*a(3,2)-a(2,2)*a(3,1)
     volume = dot_product(a(1,:),b(1,:))
     ! b2 = 2*pi*(a3 cross a1)/volume
     b(2,1) = a(3,2)*a(1,3)-a(3,3)*a(1,2)
     b(2,2) = a(3,3)*a(1,1)-a(3,1)*a(1,3)
     b(2,3) = a(3,1)*a(1,2)-a(3,2)*a(1,1)
     
     ! b3 = 2*pi*(a1 cross a2)/volume
     b(3,1) = a(1,2)*a(2,3)-a(1,3)*a(2,2)
     b(3,2) = a(1,3)*a(2,1)-a(1,1)*a(2,3)
     b(3,3) = a(1,1)*a(2,2)-a(1,2)*a(2,1)
     
     b(:,:) = 2._SP*pi*b(:,:)/volume
     do id_red=1,3
       if(k_map%max_kdir(id_red)==1) cycle
       H_p=cZERO
       H_m=cZERO
       H_grad_red=cZERO
       !
       idx=k_map%k_map_inv(ik,:)
       idx(id_red)=idx(id_red)+1
       idx=k_periodic_idx(idx,k_map)
       ikp1=k_map%k_map_dir(idx(1),idx(2),idx(3))
       !
       idx=k_map%k_map_inv(ik,:)
       idx(id_red)=idx(id_red)-1
       idx=k_periodic_idx(idx,k_map)
       ikm1=k_map%k_map_dir(idx(1),idx(2),idx(3))
       !
       iHpp=BSS_eh_table_m1(ikp1,ind_v,ind_c,1,1)
       iHmp=BSS_eh_table_m1(ikm1,ind_v,ind_c,1,1)
       H_p=cZERO
       H_m=cZERO
       H_grad_red=cZERO
       if (iHpp>0) then
         call DIPOLE_rotate(ind_v,ind_c,ikp1,i_spin,DIP_kind,Xk,DIP_bare)
         DIP_rot=conjg(DIP_f*DIP_bare)
         DIP_red = dot_product( b(id_red,:),DIP_rot)
         H_p=BS_mat_q(iHpp,ind_l)*DIP_red
       endif
       if (iHmp>0) then
         call DIPOLE_rotate(ind_v,ind_c,ikm1,i_spin,DIP_kind,Xk,DIP_bare)
         DIP_rot=conjg(DIP_f*DIP_bare)
         DIP_red = dot_product( b(id_red,:), DIP_rot)
         H_m=BS_mat_q(iHmp,ind_l)*DIP_red
       endif
       !if (ind_l==1) write(*,*) 'p=',H_p,'   m=',H_m,'   p-m=',H_p-H_m
       H_grad_red=(H_p-H_m)*k_map%max_kdir(id_red)/(4._SP*pi)
       do i_dir=1,N_dirs
         gra_eqdipole_out(i_dir)=gra_eqdipole_out(i_dir)+H_grad_red*a(id_red,i_dir)
       enddo
     enddo
     !
   end function
   !
end subroutine equilibrium_residuals_gra_eqdipole

