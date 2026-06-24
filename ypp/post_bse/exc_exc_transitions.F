!
! License-Identifier: GPL
!
! Copyright (C) 2026 The Lumen Team
!
! Authors (see AUTHORS file for details): TQ
!
! headers
!
!
#include<y_memory.h>
!
!
subroutine exc_exc_transitions(Xen,Xk,Xq)
 !
 use pars,            ONLY:SP,pi,cZERO,rZERO,schlen,DP,cI,cONE
 use stderr,          ONLY:intc
 use parser_m,        ONLY:parser
 use R_lattice,       ONLY:bz_samp,q0_def_norm,d3k_factor
 use D_lattice,       ONLY:nsym
 use electrons,       ONLY:levels,spin,spin_occ,n_sp_pol,n_bands,n_spinor
 use LIVE_t,          ONLY:live_timing
 use vec_operate,     ONLY:v_norm,v_rotate
 use ALLOC,           ONLY:DIPOLE_ALLOC_elemental
 use YPP_post_bse,    ONLY:PB_conf,DIP_plane,Def_DIP_dir,&
&                          RES_left,RES_right,exc_exc_E,Epsilon_ij,&
&                          logi_EPS,EPS_label,Single_Exc_Pol,Exc_Range,BS_mat_q,&
&                          Ini_Exc_cut,Fin_Exc_cut,Zeroing_Disconnected_cut
 use YPPm,            ONLY:DIPs,BS_E,BS_R_left,BS_R_right,EXCITONS_user_indexes,EXCITONS_n_user_states
 use X_m,             ONLY:global_gauge
 use IO_m,            ONLY:LOG,OP_RD,DUMP,REP
 use IO_int,          ONLY:io_control
 use BS,              ONLY:BS_bands,BS_K_dim,BS_H_dim
 use BS_solvers,      ONLY:BSS_n_eig,BS_mat
 use frequency,       ONLY:w_samp
 use parallel_int,    ONLY:PARALLEL_global_indexes,PP_redux_wait,PARALLEL_index
 use parallel_m,      ONLY:PAR_COM_DIPk_ibz_INDEX,PAR_COM_DIPk_ibz_A2A,PP_indexes,PP_indexes_reset
 use wave_func,       ONLY:io_WF_phases,WF_phases_b_map,states_to_load
 use stderr,          ONLY:STRING_match,STRING_same
 use com,             ONLY:msg
 use functions,       ONLY:boltzman_f
 use units,           ONLY:HA2EV
 use DIPOLES,         ONLY:eval_OVERLAPS,DIP_S
 use interfaces,      ONLY:EXC_WF_symm_qpoint
 use IO_int,          ONLY:IO_and_Messaging_switch
 use parallel_m,      ONLY:PAR_IND_DIPk_ibz,PAR_DIPk_nibz,PAR_COM_DIPk_ibz_A2A,&
&                         PAR_IND_CON_BANDS_DIP,PAR_IND_VAL_BANDS_DIP,par_dipk_bz_index
 use parallel_int,    ONLY:PP_redux_wait,PARALLEL_global_indexes,PARALLEL_WF_distribute,PARALLEL_WF_index
 use y_memory_alloc
 !
 implicit none
 !
 type(levels)      :: Xen
 type(bz_samp)     :: Xk,Xq
 !
 ! Work space 
 !
 complex(SP), allocatable :: Epsilon_ij_sum(:,:,:)
 integer ,allocatable    :: BS_E_degs(:),S_index(:)
 real(SP),allocatable    :: Ress(:)
 type(w_samp)            :: W_bss
 integer                 :: N_trans,i_T,io_err,i_trans,&
