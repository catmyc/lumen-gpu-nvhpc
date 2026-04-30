

!
! License-Identifier: GPL
!
! Copyright (C) 2026 The Lumen Team
!
! Authors (see AUTHORS file for details): Tianxiang Qian
!
! headers
!
!
#include<y_memory.h>
!
!
subroutine RT_transient_absorption_fullq(Xen,Xk,Xq)
 !
 use pars,            ONLY:SP,pi,cZERO,rZERO,schlen,DP,cI
 use stderr,          ONLY:intc
 use parser_m,        ONLY:parser
 use R_lattice,       ONLY:bz_samp,q0_def_norm,d3k_factor
 use electrons,       ONLY:levels,spin,spin_occ
 use LIVE_t,          ONLY:live_timing
 use vec_operate,     ONLY:v_norm,v_rotate
 use RT_control,      ONLY:RT_apply,CARR_RT_IO_t
 use YPP_real_time,   ONLY:RT_conf,RT_time,TRabsDIP_dir,TRabsWHAT,TRabsDIP_plane,&
&                          TRabs_RES_left,TRabs_RES_right,TRabsMODE,TRabs_E,Epsilon_ij,&
&                          TRabs_lEPS,TRabs_EPS_label,TRabs_Exc_Pol,TRabs_Exc
 use YPPm,            ONLY:DIPs,EXCITONS_n_user_states,BS_E
 use X_m,             ONLY:global_gauge
 use IO_m,            ONLY:LOG
 use BS,              ONLY:BS_bands,BS_K_dim,BS_H_dim
 use BS_solvers,      ONLY:BSS_n_eig
 use frequency,       ONLY:w_samp
 use parallel_int,    ONLY:PARALLEL_global_indexes,PP_redux_wait,PARALLEL_index
 use parallel_m,      ONLY:PAR_COM_DIPk_ibz_INDEX,PAR_COM_DIPk_ibz_A2A,PP_indexes,PP_indexes_reset
 use real_time,       ONLY:RT_bands
 use stderr,          ONLY:STRING_match,STRING_same,STRING_remove
 use com,             ONLY:msg
 use interpolate,     ONLY:INTERPOLATE_is_quiet
 use y_memory_alloc
 !
 implicit none
 !
 type(levels)      :: Xen
 type(bz_samp)     :: Xk,Xq
 !
 ! Work space 
 !
 type(w_samp)            :: W_bss
 integer                 :: N_cv_trans,N_cc_trans,N_vv_trans,N_cc_vv_trans,N_trans,N_trans_real,i_T,io_err,i_trans,i_shift,&
