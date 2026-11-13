!
! License-Identifier: GPL
!
! Copyright (C) 2016 The Yambo Team
!
! Authors (see AUTHORS file for details): DS
!
! headers
!
#include<y_memory.h>
!
subroutine SC_rotate_WFs(E,Xk)
 !
 use pars,                ONLY:SP,schlen,lchlen,cZERO
 use electrons,           ONLY:levels,n_spinor,n_sp_pol
 use IO_m,                ONLY:rm_file
 use com,                 ONLY:msg,core_io_path,more_io_path
 use R_lattice,           ONLY:bz_samp
 use wave_func,           ONLY:io_WF,WF,wf_ncx,wf_ng,wf_nb_io,wf_nb_io_groups
 use stderr,              ONLY:intc
 use interfaces,          ONLY:WF_load,WF_free
 use IO_int,              ONLY:io_control
 use IO_m,                ONLY:REP,OP_WR_CL,OP_RD_CL,OP_APP_CL,OP_IF_START_RD_CL_IF_END,&
 &                             NONE,manage_action,frag_WF,cp_file
 use hamiltonian,         ONLY:H_rotation !H_rotation_ref
 use xc_functionals,      ONLY:GS_xc_KIND,GS_xc_FUNCTIONAL,GS_PERTURBATION
 use sc,                  ONLY:SC_bands,SC_kind,SC_neq_kind,&
