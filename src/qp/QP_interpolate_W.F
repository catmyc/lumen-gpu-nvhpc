!
! License-Identifier: GPL
!
! Copyright (C) 2006 The Yambo Team
!
! Authors (see AUTHORS file for details): AG
!
subroutine QP_interpolate_W(X,Xw,q,mode)
 !
 use pars,          ONLY:SP,pi,zero_dfl,schlen,DP,rZERO
 use com,           ONLY:msg
 use R_lattice,     ONLY:bz_samp,RIM_W_ng,b,k_grid_b,bare_qpg,&
<<<<<<< HEAD
&                        RIM_W_is_diagonal,RIM_W,RIM_W_d,f_coeff,idir,RIM_W_E,&
<<<<<<< HEAD
&                        RIM_id_epsm1_reference,RIM_epsm1,RIM_qpg
=======
=======
&                        RIM_W_is_diagonal,RIM_W,RIM_W_d,f_coeff,idir,RIM_W_E,cut_is_slab,&
>>>>>>> Bugs correction
&                        RIM_id_epsm1_reference,RIM_epsm1,l_graph,RIM_qpg,RIM_W_type
>>>>>>> Implemented interpolation check. Start implementing different head functions interpolations. Please note the code at this point is not working
 use vec_operate,   ONLY:c2a,v_norm
 use X_m,           ONLY:X_ALLOC_elemental,X_mat,X_t
 use frequency,     ONLY:w_samp
 use IO_m,          ONLY:OP_RD_CL,NONE,RD_CL,OP_RD,RD_CL_IF_END,OP_WR_CL,&
&                        deliver_IO_error_message,manage_action,REP,VERIFY
 use IO_int,        ONLY:io_control
 use stderr,        ONLY:intc,STRING_pack,gen_fmt
 use D_lattice,     ONLY:alat,a
 use timing_m,      ONLY:timing
 use cuda_m,        ONLY:have_cuda
 use parallel_m,    ONLY:master_cpu
 use parser_m,      ONLY:parser
 !
#include<memory.h>
 !
 type(X_t)    :: X
 type(w_samp) :: Xw
 type(bz_samp):: q
 character(3) :: mode
 !
 ! Work Space
 !
 integer           :: iq1,ig1,iq2,ig2,iq,ig
 integer           :: nn,idm,igr,igc,ig2max,iomega
 integer           :: idx_q(RIM_W_ng,q%nibz,7),idx_G(RIM_W_ng,q%nibz,7),idx_is(RIM_W_ng,q%nibz,7)
 integer           :: idx_q_2(RIM_W_ng,q%nibz,7),idx_G_2(RIM_W_ng,q%nibz,7),idx_is_2(RIM_W_ng,q%nibz,7)
 real(SP)          :: dummy(2),anis_factor,em1_anis(3)
 complex(DP)       :: f_func(7),dp_dummy(7)
 complex(DP)       :: vX_nn(7,q%nibz,RIM_W_ng,RIM_W_ng,Xw%n_freqs),vX_nnn(7,q%nibz,RIM_W_ng,RIM_W_ng,Xw%n_freqs)
 real(SP)          :: v1(3),r_dum(2)
<<<<<<< HEAD
 real(SP)          :: q_grid_b_rlu(3,2),q_grid_b_iku(3,2),q_grid_b_cc(3,2)
 integer           :: ID, IO_ACT, io_err, ng_save,G_max_ibz(q%nibz), G_max
=======
 real(SP)          :: q_grid_b_rlu(3,3),q_grid_b_iku(3,3),q_grid_b_cc(3,3)
 integer           :: ID, io_err, ng_save,G_max_ibz(q%nibz), G_max
>>>>>>> Start interpolation along three directions. Not finished
 integer, external :: io_X, io_RIM_W
 character(schlen) :: ch_dum,fmt_dum,msg_dum(2)
<<<<<<< HEAD
=======
 logical           :: l_check
>>>>>>> Implemented interpolation check. Start implementing different head functions interpolations. Please note the code at this point is not working
 !
 call timing('RIM-W-coeff',OPR='start')
 !
 YAMBO_ALLOC(f_coeff,(10,RIM_W_ng,RIM_W_ng,q%nibz,Xw%n_freqs))
 !
 call section("+", "RIM-W interpolation")
 !
<<<<<<< HEAD
=======
 call msg("r", trim(RIM_W_type))
 !
<<<<<<< HEAD
>>>>>>> Implemented interpolation check. Start implementing different head functions interpolations. Please note the code at this point is not working
 !Load q_grid_b in iku
=======
 !Load q_grid_b in rlu