&                           nb(2),N_DIP_dirs,i_dir,j_dir,N_res,N_files,DIP_dir_table(3),ic,jc,iq
 real(SP)                :: DIP_dir(3,3),Co,Time,min_exc_E
 complex(SP)             :: diam(3,3)
 logical                 :: l_BS,l_ABS,l_EQ,l_neq_exc,warn
 character(2)            :: label
 character(schlen)       :: ofile(20)
 type(PP_indexes)        :: PX_bs,PX_ip
 !
 call section("+","Transient Optical Properties with Full Qpoints")

 ! only work for TDA
 if (BS_K_dim(1)>0 .and. BS_H_dim/=BS_K_dim(1)) then
   call warning("TR-optical properties implemented only for TDA BSE")
   return
 endif
 
 ! Dimensions, Constant, Logicals and allocs
 !
 ! ...logicals
 l_BS      = BS_K_dim(1)> 0
 !
 
 l_ABS     = STRING_match(TRabsWHAT,"abs")
 ! ...transitions
 !
 l_neq_exc = STRING_match(TRabsMODE,"inter-exc") .and. EXCITONS_n_user_states>0 .and. l_BS
 l_EQ      = STRING_match(TRabsMODE,"eq")
 !
 warn=.true.
 ! Pre-setup of carrier components and Time evolution parameters
 !



 if(.not.l_neq_exc) call RT_apply(DIPs%ib,Xen,Xk,IO_COM=LOG,TIMES_ONLY=.TRUE.)
 !

 ! Setup of Time-range & Report
 !

 !
 if (l_neq_exc) then
   if(TRabs_Exc(1)<=0) TRabs_Exc(1)=1
   if(TRabs_Exc(2)==0) TRabs_Exc(2)=BSS_n_eig
   if(TRabs_Exc(2)> BSS_n_eig) then
     TRabs_Exc(2)=BSS_n_eig
     call warning(" Number of excitons in the sum reduced to"//trim(intc(BSS_n_eig)))
   endif
   RT_conf%T_n_steps=1
 endif
 !
 !  |   | <- RT_bands(2)
 !  |   |
 !  |   |
 !  |   |
 !  |x  | <- nbm
 !  |x  |
 !  |xxx| <- nbf
 !  |xxx|
 !  |xxx|
 !  |xxx| <- RT_bands(1)
 !
 ! cv ( RT_bands(1) - nbm ) -> ( nbf+1 - RT_bands(2) )
 ! vv ( RT_bands(1) - nbf ) -> ( same )
 ! cc ( nbm+1 - RT_bands(2) ) -> ( same )
 !
 if (l_neq_exc) then
   DIPs%ib =BS_bands
   !DIPs%bands_ordered=.false.
   N_cv_trans=TRabs_Exc(2)-TRabs_Exc(1)+1
 else if (l_BS) then
   DIPs%ib   =BS_bands
   N_cv_trans=BSS_n_eig
 else
   DIPs%ib   =RT_bands
   N_cv_trans=(RT_bands(2)-Xen%nbf(1))*(Xen%nbm(1)-RT_bands(1)+1)*Xk%nbz
 endif
 label="IP"
 if (l_BS) label="BS"
 N_vv_trans=(Xen%nbf(1)-RT_bands(1)+1)*(Xen%nbf(1)-RT_bands(1)+1)*Xk%nbz
 N_cc_trans=(RT_bands(2)-Xen%nbm(1))*(RT_bands(2)-Xen%nbm(1))*Xk%nbz
 nb=(/Xen%nbf(1),Xen%nbm(1)/)
 !
 N_trans=0
 N_cc_vv_trans=0
 N_trans=N_cv_trans
 N_trans=N_trans+N_cc_vv_trans
 call PP_indexes_reset(PX_bs)
 call PP_indexes_reset(PX_ip)
 if (l_BS) then
   call PARALLEL_index(PX_bs,(/N_cv_trans/))
   call PARALLEL_index(PX_ip,(/N_cc_vv_trans/))
 else
   call PARALLEL_index(PX_ip,(/N_trans/))
 endif
 !

 if (l_neq_exc) then
    call msg('s','[TR-OBS] EXC-EXC  transitions :',N_cv_trans)
 else
    call msg('s','[TR-OBS] cv  (EQ) transitions :',N_cv_trans)
 endif

 call msg('s','[TR-OBS] Total    transitions :',N_trans)
 !
 Co=real(spin_occ)/(2._SP*pi)**3*d3k_factor*4._SP*pi
 !
 ! Par Setup
 !
 call PARALLEL_global_indexes(Xen,Xk,Xq," ",RESET=.TRUE.)
 call PARALLEL_global_indexes(Xen,Xk,Xq,"DIPOLES",Dip=DIPs)
 !
 ! Dipoles...
 !------------
 !
 ! ... EPS_ij components
 do i_dir=1,3
   do j_dir=1,3
     TRabs_lEPS(i_dir,j_dir)=STRING_match(TRabsDIP_plane,TRabs_EPS_label(i_dir,j_dir))
     if (STRING_match(TRabsDIP_plane,"all"))  TRabs_lEPS(i_dir,j_dir)=.TRUE.
   enddo
 enddo

 if (STRING_same(TRabsDIP_plane,"none"))  TRabs_lEPS(1,1)=.TRUE.

 !
 ! ... # of DIPOLE directions to compute
 N_DIP_dirs=0
 DIP_dir_table=0
 do i_dir=1,3
   if (any(TRabs_lEPS(i_dir,:)).or.any(TRabs_lEPS(:,i_dir))) then
     N_DIP_dirs=N_DIP_dirs+1
     DIP_dir_table(N_DIP_dirs)=i_dir
   endif
 enddo
 !
 ! ... computing directions
 DIP_dir=rZERO
 call msg('s','Creating '//trim(TRabsDIP_plane)//' related dipole directions')
 call msg('s','Dipole direction seed (defines `x` axis)',TRabsDIP_dir)
 if (l_neq_exc) call msg('s','Exciton polarization ',TRabs_Exc_Pol)
 !
 TRabsDIP_dir=TRabsDIP_dir/v_norm( TRabsDIP_dir )
 if (trim(global_gauge)=='length'  ) TRabsDIP_dir=TRabsDIP_dir !*q0_def_norm
 !
 do i_dir=1,N_DIP_dirs
   if (DIP_dir_table(i_dir)==1) DIP_dir(i_dir,:)=TRabsDIP_dir
   if (DIP_dir_table(i_dir)==2) call v_rotate("xy",-pi/2._SP,TRabsDIP_dir,v_out=DIP_dir(i_dir,:))
   if (DIP_dir_table(i_dir)==3) call v_rotate("xz",-pi/2._SP,TRabsDIP_dir,v_out=DIP_dir(i_dir,:))
 enddo
 !
 ! ... I/O
 call DIPOLE_IO(Xk,Xen,DIPs,'read',io_err,'DIP')
 if (io_err/=0) return
 !
 if (l_neq_exc.and.DIPs%bands_ordered) &
 &  call error(" Dipoles database must be generated with bands_ordered=.false. for inter-exciton transitions")
 !



 min_exc_E=minval(real(BS_E)) ! I suppose the BSE eigenvalues are real
 call excitons_read(Xk,Xk,Xen,Xen,1,"clean",warn,io_err)
   !！Xq%nibz
 do iq=2,2 
    call excitons_read(Xk,Xk,Xen,Xen,iq,"check",warn,io_err)
    if (io_err/=0) then
      call excitons_read(Xk,Xk,Xen,Xen,iq,"clean",warn,io_err)
      cycle
    endif
    call excitons_read(Xk,Xk,Xen,Xen,iq,"eigenvalues",warn,io_err) 
    write(*,*) minval(real(BS_E)) 
    min_exc_E=min(min_exc_E,minval(real(BS_E))) ! I suppose the BSE eigenvalues are real
    call excitons_read(Xk,Xk,Xen,Xen,iq,"clean",warn,io_err)
 enddo
 write(*,*) min_exc_E
 call excitons_read(Xk,Xk,Xen,Xen,1,"check",warn,io_err)
 call excitons_read(Xk,Xk,Xen,Xen,1,"eigenvalues",warn,io_err)
 call excitons_read(Xk,Xk,Xen,Xen,1,"eigenvectors",warn,io_err)



 ! Allocations
 ! try q loop
 ! ... Residuals 
 N_res=1
 allocate(TRabs_RES_left  (N_trans*N_res,N_DIP_dirs,2),  &
 & stat=MEM_err,errmsg=MEM_msg)
    if (     allocated(TRabs_RES_left )) &
 & call MEM_count("TRabs_RES_left ",TRabs_RES_left )
    if (.not.allocated(TRabs_RES_left )) &
 & call MEM_error("TRabs_RES_left ") ! (BSE/IP or BSE/EXC, i_dir , Res/delta_Res)
 allocate(TRabs_RES_right (N_trans*N_res,N_DIP_dirs,2),  &
 & stat=MEM_err,errmsg=MEM_msg)
    if (     allocated(TRabs_RES_right)) &
 & call MEM_count("TRabs_RES_right",TRabs_RES_right)
    if (.not.allocated(TRabs_RES_right)) &
 & call MEM_error("TRabs_RES_right")
 !
 ! ... Energies
 N_res=1
 allocate(TRabs_E (N_trans*N_res),  &
 & stat=MEM_err,errmsg=MEM_msg)
    if (     allocated(TRabs_E)) &
 & call MEM_count("TRabs_E",TRabs_E)
    if (.not.allocated(TRabs_E)) &
 & call MEM_error("TRabs_E")
 !
 ! ... Observables 
 if (l_ABS) then
   allocate(Epsilon_ij (RT_conf%W_n_steps,3,3),  &
 & stat=MEM_err,errmsg=MEM_msg)
    if (     allocated(Epsilon_ij)) &
 & call MEM_count("Epsilon_ij",Epsilon_ij)
    if (.not.allocated(Epsilon_ij)) &
 & call MEM_error("Epsilon_ij") 
 endif

 !
 ! Frequency setup
 !
 W_bss%er=RT_conf%X_W_range
 W_bss%n_freqs=RT_conf%W_n_steps
 W_bss%per_memstps=100._SP
 W_bss%dr=RT_conf%damp_factor
 !
 call FREQUENCIES_setup(W_bss)
 !
 ! Output (init)
 ofile=" "
 n_files=0
 call RT_Trabs_output("init",label,ofile,N_files,W_bss,0._SP)
 !
 ! Output (open)
 call RT_Trabs_output("open","all",ofile,N_files,W_bss,0._SP)
 !
 Time=0._SP
 !
 do i_T=1,RT_conf%T_n_steps
   !
   if (.not.allocated(Xen%df)) &
 & call MEM_free("Xen%df",int(-1,KIND=IPL))
    if (     allocated(Xen%df)) &
 & call MEM_free("Xen%df",size(Xen%df,KIND=IPL))
    if (     allocated(Xen%df)) &
 & deallocate(Xen%df)
   !
   !
   if (i_T==1.and..not.l_neq_exc)  then
     call live_timing('Transient '//trim(TRabsWHAT),RT_conf%T_n_steps)
     INTERPOLATE_is_quiet=.TRUE.
   endif
   !
   TRabs_E        =rZERO
   TRabs_RES_left =cZERO
   TRabs_RES_right=cZERO
   if (l_ABS ) Epsilon_ij=cZERO
   diam           =cZERO
   !
   N_trans_real=0
   if (l_BS) then
     ! Inter and intra excitons transitions
     if(      l_neq_exc         ) call RT_TRabs_residuals("EXC",N_trans_real,N_DIP_dirs,DIP_dir,Xen,Xk,nb,l_EQ)
   endif
   !
   ! 
   call PP_redux_wait(TRabs_RES_right,COMM=PAR_COM_DIPk_ibz_INDEX%COMM)
   call PP_redux_wait(TRabs_RES_left,COMM=PAR_COM_DIPk_ibz_A2A%COMM)
   call PP_redux_wait(TRabs_RES_left,COMM=PAR_COM_DIPk_ibz_INDEX%COMM)
   call PP_redux_wait(TRabs_RES_right,COMM=PAR_COM_DIPk_ibz_A2A%COMM)
   !
   do ic=1,N_DIP_dirs
     do jc=1,N_DIP_dirs
       if (l_ABS) then
         if (l_neq_exc)                call build_up_eps_ij("EPS-EXC",ic,jc)
       endif
     enddo
   enddo
   !
   if (l_ABS)  call PP_redux_wait(Epsilon_ij)
   !
   if (trim(global_gauge)=='length'  ) Epsilon_ij = Epsilon_ij !/ q0_def_norm**2
 
   !
   ! Output (write)
   !
   if (.not.l_neq_exc) then
     call live_timing(steps=1)
     call RT_Trabs_output("write",label,ofile,N_files,W_bss,Time)
   else
     call RT_Trabs_output("write",label,ofile,N_files,W_bss,0._SP)
   endif
   !
 enddo
 !
 if (.not.l_neq_exc) call live_timing()
 INTERPOLATE_is_quiet=.FALSE.
 !
 ! Output (close)
 call RT_Trabs_output("close",label,ofile,N_files,W_bss,0._SP)
 !
 ! Free...
 if (.not.allocated(Epsilon_ij)) &
 & call MEM_free("Epsilon_ij",int(-1,KIND=IPL))
    if (     allocated(Epsilon_ij)) &
 & call MEM_free("Epsilon_ij",size(Epsilon_ij,KIND=IPL))
    if (     allocated(Epsilon_ij)) &
 & deallocate(Epsilon_ij)
 if (.not.allocated(TRabs_E)) &
 & call MEM_free("TRabs_E",int(-1,KIND=IPL))
    if (     allocated(TRabs_E)) &
 & call MEM_free("TRabs_E",size(TRabs_E,KIND=IPL))
    if (     allocated(TRabs_E)) &
 & deallocate(TRabs_E)
 if (.not.allocated(TRabs_RES_left)) &
 & call MEM_free("TRabs_RES_left",int(-1,KIND=IPL))
    if (     allocated(TRabs_RES_left)) &
 & call MEM_free("TRabs_RES_left",size(TRabs_RES_left,KIND=IPL))
    if (     allocated(TRabs_RES_left)) &
 & deallocate(TRabs_RES_left)
 if (.not.allocated(TRabs_RES_right)) &
 & call MEM_free("TRabs_RES_right",int(-1,KIND=IPL))
    if (     allocated(TRabs_RES_right)) &
 & call MEM_free("TRabs_RES_right",size(TRabs_RES_right,KIND=IPL))
    if (     allocated(TRabs_RES_right)) &
 & deallocate(TRabs_RES_right)
 !
 call live_timing()
 !
 contains
   !
   subroutine build_up_eps_ij(what,I,J)
     character(*) :: what
     integer      :: I,J
     !
     logical      :: l_velocity_procedure
     complex(SP)  :: RES,GF(W_bss%n_freqs)
     complex(DP)  :: ACC(W_bss%n_freqs)
     ACC=0._DP
     i_dir=DIP_dir_table(I)
     j_dir=DIP_dir_table(J)
     if (.not.TRabs_lEPS(i_dir,j_dir)) return
     !
     l_velocity_procedure = trim(global_gauge)=="velocity" 
     !
     if ( index(what,"EXC")>0 ) then
       i_shift=0
       if(l_EQ) i_shift=BSS_n_eig
       do i_trans=i_shift+1,i_shift+TRabs_Exc(2)-TRabs_Exc(1)+1
         if (.not.PX_bs%element_1D(i_trans-i_shift)) cycle
         RES=Co*( TRabs_RES_right(i_trans,I,1)*TRabs_RES_left(i_trans,J,1) )
         if(RES==cZERO) cycle
         ! ANTI-RES part to be coded for EPS-BS.
         if ( index(what,"EPS")>0 ) then
           if (l_velocity_procedure) then
             ! This is a direct expression for the epsilon after removing the two terms 1/w2 and 1/w
             Epsilon_ij(:,i_dir,j_dir)=Epsilon_ij(:,i_dir,j_dir) &
             &                          -RES/(W_bss%p(:)-TRabs_E(i_trans))/TRabs_E(i_trans)**2
           else
             Epsilon_ij(:,i_dir,j_dir)=Epsilon_ij(:,i_dir,j_dir)-RES/(W_bss%p(:)-TRabs_E(i_trans))
           endif
           if (ic==jc .and. global_gauge=="velocity") diam(ic,jc)=diam(ic,jc)+RES/TRabs_E(i_trans)
         endif
       enddo
     endif
   end subroutine
   !
end subroutine RT_transient_absorption_fullq
