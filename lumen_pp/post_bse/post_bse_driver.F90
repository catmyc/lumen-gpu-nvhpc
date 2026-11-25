!
! License-Identifier: GPL
!
! Copyright (C) 2015 The Yambo Team
!
! Authors (see AUTHORS file for details): AM DV DS
!
! headers
!
#include<y_memory.h>
!
subroutine post_bse_driver(k,Xk,en,Xen,q)
 !
 use pars,          ONLY:SP,pi,schlen
 use parser_m,      ONLY:parser
 use R_lattice,     ONLY:bz_samp
 use stderr,        ONLY:intc
 use electrons,     ONLY:levels,spin
 use electrons,     ONLY:levels,spin
 use YPP_interfaces,ONLY:excitons_sort_and_report
 use YPP_post_bse,  ONLY:l_exc_rad_life,l_exc_exc_trans,l_shift_current,l_exc_neq_arpes
 use YPPm,          ONLY:l_magnons,l_sort,l_exc_wf,l_exc_symm,l_spin,l_amplitude,exc_kind,&
 &                       BS_R_right,BS_E,EXCITONS_n_user_states,EXCITONS_user_indexes,BSiq,p_format
 use BS_solvers,    ONLY:BSS_n_eig
 use y_memory_alloc
 !
 implicit none
 !
 type(bz_samp) ::Xk,k,q
 type(levels)  ::Xen,en
 !
 ! Work Space
 !
 logical              :: l_flag
 integer ,allocatable :: BS_E_degs(:)
 real(SP),allocatable :: Res(:)
 !... I/0
 integer              :: iq,io_err
 !
 l_flag=l_exc_rad_life .or. l_exc_exc_trans .or. l_shift_current .or. l_exc_neq_arpes
 !
 if(.not.l_flag) return
 !
 exc_kind="exciton"
 call excitons_read(k,Xk,en,Xen,BSiq,"check",.true.,io_err)
 if (io_err==0) then
   call excitons_read(k,Xk,en,Xen,BSiq,"eigenvalues",.true.,io_err)
 else
   call error("BSE databases not found.")
 endif
 !
 call parser("States",l_flag)
 !
 if (l_flag) then
   !
   ! Sort energies to find degenerate states
   !========================================
   YAMBO_ALLOC(BS_E_degs,(BSS_n_eig))
   call excitons_find_degeneracies(BS_E,BS_E_degs,BSS_n_eig)
   !
   ! Define the USER set of excitonic states
   !=========================================
   ! Res is not computed here: it is only a placeholder (zero) for the dummy argument
   allocate(Res(BSS_n_eig))
   Res=0._SP
   if(.not.l_sort) call excitons_get_user_states(BS_E_degs,Res,BSS_n_eig,.false.)
   deallocate(Res)
   !
 endif
 !
 !
 if(.not.l_sort)   call excitons_read(k,Xk,en,Xen,BSiq,"eigenvectors",.true.,io_err)
 ! 
 ! Exciton's lifetimes from BSE
 !=======================================
 if (l_exc_rad_life) call excitons_lifetimes(Xen,Xk,q,BS_R_right,BS_E,BS_E_degs)
 !
 ! Post bse runs
 !===============
 if (l_exc_exc_trans) call exc_exc_transitions(Xen,Xk,q)
 !
 if (l_shift_current) call shift_current(Xen,Xk,q)
 !
 if (l_exc_neq_arpes) call exc_neq_arpes(Xen,Xk,q)
 !
 ! CLEAN
 !
 call excitons_read(k,Xk,en,Xen,BSiq,"clean",.true.,io_err)
 !
 if((.not.l_sort).and.allocated(EXCITONS_user_indexes)) deallocate(EXCITONS_user_indexes)
 !
end subroutine