>>>>>>> Bugs correction
 do idm=1,3
   v1 = k_grid_b(idm,:)
   call c2a(v_in=v1,mode='kc2a')
   !
   if((abs(v1(2))<zero_dfl).and.(abs(v1(3))<zero_dfl)) then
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
 enddo
 !
 !Get q_grid_b in iku and cc
 do idm=1,3
   call c2a(v_in=q_grid_b_rlu(:,idm),v_out=q_grid_b_iku(:,idm),mode='ka2i')
   call c2a(v_in=q_grid_b_rlu(:,idm),v_out=q_grid_b_cc (:,idm),mode='ka2c')
 enddo
 !
 !call warning ('RIM-W works only for 2D semiconductors with slab cutoff')
 !call msg('r', 'Found compatible q grid: 2D')
 call msg('r', 'q_min[ 1 ]', q_grid_b_rlu(:,1), '[rlu]')
 call msg('r', '          ', q_grid_b_iku(:,1), '[iku]')
 call msg('r', 'q_min[ 2 ]', q_grid_b_rlu(:,2), '[rlu]')
 call msg('r', '          ', q_grid_b_iku(:,2), '[iku]')
 call msg('r', 'q_min[ 3 ]', q_grid_b_rlu(:,3), '[rlu]')
 call msg('r', '          ', q_grid_b_iku(:,3), '[iku]')
 call msg('r', 'G-vectors ', RIM_W_ng)
 !
 !Check if RIM-W has been alreay calculated
 call io_control(ACTION=OP_RD_CL,COM=REP,MODE=VERIFY,SEC=(/1,2/),ID=ID)
 io_err=io_RIM_W(ID,mode,Xw)
 !
 if (io_err==0) then
   call timing('RIM-W-coeff',OPR='stop')
   YAMBO_FREE(f_coeff)
   if (have_cuda) then
     YAMBO_ALLOC_SOURCE(RIM_W_d,RIM_W)
   endif
   return
 endif
 !
 !Calculation of the nearest neighbours indexes
 call find_q_nns(q,q_grid_b_iku,idx_q,idx_is,idx_G)
 call find_q_nnns(q,q_grid_b_iku,idx_q_2,idx_is_2,idx_G_2)
 !
 !~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
 !Load of X_mat
 !~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
 !
 ng_save = X%ng
 !
 !Initialize G_max_ibz to RIM_W_ng
 G_max_ibz(1:q%nibz) = RIM_W_ng
 !
 ! Look if G_max_ibz must be increased
 !
 do iq=1,q%nibz
   do ig=1,RIM_W_ng
     do nn=2,7
       if (G_max_ibz(idx_q(ig,iq,nn)) < idx_G(ig,iq,nn)) then
         G_max_ibz(idx_q(ig,iq,nn)) = idx_G(ig,iq,nn)
       endif
     enddo
   enddo
 enddo
 !
 G_max=maxval(G_max_ibz)
 !
 if (G_max > X%ng) call error(' G_max '//trim(intc(G_max))//&
&                             ' for RIM-W is higher than G_max '//trim(intc(X%ng))//' of vX')
 !
 call msg('r', 'G-vectors loaded', maxval(G_max_ibz))
 call msg('r', 'Number of interpolated frequencies', Xw%n_freqs)
 call msg('r','')
 !
<<<<<<< HEAD
 X%ng = G_max_ibz(1)
 call io_control(ACTION=OP_RD,COM=REP,SEC=(/1/),ID=ID)
 io_err=io_X(X,Xw,ID)
=======
 !Load only the G needed
 X%ng = G_max
>>>>>>> Implemented interpolation check. Start implementing different head functions interpolations. Please note the code at this point is not working
 !
 do iq=1,q%nibz
   !
   ! I/O of X
   !
   call msg("rs","iq =",  iq)
   call msg("rs","Gmax",  G_max_ibz(iq))
   !
   IO_ACT=manage_action(RD_CL_IF_END,iq,1,q%nibz)
   call io_control(ACTION=IO_ACT,COM=NONE,SEC=(/2*iq,2*iq+1/),ID=ID)
   !
   io_err=io_X(X,Xw,ID)
   !
   call deliver_IO_error_message(io_err,'PP/Em1s',STOP_it=.TRUE.)

   call msg("rs","shape X_mat",shape(X_mat))
   !
   !Calculation of next nearest neighbours indexes only for first term
   !if (iq ==1) then
   !  call find_q_nnns(iq,q_grid_b_iku,idx_q_2,idx_is_2,idx_G_2,iomega)
   !end if
   !
   !Assign X
   do iomega=1,Xw%n_freqs
   do ig1=1,RIM_W_ng
     !
     ig2max = RIM_W_ng
     if (RIM_W_is_diagonal) ig2max=ig1
     do iq1=1,q%nibz
     do ig2=ig1,ig2max
       !
       do nn=1,7
         !
         if (idx_q(ig1,iq1,nn) == iq) then
           vX_nn(nn,iq1,ig1,ig2,iomega) = X_mat(idx_G(ig1,iq1,nn),idx_G(ig2,iq1,nn),iomega)
         endif
         !
         !Calculation of next nearest neighbours vX only for first term
         if (iq1 ==1) then
           if (idx_q_2(ig1,iq1,nn) == iq) then
              vX_nnn(nn,iq1,ig1,ig2,iomega) = X_mat(idx_G_2(ig1,iq1,nn),idx_G_2(ig2,iq1,nn),iomega)
           end if
         endif
         !
       enddo
       !
     enddo
     enddo
   enddo
   enddo
   !
<<<<<<< HEAD
   call X_ALLOC_elemental('X')
=======
   call X_ALLOC_global('X')
<<<<<<< HEAD
   if(iq==15) then
     write(*,*) "Re[X_mat]"
     write(*,*)  real(X_mat(:,:,1))
     write(*,*) "Im[X_mat]"
     write(*,*) aimag(X_mat(:,:,1))
   end if
>>>>>>> Implemented interpolation check. Start implementing different head functions interpolations. Please note the code at this point is not working
=======
   !if(iq==15) then
   !  write(*,*) "Re[X_mat]"
   !  write(*,*)  real(X_mat(:,:,1))
   !  write(*,*) "Im[X_mat]"
   !  write(*,*) aimag(X_mat(:,:,1))
   !end if
>>>>>>> Start interpolation along three directions. Not finished
   !
 enddo
 !call msg("rs","Re[vX] incrimined",  real(vX_nn(1,16,1,1,1)))
 !call msg("rs","Im[vX] incrimined", aimag(vX_nn(1,16,1,1,1)))
 !call msg("rs","Re[vX] incrimined",  real(vX_nn(2,16,1,1,1)))
 !call msg("rs","Im[vX] incrimined", aimag(vX_nn(2,16,1,1,1)))
 !call msg("rs","Re[vX] incrimined",  real(vX_nn(3,16,1,1,1)))
 !call msg("rs","Im[vX] incrimined", aimag(vX_nn(3,16,1,1,1)))
 !call msg("rs","Re[vX] incrimined",  real(vX_nn(4,16,1,1,1)))
 !call msg("rs","Im[vX] incrimined", aimag(vX_nn(4,16,1,1,1)))
 !call msg("rs","Re[vX] incrimined",  real(vX_nn(5,16,1,1,1)))
 !call msg("rs","Im[vX] incrimined", aimag(vX_nn(5,16,1,1,1)))
 !
 X%ng = ng_save
 YAMBO_FREE(X_mat)
 !
 !~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
 !Calculation of the interpolation coefficients
 !~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
 !
 !Anisotropy initialization
 em1_anis=RIM_epsm1(:)-1._SP
 !
 if (RIM_id_epsm1_reference<0.or.RIM_id_epsm1_reference>3) RIM_id_epsm1_reference=0
 if (RIM_id_epsm1_reference==0) em1_anis=0.
 !
 do iomega=1,Xw%n_freqs
<<<<<<< HEAD
 do igr=1,RIM_W_ng
  !
  ig2max = RIM_W_ng
  if (RIM_W_is_diagonal) ig2max=igr
  do igc=igr,ig2max
=======
   !call msg('r','iomega',iomega)
   do igr=1,RIM_W_ng
>>>>>>> Implemented interpolation check. Start implementing different head functions interpolations. Please note the code at this point is not working
    !
    ig2max = RIM_W_ng
    if (RIM_W_is_diagonal) ig2max=igr
    do igc=igr,ig2max
      !
<<<<<<< HEAD
      ! q == 0 terms must be tratened separately
      !if (iq1 == 1 .and. igr == 1 .and. igc == 1) then
      if(.False.) then
=======
      do iq1=1,q%nibz
>>>>>>> Implemented interpolation check. Start implementing different head functions interpolations. Please note the code at this point is not working
        !
        ! Evaluate f_func nearest neighbour
        !
<<<<<<< HEAD
<<<<<<< HEAD
        if (RIM_id_epsm1_reference/=0 .and. iomega==1) then
          !
          !vX is included in the anis_factor
          call msg('r','This is the anysotropy case')
          f_coeff(1,igr,igc,iq1,iomega)=(4._DP*pi)/(bare_qpg(iq1,igr)*bare_qpg(iq1,igc)*(2._DP*pi*alat(idir(1)))**2)
          !
        else
          f_coeff(1,igr,igc,iq1,iomega) = vX_nn(1,iq1,igr,igc,iomega)*(4._DP*pi) / &
&                                  (bare_qpg(iq1,igr)*bare_qpg(iq1,igc)*(2._DP*pi*alat(idir(1)))**2)
        end if
        !
        do nn=2,3
          idm = MOD(nn+1,2)+1
          !
          if (RIM_id_epsm1_reference/=0 .and. iomega==1) then
            !
            anis_factor=dot_product(em1_anis,q_grid_b_cc(:,idm)**2)
            f_coeff(nn,igr,igc,iq1,iomega)=-1._DP/q_grid_b_rlu(idm,idm)*log(f_func(nn)/ &
&                                 (f_coeff(1,iq1,igc,iq1,iomega)*anis_factor))
          else
            f_coeff(nn,igr,igc,iq1,iomega)=-1._DP/q_grid_b_rlu(idm,idm)*log(f_func(nn)/ &
&                                 (v_norm(q_grid_b_cc(:,idm))**2*f_coeff(1,iq1,igc,iq1,iomega)))
          end if
          !
        enddo
=======
        do nn=1,5
=======
        do nn=1,7
>>>>>>> Start interpolation along three directions. Not finished
          !
          !Select the index of the reference/n.n.
          iq2 = idx_q(igr,iq1,nn)
          ig1 = idx_G(igr,iq1,nn)
          ig2 = idx_G(igc,iq1,nn)
          !
          f_func(nn) = real(bare_qpg(iq2,ig1)*bare_qpg(iq2,ig2),kind=DP)/(4._DP*pi)*&
&                      vX_nn(nn,iq1,igr,igc,iomega)/(vX_nn(nn,iq1,igr,igc,iomega)+1._DP)
          !
          ! For metals, special treatment if a neighbour is the q-->0 term at zero frequency, as this term is ill defined in metals  
          ! both in the case of the head and wings
          !
          select case (trim(RIM_W_type))
            case ("metal")
            ! The q-->0 term is a neighbour
            if ( (iq1 .ne. 1) .and. (iq2==1) .and. (iomega==1)) then
              ! Head
              if ( (ig1==1) .and. (ig2==1)) then
                 f_func(nn)=f_coeff(1,1,1,1,1)
              ! Wing
              else if ((ig1==1) .and. (ig2 .ne. 1)) then
                 f_func(nn)=0._DP
              end if
            end if
          end select
          !
          !

        enddo
        !
        !test = (iq1==1.and.igr == 1.and.igc == 1)
        !call msg('r','iq',iq1)
        !call msg('r','igr',igr)
        !call msg('r','igc',igc)
        !call msg('r','test',test)
        !
        ! Coefficients calculated from Taylor expansion
        !
        ! Coefficients in rlu
>>>>>>> Implemented interpolation check. Start implementing different head functions interpolations. Please note the code at this point is not working
        !
        dp_dummy(1) = f_func(1)                                                          !f0
        dp_dummy(2) = (f_func(2)-f_func(5))/(2._DP*q_grid_b_rlu(1,1))                    !f1
        dp_dummy(3) = (f_func(3)-f_func(6))/(2._DP*q_grid_b_rlu(2,2))                    !f2
        dp_dummy(4) = (f_func(4)-f_func(7))/(2._DP*q_grid_b_rlu(3,3))                    !f3
        dp_dummy(5) = (f_func(2)-2._DP*f_func(1)+f_func(5))/(2._DP*q_grid_b_rlu(1,1)**2) !f11
        dp_dummy(6) = (f_func(3)-2._DP*f_func(1)+f_func(6))/(2._DP*q_grid_b_rlu(2,2)**2) !f22
        dp_dummy(7) = (f_func(4)-2._DP*f_func(1)+f_func(7))/(2._DP*q_grid_b_rlu(3,3)**2) !f33
        !
<<<<<<< HEAD
<<<<<<< HEAD
<<<<<<< HEAD
<<<<<<< HEAD
        !call msg("r","Evaluating coefficients q/= 0")
        !
        !Coefficients in rlu
        dp_dummy(1) = f_func(1)                                                          !f0
        dp_dummy(2) = (f_func(3)-f_func(5))/(2._DP*q_grid_b_rlu(1,1))                    !f1
        dp_dummy(3) = (f_func(2)-f_func(4))/(2._DP*q_grid_b_rlu(2,2))                    !f2
        dp_dummy(4) = (f_func(3)-2._DP*f_func(1)+f_func(5))/(2._DP*q_grid_b_rlu(1,1)**2) !f11
        dp_dummy(5) = (f_func(2)-2._DP*f_func(1)+f_func(4))/(2._DP*q_grid_b_rlu(2,2)**2) !f22
        !
=======
        !if(iq1 == 1 .and. RIM_W_for_graph) then
        if(.False.) then
=======
        if(iq1==1) then
>>>>>>> Implemented interpolation check. Start implementing different head functions interpolations. Please note the code at this point is not working
=======
        if( (iq1==1) .and. (iomega==1) )  then 
=======
        if (iq1==1)   then 
<<<<<<< HEAD
>>>>>>> Inserted specific expression for the interpolation of the long-range finite frequency W
          call find_q_nnns(q,q_grid_b_iku,idx_q_2,idx_is_2,idx_G_2,iomega)
>>>>>>> Implemented RIM_W for metals. Please note this is still a temporary version
=======
>>>>>>> Refined definition of next nearest neighbours for q->0 term
          !
          ! Special treatment of the q-->0 term
          !=====================================
          ! Evaluation of f_func of q-->0 term needs next nearest neighbour
          ! Index ordering of NEXT nearest-neighbour maps
          !
          !       6     7
          !       ^    /
          !       |   /
          !       3  4
          !       ^ /
          !       |/
          !       1 --> 2 --> 5
          !
          !
          idx_q_2 (igc,iq1,1) = iq1
          idx_is_2(igc,iq1,1) = 1
          idx_G_2 (igc,iq1,1) = igc
          !
          !Calculate qpG and qpG nearest neighbour
          !qpG(:,1) = q%pt(iq1,:)+g_vec(ig1,:)
          !
          !
          ! Find nearest 1 --> 2
          !
          iq2_tmp = idx_q(igr,iq1,2)
          ig1_tmp = idx_G(igr,iq1,2)
          ig2_tmp = idx_G(igc,iq1,2)
          !
          ! Find next nearest 2 --> 5
          !
          iq2 = idx_q_2(igr,iq1,5)
          ig1 = idx_G_2(igr,iq1,5)
          ig2 = idx_G_2(igc,iq1,5)
          !
          call msg('r','iq  =',iq1)
          call msg('r','igr =',igr)
          call msg('r','igc =',igc)
          !
          call msg('r','iq_nn  =',iq2_tmp)
          call msg('r','igr_nn =',ig1_tmp)
          call msg('r','igc_nn =',ig2_tmp)
          call msg('r','q_nn =',q%pt(iq2_tmp,:))
          !
          call msg('r','iq_nnn  =',iq2)
          call msg('r','igr_nnn =',ig1)
          call msg('r','igc_nnn =',ig2)
          call msg('r','q_nnn =',q%pt(iq2,:))
          !
          f_func(5) = real(bare_qpg(iq2,ig1)*bare_qpg(iq2,ig2),kind=DP)/(4._DP*pi)*&
&                     vX_nnn(5,iq1,igr,igc,iomega)/(vX_nnn(5,iq1,igr,igc,iomega)+1._DP)
          !
          !Find nearest 1 --> 3
          !
          iq2_tmp = idx_q(igr,iq1,3)
          ig1_tmp = idx_G(igr,iq1,3)
          ig2_tmp = idx_G(igc,iq1,3)
          !
          !Find next nearest 3 --> 6
          !
          iq2 = idx_q_2(igr,iq1,6)
          ig1 = idx_G_2(igr,iq1,6)
          ig2 = idx_G_2(igc,iq1,6)
          !
          call msg('r','iq_nn  =',iq2_tmp)
          call msg('r','igr_nn =',ig1_tmp)
          call msg('r','igc_nn =',ig2_tmp)
          call msg('r','q_nn =',q%pt(iq2_tmp,:))
          !
          call msg('r','iq_nnn  =',iq2)
          call msg('r','igr_nnn =',ig1)
          call msg('r','igc_nnn =',ig2)
          call msg('r','q_nnn =',q%pt(iq2,:))
          !
          f_func(6) = real(bare_qpg(iq2,ig1)*bare_qpg(iq2,ig2),kind=DP)/(4._DP*pi)*&
&                     vX_nnn(6,iq1,igr,igc,iomega)/(vX_nnn(6,iq1,igr,igc,iomega)+1._DP)
          !
          !Find nearest 1 --> 4
          !
          iq2_tmp = idx_q(igr,iq1,4)
          ig1_tmp = idx_G(igr,iq1,4)
          ig2_tmp = idx_G(igc,iq1,4)
          !
          !Find next nearest 4 --> 7
          !
          iq2 = idx_q_2(igr,iq1,7)
          ig1 = idx_G_2(igc,iq1,7)
          ig2 = idx_G_2(igc,iq1,7)
          !        
          call msg('r','iq_nn  =',iq2_tmp)
          call msg('r','igr_nn =',ig1_tmp)
          call msg('r','igc_nn =',ig2_tmp)
          call msg('r','q_nn =',q%pt(iq2_tmp,:))
          !
          call msg('r','iq_nnn  =',iq2)
          call msg('r','igr_nnn =',ig1)
          call msg('r','igc_nnn =',ig2)
          call msg('r','q_nnn =',q%pt(iq2,:))
          !
          f_func(7) = real(bare_qpg(iq2,ig1)*bare_qpg(iq2,ig2),kind=DP)/(4._DP*pi)*&
&                     vX_nnn(7,iq1,igr,igc,iomega)/(vX_nnn(7,iq1,igr,igc,iomega)+1._DP)
          !
          ! Head
          !======
          !
<<<<<<< HEAD
<<<<<<< HEAD
          !Coefficients in rlu
          dp_dummy(1) = f_func(1)                                                          !f0
          dp_dummy(2) = (f_func(3)-f_func(5))/(2._DP*q_grid_b_rlu(1,1))                    !f1
          dp_dummy(3) = (f_func(2)-f_func(4))/(2._DP*q_grid_b_rlu(2,2))                    !f2
          dp_dummy(4) = (f_func(3)-2._DP*f_func(1)+f_func(5))/(2._DP*q_grid_b_rlu(1,1)**2) !f11
          dp_dummy(5) = (f_func(2)-2._DP*f_func(1)+f_func(4))/(2._DP*q_grid_b_rlu(2,2)**2) !f22
          !
        endif
>>>>>>> Tmp savings to change pc. Now RIM-W is not working.
=======
=======

>>>>>>> Start implementation RIM_W metals
          if(igr==1.and.igc==1.and.iomega==1) then
            select case (trim(RIM_W_type))
              !
              !~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
              case ("semiconductor")
                !
                call msg("r","Semiconducting q --> 0 shape of f")
                !
                if (cut_is_slab) then
                !Save f as VXV
                if(RIM_id_epsm1_reference/=0) then
                  !
                  !vX is included in the anis_factor
                  !
                  f_coeff(1,1,1,1,1)=(4._DP*pi)/(bare_qpg(1,1)*bare_qpg(1,1)*(2._DP*pi*alat(idir(1)))**2)
                else
                  f_coeff(1,1,1,1,1)=vX_nn(1,1,1,1,1)*(4._DP*pi) / &
&                                    (bare_qpg(1,1)*bare_qpg(1,1)*(2._DP*pi*alat(idir(1)))**2)
                end if
                !
                do nn=2,4
                  idm = MOD(nn+1,2)+1
                  !
                  if(RIM_id_epsm1_reference/=0 .and. iomega==1) then
                    anis_factor=dot_product(em1_anis,q_grid_b_cc(:,idm)**2)
                    f_coeff(nn,1,1,1,1)=-1._DP/q_grid_b_rlu(idm,idm)*log(f_func(nn)/ &
&                                         (f_coeff(1,1,1,1,1)*anis_factor))
                  else
                    f_coeff(nn,1,1,1,1)=-1._DP/q_grid_b_rlu(idm,idm)*log(f_func(nn)/ &
&                                         (v_norm(q_grid_b_cc(:,idm))**2*f_coeff(1,1,1,1,1)))
                  end if
                  !
                 end do
                else
                !Save f as VX
                if(RIM_id_epsm1_reference/=0) then
                   !
                   !vX is included in the anis_factor
                   !
                   f_coeff(1,1,1,1,1)=1.0/(4*pi*(1.0+vX_nn(1,1,1,1,1)))
                else
                   f_coeff(1,1,1,1,1)=vX_nn(1,1,1,1,1)/(4*pi*(1.0+vX_nn(1,1,1,1,1)))
                end if
                   !
                do nn=2,4
                  idm = MOD(nn+1,2)+1
                  !
                  if(RIM_id_epsm1_reference/=0 .and. iomega==1) then
                    anis_factor=dot_product(em1_anis,q_grid_b_cc(:,idm)**2)
                    f_coeff(nn,1,1,1,1)=-1._DP/q_grid_b_rlu(idm,idm)*log(f_func(nn)/ &
&                                         (f_coeff(1,1,1,1,1)*anis_factor))
                  else
                    f_coeff(nn,1,1,1,1)=-1._DP/q_grid_b_rlu(idm,idm)*log(f_func(nn)/ &
&                                         (v_norm(q_grid_b_cc(:,idm))**2*f_coeff(1,1,1,1,1)))
                  end if
                   !
                enddo
                end if

              !
              !~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
              case ("metal")
                !
                call msg("r","Metallic q --> 0 shape of f")
                !
                ! Method 1) The first point in metals is computed with a first order Taylor expansion
                !
 
                ! 
                ! Method 1) Coefficients in rlu (linear)
                !
                f_coeff(1,igr,igc,iq1,iomega) = ((2._DP*f_func(2)-f_func(5))+(2._DP*f_func(3)-f_func(6))+&
&                              (2._DP*f_func(4)-f_func(7)))/3._DP                           ! average of the three directions, constant value linked to density at Fermi  
                !
                ! If 2D, average only along the planar directions
                !
                if (cut_is_slab) then 
                  f_coeff(1,igr,igc,iq1,iomega) = 0_DP
                  do nn=2,3
                     idm=idir(nn)+1
                     f_coeff(1,igr,igc,iq1,iomega) = f_coeff(1,igr,igc,iq1,iomega) + (2._DP*f_func(idm)-f_func(idm+3))/2._DP      
                  end do
                end if       
                ! 
                !
                call msg('r','const  =',real(f_coeff(1,igr,igc,iq1,iomega)))
                !
                f_coeff(2,igr,igc,iq1,iomega) = (f_func(5)-f_func(2))/(q_grid_b_rlu(1,1))   ! f1
                f_coeff(3,igr,igc,iq1,iomega) = (f_func(6)-f_func(3))/(q_grid_b_rlu(2,2))   ! f2
                f_coeff(4,igr,igc,iq1,iomega) = (f_func(7)-f_func(4))/(q_grid_b_rlu(3,3))   ! f3
                dp_dummy(5:7) = 0._DP                                                       ! no quadratic
                !
                !
                ! Method 2) Coefficients in rlu (quadratic)
                !
                !dp_dummy(1) = ((4._DP*f_func(2)-f_func(5))+(4._DP*f_func(3)-f_func(6))+&
&               !               (4._DP*f_func(4)-f_func(7)))/9._DP                     ! average of the three directions, constant value linked to density at Fermi  
                !dp_dummy(2:4) = 0._DP                                                 ! no linear
                !dp_dummy(5) = (f_func(5)-f_func(2))/(3._DP*q_grid_b_rlu(1,1)**2)      ! f5
                !dp_dummy(6) = (f_func(6)-f_func(3))/(3._DP*q_grid_b_rlu(2,2)**2)      ! f6
                !dp_dummy(7) = (f_func(7)-f_func(4))/(3._DP*q_grid_b_rlu(3,3)**2)      ! f7
                !
                
              !~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
              case ("graphene")
                !
                call msg("r","Graphene q --> 0 shape of f")
                !
                f_coeff(1,1,1,1,1) = vX_nn(1,1,1,1,1)/((1._DP+vX_nn(1,1,1,1,1)) &
&                                       *2._DP*pi*alat(idir(1)))
                !
                do nn=2,3
                  idm = MOD(nn+1,2)+1
                  !
                  f_coeff(nn,1,1,1,1)=1._DP/q_grid_b_rlu(idm,idm)*log(f_func(nn)/ &
&                                       (v_norm(q_grid_b_cc(:,idm))*f_coeff(1,1,1,1,1)))
                  !
                enddo
              !~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
              case ("graphene_dop")
                !
                call msg("r","Graphene doped q --> 0 shape of f not implemented")
              !
              !~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
              case default
                !
                call msg("r","No specific q --> 0 shape of f")
              !
              end select
            !Do not convert static head to iku
            cycle
            !
            end if
            !
            ! Finite frequency, as semiconductors
            ! The finite frequency term could be united to the term for semiconductors, but there is to see the role of anistropy
            !
            if(igr==1.and.igc==1.and.iomega.ne.1) then
              !
              !~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
                 !
                !if(RIM_id_epsm1_reference/=0) then
                  !
                  !vX is included in the anis_factor
                  !
                  !f_coeff(1,1,1,1,iomega)=(4._DP*pi)/(bare_qpg(1,1)*bare_qpg(1,1)*(2._DP*pi*alat(1))**2)
                !else

                if (cut_is_slab) then
                   !Save f as VXV
                   f_coeff(1,1,1,1,iomega)=vX_nn(1,1,1,1,iomega)*(4._DP*pi)  &
