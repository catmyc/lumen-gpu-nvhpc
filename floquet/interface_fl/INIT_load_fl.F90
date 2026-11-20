!
! License-Identifier: GPL
!
! Copyright (C) 2006 The Yambo Team
!
! Authors (see AUTHORS file for details): AM
!
subroutine INIT_load_fl(defs,en,q,k,X,Xw,Dip)
 !
 ! Floquet optics is built on top of non-linear optics (the former yambo_fl was
 ! compiled with both _NL and _FL): load the NL runlevels and variables first
 ! (this also loads the RT ones, the CPU structure and mirrors the bands), then
 ! the FL specific variables.
 !
 use electrons,     ONLY:levels
 use frequency,     ONLY:w_samp
 use it_tools,      ONLY:it
 use it_m,          ONLY:initdefs,V_fl_optics,E_unit
 use X_m,           ONLY:X_t
 use DIPOLES,       ONLY:DIPOLE_t
 use R_lattice,     ONLY:bz_samp
 use fl_optics,     ONLY:FL_Chi_order,FL_Chi_thr_1,FL_Chi_thr_2,FL_Chi_thr_3,FL_deg_thrs,FL_deg_lift,&
&                        FL_solver_mode,FL_S_inv_mode,FL_max_iterations,FL_beta,FL_add_mode,&
&                        FL_ild,FL_Pade_damping
 !
 implicit none
 !
 type(initdefs)::defs
 type(levels)  ::en
 type(bz_samp) ::q,k
 type(X_t)     ::X(5)
 type(DIPOLE_t)::Dip
 type(w_samp)  ::Xw(5)
 !
 ! RunLevels, RT and NL variables
 !================================
 !
 call INIT_load_nl(defs,en,q,k,X,Xw,Dip)
 !
 ! Floquet optics
 !
 call it(defs,'Xorder',    '[FL] Max order of the response/exc functions',FL_Chi_order)
 call it(defs,'Xadd_mode', '[FL] Additional modes to ensure convergence',FL_add_mode,verb_level=V_fl_optics)
 call it(defs,'Xthresh_1', '[FL] Self-consistent threshold on 1st order response function',FL_Chi_thr_1)
 call it(defs,'Xthresh_2', '[FL] Self-consistent threshold on 2nd order response function',FL_Chi_thr_2)
 call it(defs,'Xthresh_3', '[FL] Self-consistent threshold on 3rd order response function',FL_Chi_thr_3)
 call it(defs,'FL_solver',    '[FL] Eigenproblem solver mode ("(D)IAGONALIZATION")',FL_solver_mode,verb_level=V_fl_optics)
 call it(defs,'FL_deg_thresh','[FL] Degeneracy threshold in KS band structure',FL_deg_thrs,verb_level=V_fl_optics)
 call it(defs,'FL_deg_lift',  '[FL] Degeneracy lifting of KS band structure',FL_deg_lift,verb_level=V_fl_optics)
 call it(defs,'S_inv_mode',   '[FL] Inversion method ("(N)UMERICAL/(P)ERTURBATIVE")',FL_S_inv_mode,verb_level=V_fl_optics)
 call it(defs,'FL_beta',     '[FL] Mixing beta',FL_beta,verb_level=V_fl_optics)
 call it(defs,'FL_max_it',   '[FL] Maximum number of iterations',FL_max_iterations,verb_level=V_fl_optics)
 call it(defs,'FL_2D_ild',   '[FL] Interlayer distance [Bohr] (-1 for bulk)',FL_ild,verb_level=V_fl_optics)
 call it(defs,'FL_Pade',   '[FL] Additional Floquet-mode-dependent damping',FL_Pade_damping,unit=E_unit,verb_level=V_fl_optics)
 !
end subroutine
