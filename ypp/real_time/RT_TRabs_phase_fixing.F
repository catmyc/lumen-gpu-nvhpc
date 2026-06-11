!
! License-Identifier: GPL
!
! Copyright (C) 2015 The Yambo Team
!
! Authors (see AUTHORS file for details): DS
!
! headers
!
#include<y_memory.h>
!
subroutine phase_fixing(Xen,Xk,Dipband,deg_thresh)
 !
 ! Build the dipole as k-derivative using
 ! the overlaps to construct local rotation matrices 
 ! see Phys. Rev. B 76, 035213 (2007) and  Phys. Rev. Research 2, 013357 (2020)
 !
 use pars,           ONLY:SP,cI,cZERO,pi,cONE
 use units,          ONLY:HA2EV
 use LIVE_t,         ONLY:live_timing
 use electrons,      ONLY:levels,n_sp_pol
 use DIPOLES,        ONLY:DIPOLE_t,DIP_S,DIP_iR,DIP_v,l_force_SndOrd,&
                          der_k_obs,x_space_obs
 use R_lattice,      ONLY:bz_samp,k_map
 use vec_operate,    ONLY:k_periodic_idx,degeneration_finder
 use matrix_operate, ONLY:hermitian
 use parallel_m,     ONLY:PAR_IND_DIPk_ibz,PAR_DIPk_ibz_index,PAR_IND_DIPk_ibz_ID,&
&                         PAR_DIPk_nbz,PAR_IND_CON_BANDS_DIP, PAR_IND_VAL_BANDS_DIP, &
&                         PAR_IND_DIPk_bz,PAR_DIPk_bz_index,PAR_IND_DIPk_bz_ID,PAR_COM_DIPk_ibz_INDEX
 use parallel_int,   ONLY:PP_redux_wait
 use BS,             ONLY:BS_bands,BS_K_dim
 use BS_solvers,     ONLY:BSS_eh_table_m1,BSS_n_eig
 use YPP_real_time,  ONLY:BS_mat_q,TRabs_Exc,Q_r,Q_l
 use com,            ONLY:msg
 use D_lattice,      ONLY:a
 use parser_m,       ONLY:parser
 use timing_m,       ONLY:timing
 use stderr,         ONLY:STRING_match
 use com,            ONLY:msg,of_open_close
 use y_memory_alloc
 !
 implicit none
 !
 type(levels),           intent(in)     :: Xen
 type(bz_samp),          intent(inout)  :: Xk
 integer,                intent(in)  :: Dipband
 logical                   :: direction_is_todo(3)
 !
 ! Work Space
 !
 integer     :: ik,i_sp_pol,id_red,idx(3),idir,ik_mem,ikbz,ikibz,ic,iv,icp,ivp,iH,iHp,iHm,iHpp,iHmp
 integer     :: ikm1,ikp1,aa
 complex(SP), allocatable :: U_l(:,:,:),U_r(:,:,:)
 !
 logical     :: deg_table_k(Dipband,Dipband)
 integer     :: ib,ibp,i_grp,first_el_k(Dipband),n_of_el_k(Dipband),n_deg_grp_k
 real(SP)    :: Ev_m_Ec_KS,deg_thresh,value1(6),value2(6)
 character(1)::str(3)=(/'x','y','z'/)
 character(len=20) :: aa_str,iv_str,ic_str,ikbz_str
 !
 call timing("DIPOLE_buil_derk",OPR="start")
 !
 !
 if(.not.allocated(k_map%k_map_dir)) call k_map_nearest_by_dir(Xk,k_map)
 if(.not.allocated(Xk%k_table))      call k_build_up_BZ_tables(Xk)
 !
 direction_is_todo(:)= (k_map%max_kdir(:)==1)
 !
 if(any(direction_is_todo)) call warning(' Der-k Dipoles not in 3d. Assuming non periodic system.')
 !
 !
 !
 call live_timing("Build Rotation Matrices:",PAR_IND_DIPk_bz%n_of_elements(PAR_IND_DIPk_bz_ID+1)*n_sp_pol)
 !
 YAMBO_ALLOC(U_l,(Dipband,Dipband,2))
 YAMBO_ALLOC(U_r,(Dipband,Dipband,2))
 YAMBO_ALLOC(Q_r,(BS_bands(2)-BS_bands(1)+1,BS_bands(2)-BS_bands(1)+1,Xk%nbz,3))
 YAMBO_ALLOC(Q_l,(BS_bands(2)-BS_bands(1)+1,BS_bands(2)-BS_bands(1)+1,Xk%nbz,3))
 !
 !
 !
 do i_sp_pol=1,n_sp_pol
   !
   do ik=1,Xk%nbz 
     !
     if (.not.PAR_IND_DIPk_bz%element_1D(ik)) cycle
     !
     ik_mem=PAR_DIPk_bz_index(ik)
     !
     ikbz = ik
     ikibz=Xk%sstar(ik,1)
     !
     !
     !
     call degeneration_finder(Dipband,first_el_k,n_of_el_k,n_deg_grp_k,&
     &    Er=Xen%E(1:Dipband,ikibz,i_sp_pol),deg_accuracy=deg_thresh,Include_single_values=.true.)
     !
     !
     deg_table_k=.false.
     do i_grp=1,n_deg_grp_k
       do ib=first_el_k(i_grp),first_el_k(i_grp)+n_of_el_k(i_grp)-1
         do ibp=first_el_k(i_grp),first_el_k(i_grp)+n_of_el_k(i_grp)-1
           deg_table_k(ib,ibp)=.true.
           deg_table_k(ibp,ib)=.true.
         enddo
       enddo
     enddo
     !
     !
     !
     !
     do id_red=1,3   ! Loop on the three crystal directions in the BZ
       !
       if(k_map%max_kdir(id_red)==1) cycle ! Non-periodic direction, skip calculation
       !
       U_l       =cZERO
       U_r       =cZERO
       ! 
       idx=k_map%k_map_inv(ikbz,:)
       idx(id_red)=idx(id_red)+1
       idx=k_periodic_idx(idx,k_map)
       ikp1=k_map%k_map_dir(idx(1),idx(2),idx(3))
       !
       idx=k_map%k_map_inv(ikbz,:)
       idx(id_red)=idx(id_red)-1
       idx=k_periodic_idx(idx,k_map)
       ikm1=k_map%k_map_dir(idx(1),idx(2),idx(3))
       !
       U_r(:,:,1)=          DIP_S(:,:,id_red,ikbz,i_sp_pol)
       call zeroing_disconnected_blocks(Xen,Xk,(/1,Dipband/),ikp1,i_sp_pol,&
       &                         deg_table_k,deg_thresh,U_r(:,:,1),U_r(:,:,2))
       call SERIAL_SVD(Dipband,U_r(:,:,2),'uni',0)
       !
       U_l(:,:,1)=hermitian(DIP_S(:,:,id_red,ikm1,i_sp_pol))
       call zeroing_disconnected_blocks(Xen,Xk,(/1,Dipband/),ikm1,i_sp_pol,&
       &                         deg_table_k,deg_thresh,U_l(:,:,1),U_l(:,:,2))
       call SERIAL_SVD(Dipband,U_l(:,:,2),'uni',0)
       !
       Q_r(:,:,ikbz,id_red)=U_r(BS_bands(1):BS_bands(2),BS_bands(1):BS_bands(2),2)
       Q_l(:,:,ikbz,id_red)=U_l(BS_bands(1):BS_bands(2),BS_bands(1):BS_bands(2),2)
       !
     enddo  ! id_red loop on crystal directions 
     call live_timing(steps=1)
     !
   enddo ! ik BZ loop
   !
 enddo ! i_sp_pol
 !
 call live_timing()
 !
 YAMBO_FREE(U_l)
 YAMBO_FREE(U_r)
 !
 !
 call timing("DIPOLE_buil_derk",OPR="stop")
 return
 !