&                                          /(bare_qpg(1,1)*bare_qpg(1,1)*(2._DP*pi*alat(1))**2)
                   !
                   do nn=2,4
                   !
                   idm=nn-1
                   !
                   !if(RIM_id_epsm1_reference/=0 .and. iomega==1) then
                   ! anis_factor=dot_product(em1_anis,q_grid_b_cc(:,idm)**2)
                   ! f_coeff(nn,1,1,1,iomega)=-1._DP/q_grid_b_rlu(idm,idm)*log(f_func(nn)/ &
&                  !                       (f_coeff(1,1,1,1,iomega)*anis_factor))
                   !else
                    f_coeff(nn,1,1,1,iomega)=-1._DP/q_grid_b_rlu(idm,idm)*log(f_func(nn)/ &
&                                         (v_norm(q_grid_b_cc(:,idm))**2*f_coeff(1,1,1,1,iomega)))
                   !end if
                   !
                   enddo
               else 
                   !Save f as VX
                   f_coeff(1,1,1,1,iomega)=vX_nn(1,1,1,1,iomega)/(4*pi*(1.0+vX_nn(1,1,1,1,1)))
                   !
                   do nn=2,4
                   !
                   idm=nn-1
                   !
                   !if(RIM_id_epsm1_reference/=0 .and. iomega==1) then
                   ! anis_factor=dot_product(em1_anis,q_grid_b_cc(:,idm)**2)
                   ! f_coeff(nn,1,1,1,iomega)=-1._DP/q_grid_b_rlu(idm,idm)*log(f_func(nn)/ &
&                  !                       (f_coeff(1,1,1,1,iomega)*anis_factor))
                   !else
                    f_coeff(nn,1,1,1,iomega)=-1._DP/q_grid_b_rlu(idm,idm)*log(f_func(nn)/ &
&                                         (v_norm(q_grid_b_cc(:,idm))**2*f_coeff(1,1,1,1,iomega)))
                   !end if
                   !
                   enddo
                end if
            cycle
            end if
            !
            ! Wings 
            if( (igr==1) .and. (igc .ne. 1) .and. (iomega==1) ) then
              select case (trim(RIM_W_type))
              !~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
                ! case ("semiconductor")
                !
                ! Wings for semiconductor (now removed from the calculation)
                !
                !=======
                !  dp_dummy(1) = f_func(1)                                                              !f0
                !  dp_dummy(2) = (-f_func(5)+4._DP*f_func(3)-3._DP*f_func(1))/(2._DP*q_grid_b_rlu(1,1)) !f1
                !  dp_dummy(3) = (-f_func(4)+4._DP*f_func(2)-3._DP*f_func(1))/(2._DP*q_grid_b_rlu(2,2)) !f2
                !  dp_dummy(4) = (f_func(5)-2._DP*f_func(3)+f_func(1))/(2._DP*q_grid_b_rlu(1,1)**2)     !f11
                !  dp_dummy(5) = (f_func(4)-2._DP*f_func(2)+f_func(1))/(2._DP*q_grid_b_rlu(2,2)**2)     !f22

              !~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
                case ("metal")
                 if (cut_is_slab) then
                  !
                  ! Wings in 2D metals computed with Taylor expansion, knowing that they vanish linearly for q --> 0
                  ! Anistropy is not relevant at leading order as the linear behaviour originates from potential
                  !
                  !=======
                  !
                  !Coefficients in rlu
                  dp_dummy(1) = 0.0                                                      !f0
                  dp_dummy(2) = f_func(2)/q_grid_b_rlu(1,1)                              !f1
                  dp_dummy(3) = f_func(3)/q_grid_b_rlu(2,2)                              !f2
                  dp_dummy(4) = f_func(4)/q_grid_b_rlu(3,3)                              !f3
                  dp_dummy(5) = 0.0                                                      !f11
                  dp_dummy(6) = 0.0                                                      !f22
                  dp_dummy(7) = 0.0                                                      !f33
                  !
                  ! 
                  !~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
                 else
                  !
                  ! Wings in 3D metals computed with Taylor expansion, knowing that they vanish quadratically for q --> 0
                  ! Anistropy is not relevant at leading order as the quadratic behaviour originates from potential
                  !
                  !=======
                  !
                  !Coefficients in rlu
                  dp_dummy(1) = 0.0                                                      !f0
                  dp_dummy(2) = 0.0                                                      !f1
                  dp_dummy(3) = 0.0                                                      !f2
                  dp_dummy(4) = 0.0                                                      !f3
                  dp_dummy(5) = f_func(2)/q_grid_b_rlu(1,1)**2                           !f11
                  dp_dummy(6) = f_func(3)/q_grid_b_rlu(2,2)**2                           !f22
                  dp_dummy(7) = f_func(4)/q_grid_b_rlu(3,3)**2                           !f33
                  !
                  ! 
                  !~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
                 end if
            !
            end select
            !
            end if
          end if