&                              SC_xc_functional,SC_perturbation
 use LIVE_t,              ONLY:live_timing
 use y_memory_alloc
 !
 implicit none
 !
 type(levels),intent(in)  :: E
 type(bz_samp),intent(in) :: Xk
 !
 ! Work Space
 !
 integer           :: ik,i_sp_pol,ifrag,nb1,nb2,ib,ib_disk,ib_grp,i_wf
 integer           :: ID,ID_SC,RD_ACT,WR_ACT,io_err
 character(lchlen) :: core_io_path_save
 character(schlen) :: kbfile_name
 logical           :: kb_files_pwscf,kb_files_abinit
 !
 complex(SP), allocatable :: wf_disk(:,:,:)
 !
 ! External functions
 !
 integer, external :: io_DB1
 integer, external :: io_SC_components
 logical, external :: file_exists
 ! 
 if (core_io_path==more_io_path) more_io_path=trim(core_io_path)//"/SCsave"
 !
 call msg('s','Rotated WFs in SAVE written to'//trim(more_io_path))
 !
 call IO_make_directories("SAVE")
 call rm_file((trim(more_io_path))//"/SAVE/ndb.gops")
 call rm_file((trim(more_io_path))//"/SAVE/ndb.kindx")
 !
 kb_files_abinit=file_exists(trim(core_io_path)//"/SAVE/ns.kb_pp")
 kb_files_pwscf =file_exists(trim(core_io_path)//"/SAVE/ns.kb_pp_pwscf")
 !
 if (kb_files_abinit.or.kb_files_pwscf) then
   if (kb_files_abinit) kbfile_name="/SAVE/ns.kb_pp"
   if (kb_files_pwscf)  kbfile_name="/SAVE/ns.kb_pp_pwscf"
   call cp_file(trim(core_io_path)//trim(kbfile_name),trim(more_io_path)//"/SAVE",io_err)
 endif
 !
 call io_control(ACTION=OP_RD_CL,COM=NONE,SEC=(/1/),ID=ID)
 io_err=io_WF(ID)
 !
 ! First check and fix the number of bands
 !
 !call load_SC_components('check_WF_DB',n_bands=SC_bands(2))
 !
 call io_control(ACTION=OP_RD_CL,COM=NONE,SEC=(/1/),ID=ID_SC)
 io_err=io_SC_components('E',E,ID_SC)
 if (io_err/=0) call error("loading of SC energies failed")
 !
 call io_control(ACTION=OP_RD_CL,COM=NONE,SEC=(/1/),ID=ID_SC)
 io_err=io_SC_components('WF',E,ID_SC)
 if (io_err/=0) call error("loading of SC WFs failed")
 !
 GS_xc_KIND=SC_kind
 GS_xc_FUNCTIONAL=SC_xc_functional
 GS_PERTURBATION=SC_perturbation
 !
 YAMBO_ALLOC(H_rotation,(SC_bands(1):SC_bands(2),SC_bands(1):SC_bands(2),Xk%nibz,n_sp_pol))
 !if (trim(SC_neq_kind)=="matsubara") then
 !  !AMBO_ALLOC(H_rotation_ref,(SC_bands(1):SC_bands(2),SC_bands(1):SC_bands(2),Xk%nibz,n_sp_pol))
 !endif
 !
 !call msg('rns','[WF'//trim(wf_title)//' loader] '//trim(global_XC_string(WF_kind,WF_xc_functional,WF_perturbation))//&
 !&                             ' wavefunctions loaded')
 !
 core_io_path_save=core_io_path
 core_io_path=more_io_path
 !
 call msg('s','I/O DB1')
 call io_control(ACTION=OP_WR_CL,COM=NONE,SEC=(/1,2/),ID=ID)
 io_err=io_DB1(E,Xk,ID)
 !
 YAMBO_ALLOC(wf_disk,(wf_ncx,n_spinor,wf_nb_io))
 !
 call io_control(ACTION=OP_WR_CL,COM=NONE,SEC=(/1/),ID=ID)
 io_err=io_WF(ID)
 !
 WR_ACT=OP_APP_CL
 if(frag_WF) WR_ACT=OP_WR_CL
 !
 call live_timing('WFs rotation',Xk%nibz)
 !
 do i_sp_pol=1,n_sp_pol
   !
   do ik=1,Xk%nibz
     !
     ifrag=ik+(i_sp_pol-1)*Xk%nibz
     !
     if (kb_files_abinit) then
       kbfile_name='/SAVE/ns.kb_pp_fragment_'//trim(intc(ifrag))
       call cp_file(trim(core_io_path_save)//trim(kbfile_name),trim(more_io_path)//"/SAVE/",io_err)
     else if (kb_files_pwscf.and.i_sp_pol==1) then
       kbfile_name='/SAVE/ns.kb_pp_pwscf_fragment_'//trim(intc(ik))
       call cp_file(trim(core_io_path_save)//trim(kbfile_name),trim(more_io_path)//"/SAVE/",io_err)
     endif
     !
     do ib_grp=1,wf_nb_io_groups
       !
       wf_disk=cZERO
       !
       nb1=wf_nb_io*(ib_grp-1)+1
       nb2=wf_nb_io*ib_grp
       !
       core_io_path=core_io_path_save
       call WF_load(WF,wf_ng,1,(/nb1,nb2/),(/ik,ik/),(/i_sp_pol,i_sp_pol/),&
                    space='C',title='',impose_free_and_alloc=.true.)
       !
       ! Here, for each ik,i_sp_pol the correspondin elements of H_rotation are filled.
       ! However the full matrix is allocated. Not very efficient
       RD_ACT=manage_action(OP_IF_START_RD_CL_IF_END,ifrag,1,Xk%nibz*n_sp_pol)
       call io_control(ACTION=RD_ACT,COM=NONE,SEC=(/1+ifrag/),ID=ID_SC)
       io_err=io_SC_components('WF',E,ID_SC)
       !
       call WF_rotate(ik,i_sp_pol,WF,wf_ncx,"C")
       !
       do ib=nb1,nb2
         ib_disk=ib-nb1+1
         i_wf=WF%index(ib,ik,i_sp_pol)
         wf_disk(:,:,ib_disk)= WF%c(:,:,i_wf)
       enddo
       !
       call WF_free(WF)
       !
       core_io_path=more_io_path
       call io_control(ACTION=WR_ACT,COM=NONE,SEC=(/ifrag+1,ib_grp/),ID=ID)
       io_err=io_WF(ID,wf_disk)
       !
     enddo
     !
     call live_timing(steps=1)
     !
   enddo
   !
 enddo
 !
 YAMBO_FREE(wf_disk)
 !
 if (allocated(H_rotation)) then
   YAMBO_FREE(H_rotation)
 endif
 !if (allocated(H_rotation_ref)) then
 !  !AMBO_FREE(H_rotation_ref)
 !endif
 ! 
 if(frag_WF) then
   call io_control(ACTION=OP_WR_CL,COM=NONE,SEC=(/1/),ID=ID)
   io_err=io_WF(ID)
 endif
 !
 core_io_path=core_io_path_save
 !
end subroutine