end subroutine phase_fixing
!
!
subroutine zeroing_disconnected_blocks(Xen,Xk,nb,ikpbz,i_sp_pol,deg_table_k,deg_thresh,U_in,U_out)
 !
 use pars,           ONLY:SP,cZERO
 use R_lattice,      ONLY:bz_samp
 use electrons,      ONLY:levels
 use vec_operate,    ONLY:degeneration_finder
 !
 implicit none
 !
 type(levels),   intent(in) :: Xen
 type(bz_samp),  intent(in) :: Xk
 !
 integer, intent(in) :: nb(2),ikpbz,i_sp_pol
 logical, intent(in) :: deg_table_k(nb(1):nb(2),nb(1):nb(2))
 real(SP),intent(in) :: deg_thresh
 !
 complex(SP), intent(in)  :: U_in(nb(1):nb(2),nb(1):nb(2))
 complex(SP), intent(out) :: U_out(nb(1):nb(2),nb(1):nb(2))
 !
 ! Workspace
 !
 integer     :: ib,ibp,i_grp,first_el_k(nb(2)-nb(1)+1),n_of_el_k(nb(2)-nb(1)+1),n_deg_grp_k
 logical     :: deg_table_kp(nb(1):nb(2),nb(1):nb(2))
 !
 call degeneration_finder(nb(2)-nb(1)+1,first_el_k,n_of_el_k,n_deg_grp_k,&
 &    Er=Xen%E(nb(1):nb(2),Xk%sstar(ikpbz,1),i_sp_pol),deg_accuracy=deg_thresh,Include_single_values=.true.)
 !
 deg_table_kp=.false.
 do i_grp=1,n_deg_grp_k
   do ib=nb(1)+first_el_k(i_grp)-1,nb(1)+first_el_k(i_grp)+n_of_el_k(i_grp)-2
     do ibp=nb(1)+first_el_k(i_grp)-1,nb(1)+first_el_k(i_grp)+n_of_el_k(i_grp)-2
       deg_table_kp(ib,ibp)=.true.
       deg_table_kp(ibp,ib)=.true.
     enddo
   enddo
 enddo
 !
 U_out=U_in
 !
 do ib=nb(1),nb(2)
   do ibp=nb(1),nb(2)
     if(deg_table_k(ibp,ib).or.deg_table_kp(ibp,ib)) cycle
     U_out(ib,ibp)=cZERO
   enddo
 enddo
 !
end subroutine