>>>>>>> Implemented interpolation check. Start implementing different head functions interpolations. Please note the code at this point is not working
        !
        !Coefficients in iku
        !  
        f_coeff(1,igr,igc,iq1,iomega) =  dp_dummy(1)                                                                                      !f   (iku)
        f_coeff(2,igr,igc,iq1,iomega) =  dp_dummy(2)+dp_dummy(3)*a(2,1)/alat(1)+dp_dummy(4)*a(3,1)/alat(1)                                !fx  (iku)
        f_coeff(3,igr,igc,iq1,iomega) =  dp_dummy(3)+dp_dummy(2)*a(1,2)/alat(2)+dp_dummy(4)*a(3,2)/alat(2)                                !fy  (iku)
        f_coeff(4,igr,igc,iq1,iomega) =  dp_dummy(4)+dp_dummy(2)*a(1,3)/alat(3)+dp_dummy(3)*a(2,3)/alat(3)                                !fz  (iku)
        f_coeff(5,igr,igc,iq1,iomega) =  dp_dummy(5)+dp_dummy(6)*(a(2,1)/alat(1))**2+dp_dummy(7)*(a(3,1)/alat(1))**2                      !fxx (iku)
        f_coeff(6,igr,igc,iq1,iomega) =  dp_dummy(5)*a(1,2)/alat(2)+dp_dummy(6)*a(2,1)/alat(1)+dp_dummy(7)*a(3,1)/alat(1)*a(3,2)/alat(2)  !fxy (iku)
        f_coeff(7,igr,igc,iq1,iomega) =  dp_dummy(5)*a(1,3)/alat(3)+dp_dummy(6)*a(2,1)/alat(1)*a(2,3)/alat(3)+dp_dummy(7)*a(3,1)/alat(1)  !fxz (iku)
        f_coeff(8,igr,igc,iq1,iomega) =  dp_dummy(6)+dp_dummy(5)*(a(1,2)/alat(2))**2+dp_dummy(7)*(a(3,2)/alat(2))**2                      !fyy (iku)
        f_coeff(9,igr,igc,iq1,iomega) =  dp_dummy(5)*a(1,2)/alat(2)*a(1,3)/alat(3)+dp_dummy(6)*a(2,3)/alat(3)+dp_dummy(7)*a(3,2)/alat(2)  !fyz (iku)
        f_coeff(10,igr,igc,iq1,iomega) =  dp_dummy(7)+dp_dummy(5)*(a(1,3)/alat(3))**2+dp_dummy(6)*(a(2,3)/alat(3))**2                     !fzz (iku)
        !
<<<<<<< HEAD
      endif
      !
      f_coeff(:,igc,igr,iq1,iomega) = f_coeff(:,igr,igc,iq1,iomega)
      !
=======
        f_coeff(:,igc,igr,iq1,iomega) = f_coeff(:,igr,igc,iq1,iomega)
        !
      enddo
>>>>>>> Implemented interpolation check. Start implementing different head functions interpolations. Please note the code at this point is not working
    enddo
   enddo
 enddo
 !
 call timing('RIM-W-coeff',OPR='stop')
 !
 !~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
 !Calculation of RIM-W integrals
 !~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
 !
 call parser('rimw_check',l_check)
 if(l_check) call check_W_interpolation(q,Xw,f_coeff,q_grid_b_rlu,vX_nn,idx_q,idx_is,idx_G)
 !
 call rim('c',Xw)
 !
 !~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
 !Debugging output
 !~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
 !
 !
 if(allocated(RIM_qpg)) then
   call msg('nr','Comparison between head Wc = W - v averages: < Wc > [au] RIM-W/RIM')
   do iq1=1,q%nibz,2
       !
       msg_dum=' '
       !
       do iq2=iq1,min(iq1+1,q%nibz)
         !
         ch_dum=' < -Wc [Q = '//trim(intc(iq2))//'] >'
         if (iq1/=iq2) ch_dum=' * < -Wc [Q = '//trim(intc(iq2))//'] >'
         !
         r_dum(1)= -RIM_W(1,iq2,1,1)*2._SP*pi
         r_dum(2)= -vX_nn(1,iq2,1,1,1)*RIM_qpg(iq2,1,1)*2_SP*pi
         !
         fmt_dum='(a,2('//trim(gen_fmt(r_v=r_dum))//'))'
         write (msg_dum(iq2-iq1+1),trim(fmt_dum)) trim(ch_dum),r_dum
         !
       enddo
       if (iq1==1) call msg('nr',trim(STRING_pack(msg_dum(1),msg_dum(2))))
       if (iq1/=1) call msg(' r',trim(STRING_pack(msg_dum(1),msg_dum(2))))
   enddo
   call msg('r','')
   call msg('nr','Comparison between head Wc = W - v averages: < Wc > [au] RIM-W/RIM')
   do ig1=1,RIM_W_ng,2
       !
       msg_dum=' '
       !
       do ig2=ig1,min(ig1+1,RIM_W_ng)
         !
         ch_dum=' < -Wc [G = '//trim(intc(ig2))//',G`=0] >'
         if (ig1/=ig2) ch_dum=' * < -Wc [G = '//trim(intc(ig2))//',G`=0] >'
         !
         r_dum(1)= -RIM_W(1,1,ig2,1)*2._SP*pi
         r_dum(2)= -vX_nn(1,1,ig2,1,1)*RIM_qpg(1,ig2,1)*2_SP*pi
         !
         fmt_dum='(a,2('//trim(gen_fmt(r_v=r_dum))//'))'
         write (msg_dum(ig2-ig1+1),trim(fmt_dum)) trim(ch_dum),r_dum
         !
       enddo
       if (ig1==1) call msg('nr',trim(STRING_pack(msg_dum(1),msg_dum(2))))
       if (ig1/=1) call msg(' r',trim(STRING_pack(msg_dum(1),msg_dum(2))))
   enddo

 end if
 !
 !~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
 !Calculation of RIM-W PPA energies (if needed)
 !~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
 !
 if (mode == 'PPA') then
   !
   YAMBO_ALLOC(RIM_W_E,(RIM_W_ng,RIM_W_ng))
   RIM_W_E = rZERO
   !
   do ig2=1,RIM_W_ng
     do ig1=1,RIM_W_ng
       !
       if(ig1==1.and.ig2==1) then
         !
         dummy(:) = f_coeff(1,1,1,1,:)
         if (RIM_id_epsm1_reference/=0) then
           dummy(1) = dummy(1)*0.5_SP*(em1_anis(idir(2))+em1_anis(idir(3)))
         end if
         !
       else
