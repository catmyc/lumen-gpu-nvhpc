!
! License-Identifier: GPL
!
! Copyright (C) 2006 The Yambo Team
!
! Authors (see AUTHORS file for details): AM DS
!
! El-Ph contributions to the generic QP routines (QP_driver, QP_newton,
! QP_descriptions, QP_report_and_write, io_QP_and_GF).
! They are plugged in via the QP_ext_* procedure pointers of the QP_m module.
!
#include<y_memory.h>
!
subroutine ELPH_QP_hooks_set()
 !
 use QP_m,    ONLY:QP_ext_Sigma_c,QP_ext_alloc,QP_ext_free,QP_ext_descriptions,&
&                  QP_ext_io_descriptions,QP_ext_shadows,QP_ext_Sigma_c_i,QP_ext_alloc_i,&
&                  QP_ext_descriptions_i,QP_ext_io_descriptions_i,QP_ext_shadows_i
 !
 implicit none
 !
 procedure(QP_ext_Sigma_c_i)         :: ELPH_Sigma_c
 procedure(QP_ext_alloc_i)           :: ELPH_QP_alloc,ELPH_QP_free
 procedure(QP_ext_descriptions_i)    :: ELPH_QP_descriptions
 procedure(QP_ext_io_descriptions_i) :: ELPH_QP_io_descriptions
 procedure(QP_ext_shadows_i)         :: ELPH_QP_shadows
 !
 QP_ext_Sigma_c         => ELPH_Sigma_c
 QP_ext_alloc           => ELPH_QP_alloc
 QP_ext_free            => ELPH_QP_free
 QP_ext_descriptions    => ELPH_QP_descriptions
 QP_ext_io_descriptions => ELPH_QP_io_descriptions
 QP_ext_shadows         => ELPH_QP_shadows
 !
end subroutine
!
!
subroutine ELPH_QP_alloc()
 !
 use drivers,       ONLY:l_elph_corr
 use QP_m,          ONLY:QP_n_states
 use ELPH,          ONLY:QP_DW,QP_OMS_Fan
 use y_memory_alloc
 !
 implicit none
 !
 if (.not.l_elph_corr) return
 !
 YAMBO_ALLOC(QP_OMS_Fan,(QP_n_states))
 YAMBO_ALLOC(QP_DW,(QP_n_states))
 !
end subroutine
!
!
subroutine ELPH_QP_free()
 !
 use ELPH,          ONLY:QP_DW,QP_OMS_Fan
 use y_memory_alloc
 !
 implicit none
 !
 YAMBO_FREE(QP_DW)
 YAMBO_FREE(QP_OMS_Fan)
 !
end subroutine
!
!
subroutine ELPH_QP_shadows(qp,iqp,n_shadows,shadow_string,shadow)
 !
 use pars,          ONLY:SP
 use units,         ONLY:HA2EV
 use drivers,       ONLY:l_elph_corr
 use QP_m,          ONLY:QP_t,Time_of
 use ELPH,          ONLY:QP_DW,QP_OMS_Fan
 !
 implicit none
 !
 type(QP_t)    ::qp
 integer       ::iqp,n_shadows
 character(*)  ::shadow_string(:)
 real(SP)      ::shadow(:)
 !
 if (.not.l_elph_corr) return
 !
 n_shadows=n_shadows+1
 shadow_string(n_shadows)=' F ='
 shadow(n_shadows)=QP_OMS_Fan(iqp)*HA2EV
 n_shadows=n_shadows+1
 shadow_string(n_shadows)=' DW='
 shadow(n_shadows)=QP_DW(iqp)*HA2EV
 n_shadows=n_shadows+1
 shadow_string(n_shadows)=' Gm='
 shadow(n_shadows)=aimag(qp%E(iqp))*HA2EV/1.E-3
 if (shadow(n_shadows)>0.) then
   n_shadows=n_shadows+1
   shadow_string(n_shadows)=' Gf='
   shadow(n_shadows)=Time_of(aimag(qp%E(iqp)),"fs")
 endif
 !
end subroutine
!
!
subroutine ELPH_QP_descriptions(qp,n_descs_save)
 !
 use units,         ONLY:HA2EV
 use QP_m,          ONLY:QP_t,QP_dSc_delta,QP_G_damp,QP_dSc_steps,QP_solver
 use drivers,       ONLY:l_elel_corr,l_elph_corr
 use IO_int,        ONLY:ver_is_gt_or_eq
 use ELPH,          ONLY:QP_PH_n_G_bands,elph_branches,elph_nQ_used,&
&                        FAN_deltaE_treshold,DW_deltaE_treshold
 use descriptors,   ONLY:IO_desc_add
 !
 implicit none
 !
 type(QP_t)    ::qp
 integer       ::n_descs_save
 !
 if (.not.l_elph_corr) return
 !
 if (.not.ver_is_gt_or_eq(-1,(/3,0,1/))) return
 !
 if (.not.l_elel_corr) qp%desc%n=n_descs_save
 !
 if (trim(QP_solver)/='g') then
   call IO_desc_add(qp%desc,str='[ph] dS/dw steps',kind='i',I=(/QP_dSc_steps/))
   !
   call IO_desc_add(qp%desc,str='[ph] dS/dw step',term='ev',kind='r',R=(/QP_dSc_delta*HA2EV/))
   !
   call IO_desc_add(qp%desc,str='[ph] Sc/G damping',term='ev',kind='r',R=(/QP_G_damp*HA2EV/))
   !
 endif
 !
 call IO_desc_add(qp%desc,str='El-Ph correlation',kind='l',L=l_elph_corr)
 !
 call IO_desc_add(qp%desc,str='El-Ph Sc. G bands',SZ=2,kind='i',I=(/QP_PH_n_G_bands(1),QP_PH_n_G_bands(2)/))
 !
 if (ver_is_gt_or_eq(-1,(/3,2,2/))) then
   call IO_desc_add(qp%desc,str='El-Ph phonon branches',SZ=2,kind='i',I=elph_branches)
 endif
 !
 if (ver_is_gt_or_eq(-1,(/4,0,0/))) then
   call IO_desc_add(qp%desc,str='El-Ph momenta used',kind='i',I=(/elph_nQ_used/))
 endif
 !
 if (ver_is_gt_or_eq(-1,revision=4400)) then
   call IO_desc_add(qp%desc,str='Energy treshold',term='FAN',kind='r',R=(/FAN_deltaE_treshold*HA2EV/))
   !
   call IO_desc_add(qp%desc,str='Energy treshold',term='DW',kind='r',R=(/DW_deltaE_treshold*HA2EV/))
 endif
 !
end subroutine
!
!
subroutine ELPH_QP_io_descriptions(qp,ID)
 !
 use QP_m,          ONLY:QP_t
 use IO_int,        ONLY:ver_is_gt_or_eq
 use global_XC,     ONLY:QP_DB_kind,QP_SE_POLARON
 use ELPH,          ONLY:ELPH_desc,use_PH_DbGd
 use descriptors,   ONLY:IO_desc_add,IO_desc_append
 !
 implicit none
 !
 type(QP_t)    ::qp
 integer       ::ID
 !
 if (QP_DB_kind/=QP_SE_POLARON) return
 !
 call IO_desc_add(qp%desc,kind="s",str=" ",S=" ")
 call IO_desc_append(ELPH_desc,qp%desc)
 if (ver_is_gt_or_eq(ID,revision=19875)) then
   call IO_desc_add(qp%desc,kind="l",str='[ELPH] PH double-grid',L=use_PH_DbGd)
 endif
 !
end subroutine
