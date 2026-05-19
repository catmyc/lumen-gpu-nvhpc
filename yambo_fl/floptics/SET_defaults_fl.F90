!
! License-Identifier: GPL
!
! Copyright (C) 2006 The Yambo Team
!
! Authors (see AUTHORS file for details): AM
!
subroutine SET_defaults_fl(INSTR,IND,OD,COM_DIR)
 !
 use pars,           ONLY:SP
 use descriptors,    ONLY:IO_desc_reset
 use fields,         ONLY:Efield
 use fl_optics,      ONLY:FL_Chi_order,FL_Chi_thr_1,FL_Chi_thr_2,FL_Chi_thr_3,FL_deg_thrs,FL_deg_lift,&
&                         FL_solver_mode,FL_S_inv_mode,FL_max_iterations,FL_beta,FL_add_mode,&
&                         FL_ild,FL_Pade_damping
 !
 implicit none
 !
 character(*) :: INSTR,IND,OD,COM_DIR
 !
 integer :: i1
 !
 call SET_defaults_nl(instr,ind,od,com_dir)
 !
 Efield(1)%ef_name="SIN"
 FL_Chi_order = 2
 FL_Chi_thr_1 = 1.E-1_SP
 FL_Chi_thr_2 = 1.E-1_SP
 FL_Chi_thr_3 = 1.E-1_SP
 FL_deg_thrs  = 1.E-5_SP
 FL_deg_lift  = 1.E-2_SP
 FL_solver_mode = "D"
 FL_S_inv_mode  = "N"
 FL_max_iterations = 11
 FL_beta = 1._SP
 FL_add_mode = 0
 FL_ild = -1._SP
 FL_Pade_damping = 0._SP
 !
end subroutine