<<<<<<< HEAD
         !
         ! AF: a tentative implementation with a mixing constant of 1.E-5
         !     instead of 1.E-4 as below has been proposed, but led to
         !     numerical differencies in the results. To be investigated
         !
         dummy(:) = f_coeff(1,ig1,ig2,1,:)+1.E-4*(f_coeff(2,ig1,ig2,1,:)+f_coeff(3,ig1,ig2,1,:)&
&                                         +1.E-4*(f_coeff(4,ig1,ig2,1,:)+f_coeff(6,ig1,ig2,1,:)&
                                          +2._SP*f_coeff(5,ig1,ig2,1,:)))
=======
         dummy(:) =  f_coeff(1,ig1,ig2,1,:)+1.E-5*(f_coeff(2,ig1,ig2,1,:)+f_coeff(3,ig1,ig2,1,:)+f_coeff(5,ig1,ig2,1,:)&
&                                          +1.E-5*(f_coeff(4,ig1,ig2,1,:)+f_coeff(8,ig1,ig2,1,:)+f_coeff(10,ig1,ig2,1,:)&
&                                          +2._SP*f_coeff(6,ig1,ig2,1,:)+2._SP*f_coeff(7,ig1,ig2,1,:)+2._SP*f_coeff(9,ig1,ig2,1,:)))
         !call msg("r","dummy",real(dummy)) 
>>>>>>> Implemented RIM_W for metals. Please note this is still a temporary version
         dummy(:) = dummy(:)*4._SP*pi/(bare_qpg(1,ig1)*bare_qpg(1,ig2))
         dummy(:) = dummy/(1._SP-dummy)
         !
       endif
       !
       if (dummy(1)/dummy(2)<=1._SP) then
         RIM_W_E(ig1,ig2)=X%ppaE
       else
         RIM_W_E(ig1,ig2)=sqrt(dummy(1)/dummy(2)-1._SP)
       endif
       !
     end do
   end do
   !
 end if
 !
 !Write the database
 !
 if (master_cpu) then
   call io_control(ACTION=OP_WR_CL,COM=REP,SEC=(/1,2/),ID=ID)
   io_err=io_RIM_W(ID,mode,Xw)
 endif
 !
 if (have_cuda) then
   YAMBO_ALLOC_SOURCE(RIM_W_d,RIM_W)
 endif
 !
 YAMBO_FREE(f_coeff)
 !
end subroutine
!
subroutine find_q_nns(q,q_grid_b_iku,idx_q,idx_is,idx_G)
 use pars,          ONLY:SP
 use R_lattice,     ONLY:bz_samp,RIM_W_ng,g_vec,ng_vec,rl_sop
 use vec_operate,   ONLY:v_is_zero
 !
#include<memory.h>
 !
 type(bz_samp):: q
 real(SP)     :: q_grid_b_iku(3,3)
 !
 !The following variables map the extended BZ and n.n.
 !
 integer     :: idx_q (RIM_W_ng,q%nibz,7) !q    index irreduc. BZ
 integer     :: idx_is(RIM_W_ng,q%nibz,7) !Symm index
 integer     :: idx_G (RIM_W_ng,q%nibz,7) !G    index
 !
 ! Index ordering of nearest-neighbour maps
 !
 !       3  4
 !       ^ /
 !       |/
 ! 5 <-- 1 --> 2
 !      /|
 !     L v
 !    7  6
 !
 integer     :: iq,ig,iq_trial,ig_trial
 integer     :: iq_trial_ibz,is_trial,i_dummy,nn_find,nn
 real(SP)    :: qpG(3,7),qpG_trial(3)
 !
 !Cycles over qpG points
 do iq=1,q%nibz
   !
   do ig=1,RIM_W_ng
     !
     nn_find = 0
     !
     idx_q (ig,iq,1) = iq
     idx_is(ig,iq,1) = 1
     idx_G (ig,iq,1) = ig
     !
     !Calculate qpG and qpG nearest neighbour
     qpG(:,1) = q%pt(iq,:)+g_vec(ig,:)
     !
     qpG(:,2) = qpG(:,1) + q_grid_b_iku(:,1)
     qpG(:,3) = qpG(:,1) + q_grid_b_iku(:,2)
     qpG(:,4) = qpG(:,1) + q_grid_b_iku(:,3)
     qpG(:,5) = qpG(:,1) - q_grid_b_iku(:,1)
     qpG(:,6) = qpG(:,1) - q_grid_b_iku(:,2)
     qpG(:,7) = qpG(:,1) - q_grid_b_iku(:,3)
     !
     !Find nn indexes
     do i_dummy=1,ng_vec
       !
       !Try first ig2 near ig
       if (i_dummy < 2*ig) then
         ig_trial = (2*(i_dummy-2*(i_dummy/2))-1)*(i_dummy/2) + ig
       else
         ig_trial = i_dummy
       endif
       !
       do iq_trial=1,q%nbz
         !
         !Get ibz and is indexes
         iq_trial_ibz = q%sstar(iq_trial,1)
         is_trial = q%sstar(iq_trial,2)
         qpG_trial = matmul(rl_sop(:,:,is_trial),q%pt(iq_trial_ibz,:)+g_vec(ig_trial,:))
         !
         do nn=2,7
           if (v_is_zero(qpG_trial-qpG(:,nn))) then
             idx_q (ig,iq,nn) = iq_trial_ibz
             idx_is(ig,iq,nn) = is_trial
             idx_G (ig,iq,nn) = ig_trial
             nn_find = nn_find + 1
           endif
         enddo
         !
         if (nn_find == 6) exit
         !
       enddo
       !
       if (nn_find == 6) exit
       !
     enddo
     !
     if(nn_find < 6) call error('Nearest neighbours searching failed in the W interpolation')
     !
   enddo
   !
 enddo
 !
end subroutine
 !
!
subroutine find_q_nnns(q,q_grid_b_iku,idx_q,idx_is,idx_G)
 use pars,          ONLY:SP
 use R_lattice,     ONLY:bz_samp,RIM_W_ng,g_vec,ng_vec,rl_sop
 use vec_operate,   ONLY:v_is_zero
 !
#include<memory.h>
 !
 type(bz_samp):: q
 real(SP)     :: q_grid_b_iku(3,3)
 !
 !The following variables map the extended BZ and n.n.
 !
 integer     :: idx_q (RIM_W_ng,q%nibz,7) !q    index irreduc. BZ
 integer     :: idx_is(RIM_W_ng,q%nibz,7) !Symm index
 integer     :: idx_G (RIM_W_ng,q%nibz,7) !G    index
 !
 ! Special treatment of the q-->0 term (only needed at zero frequency)
 !=====================================
 ! 
 ! Index ordering of NEXT nearest-neighbour along the three main directions
 !
 !             6     7
 !             ^    /
 !             |   /
 !                
 !             ^ /
 !             |/
 !  2 <--  <-- 1 -->  --> 5
 !            /^     
 !           / |     
 !                
 !         /   ^ 
 !        /    | 
 !       4     3
 !             
 !
 ! Work Space
 !
 integer     :: iq,ig,iq_trial,ig_trial
 integer     :: iq_trial_ibz,is_trial,i_dummy,nnn_find,nnn
 real(SP)    :: qpG(3,7),qpG_trial(3)
 !
 !Cycles over qpG points
 do iq=1,q%nibz
   !
   do ig=1,RIM_W_ng
     !
     nnn_find = 0
     !
     idx_q (ig,iq,1) = iq
     idx_is(ig,iq,1) = 1
     idx_G (ig,iq,1) = ig
     !
     !Calculate qpG and qpG of next nearest neighbour
     qpG(:,1) = q%pt(iq,:)+g_vec(ig,:)
     !
     !Calculate qpG and qpG of next nearest neighbour
     qpG(:,2) = qpG(:,1) - 2.0*q_grid_b_iku(:,1)
     qpG(:,3) = qpG(:,1) - 2.0*q_grid_b_iku(:,2)
     qpG(:,4) = qpG(:,1) - 2.0*q_grid_b_iku(:,3)
     qpG(:,5) = qpG(:,1) + 2.0*q_grid_b_iku(:,1)
     qpG(:,6) = qpG(:,1) + 2.0*q_grid_b_iku(:,2)
     qpG(:,7) = qpG(:,1) + 2.0*q_grid_b_iku(:,3)
     !Find indexes
     do i_dummy=1,ng_vec
       !
       !Try first ig2 near ig
       if (i_dummy < 2*ig) then
         ig_trial = (2*(i_dummy-2*(i_dummy/2))-1)*(i_dummy/2) + ig
       else
         ig_trial = i_dummy
       endif
       !
       do iq_trial=1,q%nbz
         !
         !Get ibz and is indexes
         iq_trial_ibz = q%sstar(iq_trial,1)
         is_trial = q%sstar(iq_trial,2)
         qpG_trial = matmul(rl_sop(:,:,is_trial),q%pt(iq_trial_ibz,:)+g_vec(ig_trial,:))
         !
         do nnn=5,7
           if (v_is_zero(qpG_trial-qpG(:,nnn))) then
             idx_q (ig,iq,nnn) = iq_trial_ibz
             idx_is(ig,iq,nnn) = is_trial
             idx_G (ig,iq,nnn) = ig_trial
             nnn_find = nnn_find + 1
           endif
         enddo
         !
         if (nnn_find == 3) exit
         !
       enddo
       !
       if (nnn_find == 3) exit
       !
     enddo
     !
     if(nnn_find < 3) call error('Next nearest neighbours searching failed in the W interpolation')
     !
   enddo
   !
 enddo
 !
end subroutine
!
subroutine check_W_interpolation(q,Xw,f_coeff,delta_q,vX,idx_q,idx_is,idx_G)
 !
 use pars,          ONLY:SP,pi,zero_dfl,schlen,DP
 use com,           ONLY:msg
 use R_lattice,     ONLY:bz_samp,RIM_W_ng,g_vec,b,k_grid_b,ng_vec,rl_sop,bare_qpg,&
&                        RIM_W,q0_def_norm,cut_is_slab,idir,k_grid,RIM_id_epsm1_reference,RIM_epsm1,RIM_W_type
 use memory,        ONLY:MEM_err
 use vec_operate,   ONLY:c2a,v_is_zero,v_norm,iku_v_norm
 use X_m,           ONLY:X_mat,X_t
 use frequency,     ONLY:w_samp
 use IO_m,          ONLY:OP_RD_CL,NONE,RD_CL,OP_RD,RD_CL_IF_END,&