&                           N_DIP_dirs,i_dir,j_dir,N_res,DIP_dir_table(3),ic,jc,iq_ibz,i_l_refer,q_start,q_finish,&
&                           sstep,i_star,iq_s,iq_bz,il,ID_phases,l_range(2),io_err_Overlaps
 real(SP)                :: DIP_dir(3,3),Co,min_exc_E,N_lq,N_sum
 complex(SP)             :: diam(3,3),DIP_f
 logical                 :: warn,l_exciton_distribution,l_single_exciton,IniExccut_mode,l_Gradient_A
 character(6)            :: DIP_kind
 type(PP_indexes)        :: PX_bs

 !
 ! diam may for real chi just wait
 call section("+","Transient Optical Properties with Full Qpoints")

 ! only work for TDA
 if (BS_K_dim(1)>0 .and. BS_H_dim/=BS_K_dim(1)) then
   call warning("TR-optical properties implemented only for TDA BSE")
   return
 endif
 ! Dimensions, Constant, Logicals and allocs
 !
 ! ...logicals
 warn=.true.
 call parser("IniExccut", IniExccut_mode)
 call parser("SingleExcPol", l_single_exciton)
 call parser("GradientA", l_Gradient_A)
 eval_OVERLAPS = .true.
 ! ...transitions
 !
 !
 N_sum = 0
 q_start = 1
 q_finish = Xq%nibz
 !
 ! map k and q
 call k_build_up_BZ_tables(Xq)
 call k_build_up_BZ_tables(Xk)
 !
 call build_inverse_BS_eh_table_from_BSS_table(Xk%nbz)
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
 !
 ! Setup of Report
 !
 if (.not. l_single_exciton) then
   !
   ! find lowest exciton energy for bolzman
   min_exc_E=minval(real(BS_E)) ! I suppose the BSE eigenvalues are real
   call excitons_read(Xk,Xk,Xen,Xen,1,"clean",warn,io_err)
   !
   if (nsym>1) then
     !
     ! get D matrix of each k in ibz, also for each c-cp and v-vp in bse
     call WF_phase_matrices(Xen,Xk,BS_bands,(/1,Xk%nibz/))
     !
     ! Here is preparations for EXC_WF_symm_qpoint
     ! following quik read to get ID_phases and some maps
     !
     ! 1. WF_phases_b_map
     YAMBO_ALLOC(WF_phases_b_map,(BS_bands(1):BS_bands(2),Xk%nibz,n_sp_pol,2))
     call io_control(ACTION=OP_RD,COM=REP,SEC=(/1,2/),MODE=DUMP,ID=ID_phases)
     io_err=io_WF_phases(BS_bands,0,0,0,ID_phases,(/0,0,0,0,0/))
     if (io_err/=0) call error("phase matrices not found. Please generate them")
     !
   endif
   !
   do iq_ibz=2,Xq%nibz 
     call excitons_read(Xk,Xk,Xen,Xen,iq_ibz,"check",warn,io_err)
     if (io_err/=0) then
       call excitons_read(Xk,Xk,Xen,Xen,iq_ibz,"clean",warn,io_err)
       cycle
     endif
     call excitons_read(Xk,Xk,Xen,Xen,iq_ibz,"eigenvalues",warn,io_err) 
     min_exc_E=min(min_exc_E,minval(real(BS_E))) ! I suppose the BSE eigenvalues are real
     call excitons_read(Xk,Xk,Xen,Xen,iq_ibz,"clean",warn,io_err)
   enddo
 else
   min_exc_E=minval(real(BS_E)) ! I suppose the BSE eigenvalues are real
 endif
 !
 !
 if(Exc_Range(1)<=0) Exc_Range(1)=1
 if(Exc_Range(2)==0) Exc_Range(2)=BSS_n_eig
 if(Exc_Range(2)> BSS_n_eig) then
   Exc_Range(2)=BSS_n_eig
   call warning(" Number of excitons in the sum reduced to"//trim(intc(BSS_n_eig)))
 endif
 !
 DIPs%ib =BS_bands
 !
 Co=real(spin_occ)/(2._SP*pi)**3*d3k_factor*4._SP*pi
 !
 ! Par Setup
 !
 if (.not. allocated(par_dipk_bz_index)) then
   call PARALLEL_global_indexes(Xen,Xk,Xq," ",RESET=.TRUE.)
   call PARALLEL_global_indexes(Xen,Xk,Xq,"DIPOLES",Dip=DIPs)
 endif
 !
 ! Dipoles...
 !------------
 !
 ! ... EPS_ij components, which written in input gives true
 do i_dir=1,3
   do j_dir=1,3
     logi_EPS(i_dir,j_dir)=STRING_match(DIP_plane,EPS_label(i_dir,j_dir))
     if (STRING_match(DIP_plane,"all"))  logi_EPS(i_dir,j_dir)=.TRUE.
   enddo
 enddo
 if (STRING_same(DIP_plane,"none"))  logi_EPS(1,1)=.TRUE.
 !
 ! ... # of DIPOLE directions to compute
 ! N_DIP_dirs number 1-3
 N_DIP_dirs=0
 DIP_dir_table=0
 do i_dir=1,3
   if (any(logi_EPS(i_dir,:)).or.any(logi_EPS(:,i_dir))) then
     N_DIP_dirs=N_DIP_dirs+1
     DIP_dir_table(N_DIP_dirs)=i_dir
   endif
 enddo
 !
 ! ... computing directions
 DIP_dir=rZERO
 call msg('s','Creating '//trim(DIP_plane)//' related dipole directions')
 call msg('s','Dipole direction seed (defines `x` axis)',Def_DIP_dir)
 if (l_single_exciton) call msg('s','Exciton polarization ',Single_Exc_Pol)
 !
 Def_DIP_dir=Def_DIP_dir/v_norm( Def_DIP_dir )
 !
 !
 do i_dir=1,N_DIP_dirs
   if (DIP_dir_table(i_dir)==1) DIP_dir(i_dir,:)=Def_DIP_dir
   if (DIP_dir_table(i_dir)==2) call v_rotate("xy",-pi/2._SP,Def_DIP_dir,v_out=DIP_dir(i_dir,:))
   if (DIP_dir_table(i_dir)==3) call v_rotate("xz",-pi/2._SP,Def_DIP_dir,v_out=DIP_dir(i_dir,:))
 enddo
 !
 ! ... I/O
 call DIPOLE_IO(Xk,Xen,DIPs,'read',io_err,'DIP')
 if (io_err/=0)  call error(" Dipoles not found")
 !
 if (DIPs%bands_ordered) &
 &  call error(" Dipoles need with bands_ordered=.false. for inter-exciton transitions")
 !
 if (l_single_exciton) call fix_exciton_dipole(DIP_kind,DIP_dir,DIP_f,Xen,Xk)
 !
 !-----get phase fixing
 if (l_Gradient_A) then
   ! temperaly use DIPs%ib
   DIPs%ib(1)=1
   ! only read
   io_err_Overlaps=-1
   if (eval_OVERLAPS) then
     call OVERLAPS_IO(Xk,Xen,Dips,'check',io_err_Overlaps,'DIP')
     if (io_err_Overlaps/=0)  then
       call error(" Overlaps not found")
     else
       call OVERLAPS_IO(Xk,Xen,DIPs,'read',io_err_Overlaps,'DIP')
     endif
   endif
   !
   call load_qr_allk(Xen,Xk,Dips%ib(2),max(Zeroing_Disconnected_cut,0.001/HA2EV))
   !
   call DIPOLE_ALLOC_elemental('DIP_S')
   !
   DIPs%ib =BS_bands
 endif ! phase fixing
 !
 !
 ! Range for the initial state
 if (l_single_exciton) then
   l_range= (/EXCITONS_user_indexes(1),EXCITONS_user_indexes(1)/)
 else
   l_range= (/1,BSS_n_eig/)
 endif
 !
 ! Allocations
 !
 ! ... Residuals 
 N_res=1
 YAMBO_ALLOC(RES_left,(BSS_n_eig*N_res,N_DIP_dirs,2)) ! (BSE/IP or BSE/EXC, i_dir , Res/delta_Res)
 YAMBO_ALLOC(RES_right,(BSS_n_eig*N_res,N_DIP_dirs,2)) ! (BSE/IP or BSE/EXC, i_dir , Res/delta_Res)
 !
 ! ... Energies
 N_res=1
 YAMBO_ALLOC(exc_exc_E,(BSS_n_eig*N_res))
 !
 ! ... Observables
 YAMBO_ALLOC(Epsilon_ij,(PB_conf%W_n_steps,3,3))
 YAMBO_ALLOC(Epsilon_ij_sum,(PB_conf%W_n_steps,3,3))
 Epsilon_ij_sum=cZERO
 !
 ! ... BS_mat_q to store rotated wave functions of exciton
 YAMBO_ALLOC(BS_mat_q,(BS_H_dim,BSS_n_eig))
 !
 ! ... S_index for EXC_WF_symm_qpoint, exactly it does not need to work here
 YAMBO_ALLOC(S_index,(BSS_n_eig))
 do il=1,BSS_n_eig
   S_index(il)=il
 enddo
 !
 !
 ! Frequency setup
 !
 W_bss%er=PB_conf%X_W_range
 W_bss%n_freqs=PB_conf%W_n_steps
 W_bss%per_memstps=100._SP
 W_bss%dr=PB_conf%damp_factor
 call FREQUENCIES_setup(W_bss)
 !
 !
 !
 if (l_single_exciton) q_finish = 1
 !
 ! loop on iq in ibz
 do iq_ibz=q_start,q_finish 
   call section('=','Transient Optical Properties @q'//trim(intc(iq_ibz)))
   !
   if (.not. l_single_exciton) then
     call excitons_read(Xk,Xk,Xen,Xen,iq_ibz,"check",warn,io_err)
     call excitons_read(Xk,Xk,Xen,Xen,iq_ibz,"eigenvalues",warn,io_err)
     call excitons_read(Xk,Xk,Xen,Xen,iq_ibz,"eigenvectors",warn,io_err)
   endif
   !
   ! loop for is symmetry
   do i_star=1,Xq%nstar(iq_ibz)  !Xq%nstar(iq_ibz)
     !
     iq_s=Xq%star(iq_ibz,i_star)
     iq_bz = Xq%k_table(iq_ibz,iq_s)
     call msg("s","istar is",i_star)
     call msg("s","index in full bz is",iq_bz)
     BS_mat_q=cZERO
     ! Rotate Avck for q symmetry
     if (iq_s /= 1) then 
       call EXC_WF_symm_qpoint(Xk,Xq,1,BSS_n_eig,iq_ibz,iq_s,1,ID_phases,S_index,BS_mat_q,.true.)
     else 
       BS_mat_q(:,1:BSS_n_eig) = BS_mat(:,1:BSS_n_eig)
     endif
     !
     ! loop for il exciton, i.e.  range for the initial state
     do i_l_refer=l_range(1),l_range(2)
       exc_exc_E        =rZERO
       RES_left =cZERO
       RES_right=cZERO
       Epsilon_ij=cZERO
       diam           =cZERO
       if (IniExccut_mode) then
         if ((real(BS_E(i_l_refer))-min_exc_E) > Ini_Exc_cut) exit
       endif
       if (l_single_exciton) then
         N_lq=1
       else
         N_lq=boltzman_f(real(BS_E(i_l_refer))-min_exc_E)
       endif
       !
       if (N_lq<1.E-3) exit
       !
       call msg("s","starting exciton state is",i_l_refer)
       ! 
       N_sum = N_sum + N_lq
       call msg("s","N is",N_lq)
       !
       ! Range for the final state 
       do il = Exc_Range(1), Exc_Range(2)
         if ( real(BS_E(il)) - real(BS_E(i_l_refer)) < -Fin_Exc_cut) then
           Exc_Range(1) = il+1
         else if ( real(BS_E(il)) - real(BS_E(i_l_refer)) > Fin_Exc_cut) then
           Exc_Range(2) = il
           exit
         endif
         if (il == BSS_n_eig) Exc_Range(2) = il
       enddo
       !
       N_trans=Exc_Range(2)-Exc_Range(1)+1
       call msg('s','[TR-OBS] EXC-EXC  transitions :',N_trans)
       call PP_indexes_reset(PX_bs)
       call PARALLEL_index(PX_bs,(/N_trans/))
       ! Inter and intra excitons transitions
       !
       call exc_exc_residuals(N_DIP_dirs,DIP_dir,DIP_dir_table,Xen,Xk,iq_ibz,iq_s,iq_bz,i_l_refer)
       !
       ! 
       call PP_redux_wait(RES_right,COMM=PAR_COM_DIPk_ibz_INDEX%COMM)
       call PP_redux_wait(RES_left,COMM=PAR_COM_DIPk_ibz_A2A%COMM)
       call PP_redux_wait(RES_left,COMM=PAR_COM_DIPk_ibz_INDEX%COMM)
       call PP_redux_wait(RES_right,COMM=PAR_COM_DIPk_ibz_A2A%COMM)
       !
       do ic=1,N_DIP_dirs
         do jc=1,N_DIP_dirs
           call build_up_eps_ij(ic,jc)
         enddo
       enddo
       !
       call PP_redux_wait(Epsilon_ij)
       ! check
       if (trim(global_gauge)=='length'  ) Epsilon_ij = Epsilon_ij !/ q0_def_norm**2
       !
       ! sum up
       Epsilon_ij_sum(:,:,:)=Epsilon_ij_sum(:,:,:) + N_lq*Epsilon_ij(:,:,:)
       !
       ! write down of each q
       Epsilon_ij(:,:,:)= N_lq*Epsilon_ij(:,:,:)
       call EPS_output('single',iq_bz,i_l_refer)
       !
     enddo !i_l_refer
   enddo !istar
   !
   call excitons_read(Xk,Xk,Xen,Xen,iq_ibz,"clean",warn,io_err)
   !
 enddo !iq
 !
 ! OUTPUT the sum for the case with all q-points
 !
 if (.not.l_single_exciton) call EPS_output('sum',0,0)
 !
 call msg("s","N_sum is",N_sum)
 !
 ! Free...
 YAMBO_FREE(S_index)
 YAMBO_FREE(WF_phases_b_map)
 YAMBO_FREE(BS_mat_q)
 YAMBO_FREE(Epsilon_ij_sum)
 YAMBO_FREE(Epsilon_ij)
 YAMBO_FREE(exc_exc_E)
 YAMBO_FREE(RES_left)
 YAMBO_FREE(RES_right)
 !
 call live_timing()
 !
 contains
   !
   subroutine build_up_eps_ij(I,J)
     integer      :: I,J
     !
     logical      :: l_velocity_procedure
     complex(SP)  :: RES
     i_dir=DIP_dir_table(I)
     j_dir=DIP_dir_table(J)
     if (.not.logi_EPS(i_dir,j_dir)) return
     !
     l_velocity_procedure = trim(global_gauge)=="velocity" 
     !
       do i_trans=1,Exc_Range(2)-Exc_Range(1)+1
         if (.not.PX_bs%element_1D(i_trans)) cycle
         RES=Co*( RES_right(i_trans,I,1)*RES_left(i_trans,J,1) )
         if(RES==cZERO) cycle
         ! ANTI-RES part to be coded for EPS-BS.
           if (l_velocity_procedure) then
             ! This is a direct expression for the epsilon after removing the two terms 1/w2 and 1/w
             Epsilon_ij(:,i_dir,j_dir)=Epsilon_ij(:,i_dir,j_dir) &
             &                          -RES/(W_bss%p(:)-exc_exc_E(i_trans))/exc_exc_E(i_trans)**2
           else
             Epsilon_ij(:,i_dir,j_dir)=Epsilon_ij(:,i_dir,j_dir)-RES/(W_bss%p(:)-exc_exc_E(i_trans))
           endif
           if (ic==jc .and. global_gauge=="velocity") diam(ic,jc)=diam(ic,jc)+RES/exc_exc_E(i_trans)
       enddo
   end subroutine
   !
   subroutine EPS_output(mode,siq,sil)
     use com,                ONLY:of_open_close
     !
     character(len=*), intent(in) :: mode
     character(schlen)       :: filename(3,3),headers(3)
     real(SP)                :: values(3)
     integer                 :: siq,sil
     !
     headers(1)="E [eV]"
     headers(2)="Im eps"
     headers(3)="Re eps"
     ! give filename
     do i_dir=1,3
       do j_dir=1,3
         if (.not.logi_EPS(i_dir,j_dir)) cycle
         select case (trim(mode))
         case ("sum")
           filename(i_dir,j_dir) = "YPP-TR_eps_sumq_" // trim(EPS_label(i_dir,j_dir))
         case ("single")
           filename(i_dir,j_dir) = "YPP-TR_eps_single_" // trim(EPS_label(i_dir,j_dir))&
&          // "_q" // trim(intc(siq)) // "_l" // trim(intc(sil))
         end select
       enddo
     enddo
     ! open and give headers
     do i_dir=1,3
       do j_dir=1,3
         if (.not.logi_EPS(i_dir,j_dir)) cycle
         call of_open_close(filename(i_dir,j_dir),'ot')
         call msg("o "//trim(filename(i_dir,j_dir)),'#')
         call msg("o "//trim(filename(i_dir,j_dir)),'#')
         call msg("o "//trim(filename(i_dir,j_dir)),'#',headers,INDENT=0,USE_TABS=.TRUE.)
         call msg("o "//trim(filename(i_dir,j_dir)),'#')
       enddo
     enddo
     ! give values
     do sstep=1,size(W_bss%p)
       values(1) = W_bss%p(sstep)*HA2EV
       do i_dir=1,3
         do j_dir=1,3
           if (.not.logi_EPS(i_dir,j_dir)) cycle
           select case (trim(mode))
           case ("sum")
             values(2) = aimag(Epsilon_ij_sum(sstep,i_dir,j_dir))
             values(3) = real(Epsilon_ij_sum(sstep,i_dir,j_dir))
           case ("single")
             values(2) = aimag(Epsilon_ij(sstep,i_dir,j_dir))
             values(3) = real(Epsilon_ij(sstep,i_dir,j_dir))
           end select
           call msg("o "//trim(filename(i_dir,j_dir)),'',values,INDENT=-2,USE_TABS=.TRUE.)
         enddo
       enddo
     enddo
     ! close
     do i_dir=1,3
       do j_dir=1,3
         if (.not.logi_EPS(i_dir,j_dir)) cycle
         call of_open_close(filename(i_dir,j_dir))
       enddo
     enddo
   end subroutine
   !
end subroutine exc_exc_transitions