&                        deliver_IO_error_message,OP_WR_CL,REP,VERIFY
 use stderr,        ONLY:STRING_split
 use D_lattice,     ONLY:alat,a
 use matrix_operate, ONLY:m3inv,mat_transpose
 !
 implicit none
 type(bz_samp) :: q
 type(w_samp)  :: Xw
 complex(DP)      :: f_coeff(10,RIM_W_ng,RIM_W_ng,q%nibz,Xw%n_freqs)
 real(SP)      :: delta_q(3,3)
 complex(SP)   :: vX(7,q%nibz,RIM_W_ng,RIM_W_ng,Xw%n_freqs)
 integer       :: idx_q(RIM_W_ng,q%nibz,7),idx_G(RIM_W_ng,q%nibz,7),idx_is(RIM_W_ng,q%nibz,7)
 !
 ! Work Space
 !
 integer  :: out_unit_W_fit, out_unit_W_num,npoints(3),find,iq,i2,iomega
 integer  :: Np, i, ig1, ig2, iqibz, is, gmax, nn, igr, igc, pos, i_dir,vecsign1,vecsign2, j
 real(SP) :: dq, q_sampl(3),lcut,slab_vz1, slab_vplane1,slab_vz2,symminv(3,3),&
&            slab_vplane2,pre_factor,r1,vslab,q_num_norm,q_out_norm
 real(SP) :: g1_2D_mod, g2_2D_mod, qpGr(3), qpGc(3), idx_q1, q_out(3),q_num(3),qpG_trial(3)&
&            ,anis_fact,em1_anis(3),q_min
complex(SP):: func,epsm1_sampl,W_sampl,f_coeff_loc(10),func_yuk
 character(schlen):: str_piece1,str_piece2,str_piece3
 character(1) :: dir(3)
 integer, allocatable :: indexes(:,:,:)
 integer :: q_nn, Gr_nn, Gc_nn, n_indx_steps(3)
 integer :: iq_trial,iq_ibz_trial,is_trial,ig_trial
 !
 Np = 51
 dq = 1./(Np-1)
 q_min=1.E-5
 q_sampl = (/0.,0.,0./)
 gmax = RIM_W_ng
 lcut=alat(idir(1))/2._SP
 dir = (/"1","2","3"/)
 !out_unit_W_fit=(/200,300/)
 !out_unit_W_num=(/400,500/)
 out_unit_W_fit=200
 out_unit_W_num=400
 call k_ibz2bz(q,'i',.true.)
 !
 !Anisotropy initialization
 em1_anis=RIM_epsm1(:)-1._SP
 !
 if (RIM_id_epsm1_reference<0.or.RIM_id_epsm1_reference>3) RIM_id_epsm1_reference=0
 if (RIM_id_epsm1_reference==0) em1_anis=0.
 !
 n_indx_steps = k_grid/2
 !Allocate indexes
 !if (delta_q(1,1) > delta_q(2,2)) then
 !  n_indx_steps(1) = min(k_grid(1),k_grid(2))/2-1+1
 !  n_indx_steps(2) = max(k_grid(1),k_grid(2))/2-1+1
 !else
 !  n_indx_steps(1) = max(k_grid(1),k_grid(2))/2-1+1
 !  n_indx_steps(2) = min(k_grid(1),k_grid(2))/2-1+1
 !end if
 npoints = (n_indx_steps)*2+1
 allocate(indexes(max(npoints(1),npoints(2),npoints(3)),4,3))
 call msg('r', "npoints_1 = ", npoints(1))
 call msg('r', "npoints_2 = ", npoints(2))
 call msg('r', "npoints_3 = ", npoints(3))
 call msg('r', "n_indx_steps_1 = ", n_indx_steps(1))
 call msg('r', "n_indx_steps_2 = ", n_indx_steps(2))
 call msg('r', "n_indx_steps_3 = ", n_indx_steps(3))
 !
 !Print to file interpolated W data
 do iomega=1,Xw%n_freqs
 do i_dir=1,3
   !
   do igr=1,gmax
     !
     do igc=igr,gmax
       !
       !Open output files
       write(str_piece1, '(I2.2)') igr
       write(str_piece2, '(I2.2)') igc 
       write(str_piece3, '(I2.2)') iomega 
       open (unit=out_unit_W_fit,file="W_w="//trim(str_piece3)//"_"&
&//dir(i_dir)//"_fit_g"//trim(str_piece1)//"_g"//trim(str_piece2)//".dat",&
&          action="write",status="replace")
       open (unit=out_unit_W_num,file="W_w="//trim(str_piece3)//"_"&
&//dir(i_dir)//"_num_g"//trim(str_piece1)//"_g"//trim(str_piece2)//".dat",&
&          action="write",status="replace")
       !
       !
       !###################################
       !# Get the indexes of the q points #
       !###################################
       !
       do i=1,npoints(i_dir)
         !
         !First: get the (q+Gr,q+Gc) point
         !
         q_num = (/0.,0.,0./)
         q_num = delta_q(i_dir,:)*(i-1-n_indx_steps(i_dir))
         call c2a(b_in=b,v_in=q_num,mode='ka2i')
         !
         qpGr  = q_num + g_vec(igr,:)
         qpGc  = q_num + g_vec(igc,:)
         !
         vecsign1 = sign(1,i-n_indx_steps(i_dir)-1)
         !
         !Second: reduce (q+Gr,q+Gc) to the iBZ and store indexes
         !
         find = 0
         !Find nn indexes
         do ig_trial=1,ng_vec
           !
           do iq_trial=1,q%nbz
             !
             iq_ibz_trial = q%sstar(iq_trial,1)
             is_trial = q%sstar(iq_trial,2)
             !
             qpG_trial = matmul(rl_sop(:,:,is_trial),q%pt(iq_ibz_trial,:)+g_vec(ig_trial,:))
             !
             if (v_is_zero(qpGr-qpG_trial)) then
             !
             indexes(i,1,i_dir) = iq_ibz_trial
             indexes(i,2,i_dir) = is_trial
             indexes(i,3,i_dir) = ig_trial
             !
             find = find+1
             !
             end if
             !
             if (v_is_zero(qpGc-qpG_trial)) then
             !
             !Select the indexes
             indexes(i,4,i_dir) = ig_trial
             find = find+1
             !
             end if
             !
             if (find == 2) exit
             !
           end do
           !
           if (find == 2) exit
           !
         end do
         if (find /= 2) call error('I have not find n.n. for the plotting of W')
         !Rename index variables
         iq  = indexes(i,1,i_dir)
         is  = indexes(i,2,i_dir)
         ig1 = indexes(i,3,i_dir)
         ig2 = indexes(i,4,i_dir)
         !
         if(ig1 > RIM_W_ng.or.ig2 > RIM_W_ng) then
           !call msg("rs", "skipped ig1 =",ig1)
           !call msg("rs", "skipped ig2 =",ig2)
           cycle
           !call msg("rs", "not skipped ig2")
         end if
         !----------------------------------
         !-Third: Evaluate numerical f,vc,W-
         !----------------------------------
         !Evaluate vslab
         vslab = 4._DP*pi/bare_qpg(iq,ig1)/bare_qpg(iq,ig2)
         !Evaluate func
         func = bare_qpg(iq,ig1)*bare_qpg(iq,ig2)/(4._DP*pi)*vX(1,iq,ig1,ig2,iomega)/(vX(1,iq,ig1,ig2,iomega)+1._DP)
         !Evaluate W and eps^-1
         epsm1_sampl = vX(1,iq,ig1,ig2,iomega)
         W_sampl = vX(1,iq,ig1,ig2,iomega)*vslab
         if (ig1==ig2 .and. iomega==1) then
           epsm1_sampl = 1._SP + vX(1,iq,ig1,ig2,iomega)
           select case (trim(RIM_W_type))
           !
           case ("metal")
               !
               W_sampl = (1._SP+vX(1,iq,ig1,ig2,iomega))*vslab
               !
           end select
         end if
         !
         !Get q output in cc
         !
         call c2a(b_in=b,v_in=q_num,mode='ki2c')
         q_num_norm = v_norm(q_num)*vecsign1
         !
         !For metals, regularize q->0 limit with Yukawa 
         !
         if (iq==1 .and. ig1==1 .and. ig2==1 .and. iomega==1) then
           !
           select case (trim(RIM_W_type))
           !
           case ("metal")
           !
           func = bare_qpg(iq+1,ig1)*bare_qpg(iq+1,ig2)/(4._DP*pi)*vX(1,iq+1,ig1,ig2,iomega)/(vX(1,iq+1,ig1,ig2,iomega)+1._DP)
           !
           epsm1_sampl = q_num_norm**2/(q_num_norm**2-4._SP*pi*func)
           !
           W_sampl = 4._SP*pi/(q_num_norm**2-4._SP*pi*func)
           !
           if(cut_is_slab) then
             !
             epsm1_sampl = q_num_norm/(q_num_norm-2._SP*pi*func*alat(idir(1)))
             !
             W_sampl = 2._SP*pi/(q_num_norm-2._SP*pi*func*alat(idir(1)))
             !
           end if
         end select
         end if
         !
         !Write output
         !   
         write(out_unit_W_num,"(I4, E15.6, E15.6,E15.6,E15.6, E15.6, E15.6, E15.6, E15.6, E15.6, E15.6, E15.6)") &
&                         i, q_num(1),q_num(2),q_num(3),q_num_norm,vslab,real(func),aimag(func),real(epsm1_sampl),&
&                         aimag(epsm1_sampl),real(W_sampl),aimag(W_sampl)
         !
         ! For first and last points, skip the fit
         !
         !if(i == 1 .or. i == npoints(i_dir)) cycle
         !
         !-------------------------------
         !-Third: Evaluate fitted f,vc,W-
         !-------------------------------
         do i2=1,Np
           !
           if (i == n_indx_steps(i_dir)+1) then
             vecsign2 = sign(1,i2-Np/2-1)
           else
             vecsign2=1
           end if
           !
           !q_sampl in rlu
           q_sampl = (/0.,0.,0./)
           q_sampl = (dq*(i2-1)-0.5)*abs(delta_q(i_dir,:))
           !
           !Convert q_sampl to iku
           call c2a(b_in=b,v_in=q_sampl,mode='ka2i')
           !

           !
           ! Evaluate v_col
           !=================
           r1 = 1.
           if (iku_v_norm(qpGr+q_sampl) < q0_def_norm) then
             r1 = r1*q0_def_norm
           else
             r1 = r1*iku_v_norm(qpGr+q_sampl)
           end if
           if (iku_v_norm(qpGc+q_sampl) < q0_def_norm) then
             r1 = r1*q0_def_norm
           else
             r1 = r1*iku_v_norm(qpGc+q_sampl)
           end if
           !
           vslab=4._DP*pi
           !
           if(cut_is_slab) then
             !r1=iku_v_norm(qpGr+q_sampl)*iku_v_norm(qpGc+q_sampl)
             !kz
             slab_vz1=abs((q_sampl(idir(1))+qpGr(idir(1)))*2.*pi/alat(idir(1)))
             slab_vz2=abs((q_sampl(idir(1))+qpGc(idir(1)))*2.*pi/alat(idir(1)))
             !kxy
             slab_vplane1=sqrt(((q_sampl(idir(2))+qpGr(idir(2)))*2.*pi/alat(idir(2)))**2+&
&                              ((q_sampl(idir(3))+qpGr(idir(3)))*2.*pi/alat(idir(3)))**2)
           !     
             slab_vplane2=sqrt(((q_sampl(idir(2))+qpGc(idir(2)))*2.*pi/alat(idir(2)))**2+&
&                              ((q_sampl(idir(3))+qpGc(idir(3)))*2.*pi/alat(idir(3)))**2)
             !
             if (slab_vplane1 < q0_def_norm) slab_vplane1 = q0_def_norm
             if (slab_vplane2 < q0_def_norm) slab_vplane2 = q0_def_norm
             !
             pre_factor = sqrt(1.-exp(-slab_vplane1*lcut)*cos(slab_vz1*lcut))*&
&                       sqrt(1.-exp(-slab_vplane2*lcut)*cos(slab_vz2*lcut))
             !        
             vslab=vslab*pre_factor
           endif
           !
           ! Evaluate func    
           !===============
           !
           !Transform f_coeff from iBZ to BZ
           !
           call m3inv(rl_sop(:,:,is),symminv)
           !
           f_coeff_loc(1) = f_coeff(1,ig1,ig2,iq,iomega)
           f_coeff_loc(2) = symminv(1,1)*f_coeff(2,ig1,ig2,iq,iomega)+symminv(2,1)*f_coeff(3,ig1,ig2,iq,iomega)+symminv(3,1)*f_coeff(4,ig1,ig2,iq,iomega)
           f_coeff_loc(3) = symminv(1,2)*f_coeff(2,ig1,ig2,iq,iomega)+symminv(2,2)*f_coeff(3,ig1,ig2,iq,iomega)+symminv(3,2)*f_coeff(4,ig1,ig2,iq,iomega)
           f_coeff_loc(4) = symminv(1,3)*f_coeff(2,ig1,ig2,iq,iomega)+symminv(2,3)*f_coeff(3,ig1,ig2,iq,iomega)+symminv(3,3)*f_coeff(4,ig1,ig2,iq,iomega)
           !
           f_coeff_loc(5) = symminv(1,1)*symminv(1,1)*f_coeff(5,ig1,ig2,iq,iomega) + symminv(1,1)*symminv(2,1)*f_coeff(6,ig1,ig2,iq,iomega)*2   &
&                           + symminv(1,1)*symminv(3,1)*f_coeff(7,ig1,ig2,iq,iomega)*2 + symminv(2,1)*symminv(2,1)*f_coeff(8,ig1,ig2,iq,iomega) &
&                           + symminv(2,1)*symminv(3,1)*f_coeff(9,ig1,ig2,iq,iomega)*2 + symminv(3,1)*symminv(3,1)*f_coeff(10,ig1,ig2,iq,iomega)
           !
           f_coeff_loc(6) = symminv(1,1)*symminv(1,2)*f_coeff(5,ig1,ig2,iq,iomega)+(symminv(1,1)*symminv(2,2)+symminv(2,1)*symminv(1,2))*f_coeff(6,ig1,ig2,iq,iomega)      &
&                           +(symminv(1,1)*symminv(3,2)+symminv(3,1)*symminv(1,2))*f_coeff(7,ig1,ig2,iq,iomega) + symminv(2,1)*symminv(2,2)*f_coeff(8,ig1,ig2,iq,iomega) + &
&                           +(symminv(2,1)*symminv(3,2)+symminv(3,1)*symminv(2,2))*f_coeff(9,ig1,ig2,iq,iomega) + symminv(3,1)*symminv(3,2)*f_coeff(10,ig1,ig2,iq,iomega)
           !
           f_coeff_loc(7) = symminv(1,1)*symminv(1,3)*f_coeff(5,ig1,ig2,iq,iomega)+(symminv(1,1)*symminv(2,3)+symminv(2,1)*symminv(1,3))*f_coeff(6,ig1,ig2,iq,iomega)      &
&                           +(symminv(1,1)*symminv(3,3)+symminv(3,1)*symminv(1,3))*f_coeff(7,ig1,ig2,iq,iomega) + symminv(2,1)*symminv(2,3)*f_coeff(8,ig1,ig2,iq,iomega) + &
&                           +(symminv(2,1)*symminv(3,3)+symminv(3,1)*symminv(2,3))*f_coeff(9,ig1,ig2,iq,iomega) + symminv(3,1)*symminv(3,3)*f_coeff(10,ig1,ig2,iq,iomega)
           !
           f_coeff_loc(8) = symminv(1,2)*symminv(1,2)*f_coeff(5,ig1,ig2,iq,iomega) + symminv(1,2)*symminv(2,2)*f_coeff(6,ig1,ig2,iq,iomega)*2 &
&                           + symminv(1,2)*symminv(3,2)*f_coeff(7,ig1,ig2,iq,iomega)*2 + symminv(2,2)*symminv(2,2)*f_coeff(8,ig1,ig2,iq,iomega) &
&                           + symminv(2,2)*symminv(3,2)*f_coeff(9,ig1,ig2,iq,iomega)*2 + symminv(3,2)*symminv(3,2)*f_coeff(10,ig1,ig2,iq,iomega)
           !
           f_coeff_loc(9) = symminv(1,2)*symminv(1,3)*f_coeff(5,ig1,ig2,iq,iomega)+(symminv(1,2)*symminv(2,3)+symminv(2,2)*symminv(1,3))*f_coeff(6,ig1,ig2,iq,iomega)      &
&                           +(symminv(1,2)*symminv(3,3)+symminv(3,2)*symminv(1,3))*f_coeff(7,ig1,ig2,iq,iomega) + symminv(2,2)*symminv(2,3)*f_coeff(8,ig1,ig2,iq,iomega) + &
&                           +(symminv(2,2)*symminv(3,3)+symminv(3,2)*symminv(2,3))*f_coeff(9,ig1,ig2,iq,iomega) + symminv(3,2)*symminv(3,3)*f_coeff(10,ig1,ig2,iq,iomega)
           !
           f_coeff_loc(10) = symminv(1,3)*symminv(1,3)*f_coeff(5,ig1,ig2,iq,iomega) + symminv(1,3)*symminv(2,3)*f_coeff(6,ig1,ig2,iq,iomega)*2 &
&                           + symminv(1,3)*symminv(3,3)*f_coeff(7,ig1,ig2,iq,iomega)*2 + symminv(2,3)*symminv(2,3)*f_coeff(8,ig1,ig2,iq,iomega) &
&                           + symminv(2,3)*symminv(3,3)*f_coeff(9,ig1,ig2,iq,iomega)*2 + symminv(3,3)*symminv(3,3)*f_coeff(10,ig1,ig2,iq,iomega)

           !
           func = f_coeff_loc(1)+q_sampl(1)*(f_coeff_loc(2)+q_sampl(1)*f_coeff_loc(5) + 2_DP*q_sampl(2)*f_coeff_loc(6))&
&                 +q_sampl(2)*(f_coeff_loc(3)+q_sampl(2)*f_coeff_loc(8) + 2_DP*q_sampl(3)*f_coeff_loc(9)) &
&                 +q_sampl(3)*(f_coeff_loc(4)+q_sampl(3)*f_coeff_loc(10) + 2_DP*q_sampl(1)*f_coeff_loc(7))
           !
           if(iq==1) then
             !
             ! Head
             !
             if(ig1==1.and.ig2==1 .and. iomega==1) then  
               !
               select case (trim(RIM_W_type))
               !
               case ("metal")
               !
               func = f_coeff_loc(1) + f_coeff(2,ig1,ig2,iq,iomega)*abs(q_sampl(1)+q_sampl(2)*a(1,2)/a(1,1)+q_sampl(3)*a(1,3)/a(1,1)) & 
&                     + f_coeff(3,ig1,ig2,iq,iomega)*abs(q_sampl(1)*a(2,1)/a(2,2)+q_sampl(2)+q_sampl(3)*a(2,3)/a(2,2))   & 
&                     + f_coeff(4,ig1,ig2,iq,iomega)*abs(q_sampl(1)*a(3,1)/a(3,3)+q_sampl(2)*a(3,2)/a(3,3)+q_sampl(3))   
               !
               q_out = q_sampl
               call c2a(b_in=b,v_in=q_out,mode='ki2c')
               q_out_norm = v_norm(q_out)*vecsign1*vecsign2
               !
               epsm1_sampl = q_out_norm**2/(q_out_norm**2-4._SP*pi*func)
               !
               W_sampl = 4._SP*pi/(q_out_norm**2-4._SP*pi*func)
               !
               if(cut_is_slab) then
                 !
                 epsm1_sampl = q_out_norm/(q_out_norm-2._SP*pi*func*alat(idir(1)))
                 !
                 W_sampl = 2._SP*pi*a(idir(1),idir(1))/(q_out_norm-2._SP*pi*func*alat(idir(1)))
                 !
               end if
               !
               write(out_unit_W_fit,"(I5,E15.6,E15.6,E15.6,E15.6,E15.6,E15.6,E15.6,E15.6,E15.6,E15.6,E15.6)") &
&                           i, q_out(1),q_out(2),q_out(3), q_out_norm, vslab/r1, real(func),&
&                           aimag(func),real(epsm1_sampl),aimag(epsm1_sampl),real(W_sampl),aimag(W_sampl)
               cycle
               end select
               !
               !call msg("rs", "Entered in the head check mode")
               !    
               ! Regularization
               !  
               if (iku_v_norm(q_sampl) < 1.e-5) then
                  W_sampl = f_coeff(1,ig1,ig2,iq,iomega)/(1.0-(4._DP*pi)*f_coeff(1,ig1,ig2,iq,iomega))*(4*pi)**2/q0_def_norm**2             
                  epsm1_sampl = f_coeff(1,ig1,ig2,iq,iomega)/(1.0-(4._DP*pi)*f_coeff(1,ig1,ig2,iq,iomega))*(4*pi)
                  !
                  if (cut_is_slab) then
                    !
                    epsm1_sampl =0._SP
                    W_sampl = f_coeff(1,ig1,ig2,iq,iomega)*(2*pi*alat(idir(1)))**2
                    !
                  end if
                  if(RIM_id_epsm1_reference /= 0 .and. iomega == 1) then
                      W_sampl = W_sampl*em1_anis(i_dir)
                  end if
                  q_out = q_sampl
                  call c2a(b_in=b,v_in=q_out,mode='ki2c')
                  q_out_norm = v_norm(q_out)*vecsign1*vecsign2
                  write(out_unit_W_fit,"(I5,E15.6,E15.6,E15.6,E15.6,E15.6,E15.6,E15.6,E15.6,E15.6,E15.6,E15.6)") &
&                           i, q_out(1),q_out(2),q_out(3), q_out_norm, vslab/r1,0.0,&
&                           0.0,real(epsm1_sampl),aimag(epsm1_sampl),real(W_sampl),aimag(W_sampl)
                 cycle
               end if
               !
               func = f_coeff(1,1,1,1,1)*exp(-sqrt(f_coeff(3,1,1,1,1)**2*(q_sampl(2)+a(2,1)/a(1,1)*q_sampl(1))**2+&
&                                                  f_coeff(2,1,1,1,1)**2*(q_sampl(1)+a(1,2)/a(2,2)*q_sampl(2))**2))
               !
               if(RIM_id_epsm1_reference /= 0 .and. iomega == 1) then
                 anis_fact = dot_product(em1_anis,(2._SP*pi*q_sampl/alat)**2)/iku_v_norm(q_sampl)**2
                 func = func*anis_fact
               end if
               select case (trim(RIM_W_type))
               !
               case ("semiconductor")
                  func = func*iku_v_norm(q_sampl)**2
                  !
               case ("graphene")
                  call msg("rs", "Entered in the head check mode")
                  func = func*iku_v_norm(q_sampl)
                  !
               case default
                 func = f_coeff_loc(1)+q_sampl(1)*(f_coeff_loc(2)+q_sampl(1)*f_coeff_loc(5) + 2_DP*q_sampl(2)*f_coeff_loc(6))&
&                        +q_sampl(2)*(f_coeff_loc(3)+q_sampl(2)*f_coeff_loc(8) + 2_DP*q_sampl(3)*f_coeff_loc(9)) &
&                        +q_sampl(3)*(f_coeff_loc(4)+q_sampl(3)*f_coeff_loc(10) + 2_DP*q_sampl(1)*f_coeff_loc(7))
               end select
               !
             end if
             !
             ! finite frequency
             !
             if(ig1==1.and.ig2==1 .and. iomega.ne.1) then
               !
               !    
               q_out = q_sampl
               call c2a(b_in=b,v_in=q_out,mode='ki2c')
               q_out_norm = v_norm(q_out)*vecsign1*vecsign2
               !
               !Regularization
               if (iku_v_norm(q_sampl) < 1.e-5) then
                  !         
                  W_sampl = f_coeff(1,ig1,ig2,iq,iomega)/(1.0-(4._DP*pi)*f_coeff(1,ig1,ig2,iq,iomega))*(4*pi)**2/q0_def_norm**2
                  epsm1_sampl = f_coeff(1,ig1,ig2,iq,iomega)/(1.0-(4._DP*pi)*f_coeff(1,ig1,ig2,iq,iomega))*(4*pi)
                  !
                  if (cut_is_slab) then
                    !
                    epsm1_sampl =0._SP
                    W_sampl = f_coeff(1,ig1,ig2,iq,iomega)*(2*pi*alat(idir(1)))**2
                    !
                  end if
                  !
                  write(out_unit_W_fit,"(I5,E15.6,E15.6,E15.6,E15.6,E15.6,E15.6,E15.6,E15.6,E15.6,E15.6,E15.6)") &
&                      i, q_out(1),q_out(2),q_out(3), q_out_norm, vslab/r1,0.0,&
&                      0.0,real(epsm1_sampl),aimag(epsm1_sampl),real(W_sampl),aimag(W_sampl)
                  cycle
                  !
               end if 
               func =  f_coeff(1,1,1,1,iomega)*exp(-sqrt((f_coeff(2,1,1,1,iomega)*(q_sampl(1)+a(1,2)/a(1,1)*q_sampl(2)+a(1,3)/a(1,1)*q_sampl(3)))**2 &
&                    + (f_coeff(3,1,1,1,iomega)*(a(2,1)/a(2,2)*q_sampl(1)+q_sampl(2)+a(2,3)/a(2,2)*q_sampl(3)))**2 &
&                    + (f_coeff(4,1,1,1,iomega)*(a(3,1)/a(3,3)*q_sampl(1)+q_sampl(3)+a(3,2)/a(3,3)*q_sampl(2)))**2))
               ! 
               func = func*iku_v_norm(q_sampl)**2
             !
             end if
             !
             ! wing
             !
             if(ig1==1 .and. ig2 .ne. 1) then  
              if (iku_v_norm(q_sampl) < q0_def_norm) then
               !
               select case (trim(RIM_W_type))
               !
               case ("metal")
               !          
               q_sampl=dq*abs(delta_q(i_dir,:))
               !
               !Convert q_sampl to iku
               call c2a(b_in=b,v_in=q_sampl,mode='ka2i')
               !
               func = (q_sampl(1)*(q_sampl(1)*f_coeff_loc(5) + 2_SP*q_sampl(2)*f_coeff_loc(6)) &
&                     +q_sampl(2)*(q_sampl(2)*f_coeff_loc(8) + 2_SP*q_sampl(3)*f_coeff_loc(9)) &
&                     +q_sampl(3)*(q_sampl(3)*f_coeff_loc(10) + 2_SP*q_sampl(1)*f_coeff_loc(7)))/iku_v_norm(q_sampl)**2
               !
               epsm1_sampl = 0._SP
               !
               q_out =  0._SP*q_sampl
               !
               q_out_norm = 0._SP
               !
               W_sampl = (4._SP*pi)**2*func/iku_v_norm(qpGc)**2
               
               write(out_unit_W_fit,"(I5,E15.6,E15.6,E15.6,E15.6,E15.6,E15.6,E15.6,E15.6,E15.6,E15.6,E15.6)") &
&                           i, q_out(1),q_out(2),q_out(3), q_out_norm, vslab, real(func),&
&                           aimag(func),real(epsm1_sampl),aimag(epsm1_sampl),real(W_sampl),aimag(W_sampl)
               cycle
               end select
              end if
             end if
            end if
          !
          epsm1_sampl = func*vslab/r1/(1._SP-vslab/r1*func)
          W_sampl= vslab/r1*func*vslab/r1/(1._SP-vslab/r1*func)
          if (ig1==ig2 .and. iomega==1) then
              epsm1_sampl = 1._SP + func*vslab/r1/(1._SP-vslab/r1*func)
              select case (trim(RIM_W_type))
              !
              case ("metal")
               !
               epsm1_sampl = 1._SP/(1._SP-vslab/r1*func)
               W_sampl= vslab/r1/(1._SP-vslab/r1*func)
               !
              end select
           end if
           !         
           !if(igr==1.and.igc == 1.and.iomega==1.and.i2==1.and.i==1) then
           !  write(*,*) "f_coeff_loc"
           !  write(*,*) f_coeff_loc
           !end if
           !if(igr==1.and.igc == 1.and.iomega==1.and.i2==1.and.i==1) then
           !  write(*,*) "f_coeff"
           !  write(*,*) f_coeff(:,ig1,ig2,iq,iomega)
           !  call msg("rs","Wrong point")
           !  call msg("rs","iq = ", iq)
           !  call msg("rs","is = ", is)
           !  call msg("rs","ig1 = ", ig1)
           !  call msg("rs","ig2 = ", ig2)
           !  call msg("rs","qpG = ",qpGr)
           !  call msg("rs","nearest neighbours")
           !  call msg("rs","iq = ", idx_q(ig1,iq,2))
           !  call msg("rs","is = ", idx_is(ig1,iq,2))
           !  call msg("rs","ig = ", idx_G(ig1,iq,2))
           !  call msg("rs","Re[vX] = ",  real(vX(2,iq,ig1,ig2,iomega)))
           !  call msg("rs","Im[vX] = ", aimag(vX(2,iq,ig1,ig2,iomega)))
           !  call msg("rs","--------------------")
           !  call msg("rs","iq = ", idx_q(ig1,iq,3))
           !  call msg("rs","is = ", idx_is(ig1,iq,3))
           !  call msg("rs","ig = ", idx_G(ig1,iq,3))
           !  call msg("rs","Re[vX] = ",  real(vX(3,iq,ig1,ig2,iomega)))
           !  call msg("rs","Im[vX] = ", aimag(vX(3,iq,ig1,ig2,iomega)))
           !  call msg("rs","--------------------")
           !  call msg("rs","iq = ", idx_q(ig1,iq,4))
           !  call msg("rs","is = ", idx_is(ig1,iq,4))
           !  call msg("rs","ig = ", idx_G(ig1,iq,4))
           !  call msg("rs","Re[vX] = ",  real(vX(4,iq,ig1,ig2,iomega)))
           !  call msg("rs","Im[vX] = ", aimag(vX(4,iq,ig1,ig2,iomega)))
           !  call msg("rs","--------------------")
           !  call msg("rs","iq = ", idx_q(ig1,iq,5))
           !  call msg("rs","is = ", idx_is(ig1,iq,5))
           !  call msg("rs","ig = ", idx_G(ig1,iq,5))
           !  call msg("rs","Re[vX] = ",  real(vX(5,iq,ig1,ig2,iomega)))
           !  call msg("rs","Im[vX] = ", aimag(vX(5,iq,ig1,ig2,iomega)))
           !end if
           !
           !Convert q_sampl to iku
           !call c2a(b_in=b,v_in=q_sampl,mode='ka2i')
           !
           !
           !
           !Get the q output
           call c2a(b_in=b,v_in=q_sampl,mode='ki2c') 
           q_out = q_num+q_sampl  
           q_out_norm = v_norm(q_out)*vecsign1*vecsign2  
           !
           write(out_unit_W_fit,"(I5,E15.6,E15.6,E15.6,E15.6,E15.6,E15.6,E15.6,E15.6,E15.6,E15.6,E15.6,E15.6)") &
&                           i, q_out(1),q_out(2),q_out(3), q_out_norm, vslab/r1, real(func),&
&                           aimag(func),real(epsm1_sampl),aimag(epsm1_sampl),real(W_sampl),aimag(W_sampl),real(4._SP*pi/(q_out_norm**2-4._SP*pi*func_yuk))
         end do
         !
       end do
       !
       !Close output files
       !
       close(unit=out_unit_W_fit)
       close(unit=out_unit_W_num)
       !
     end do
   end do
 end do
 enddo
end subroutine

