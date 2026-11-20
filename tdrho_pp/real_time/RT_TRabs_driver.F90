!
! License-Identifier: GPL
!
! Copyright (C) 2021 The Yambo Team
!
! Authors (see AUTHORS file for details): DS AM
!
! headers
!
#include<y_memory.h>
!
subroutine RT_transient_absorption_driver(k,Xk,en,Xen,q)
 !
 use pars,          ONLY:SP,pi,schlen
 use R_lattice,     ONLY:bz_samp
 use stderr,        ONLY:intc
 use electrons,     ONLY:levels
 use YPPm,          ONLY:BSiq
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
 logical              :: l_flag,warn
 integer ,allocatable :: BS_E_degs(:)
 real(SP),allocatable :: Res(:)
 !... I/0
 integer              :: iq,io_err
 !
 call section('*','Transient absorption')
 !
 warn=.true.
 !
 call excitons_read(k,Xk,en,Xen,BSiq,"check",warn,io_err)
 !
 if (io_err==0) call excitons_read(k,Xk,en,Xen,BSiq,"eigenvalues",warn,io_err)
 !
 if (io_err/=0) then
   call warning("BSE databases not found. IP transient absorption")
   call RT_transient_absorption(Xen,Xk,q)
   return
 endif
 !
 call excitons_read(k,Xk,en,Xen,BSiq,"eigenvectors",warn,io_err)
 !
 allocate(BS_E_degs(BSS_n_eig))
 allocate(Res(BSS_n_eig))
 call excitons_get_user_states(BS_E_degs,Res,BSS_n_eig,.true.)
 deallocate(BS_E_degs)
 deallocate(Res)
 ! 
 ! Transient absorption 
 !======================
 call RT_transient_absorption(Xen,Xk,q)
 !
 ! CLEAN
 !
 call excitons_read(k,Xk,en,Xen,BSiq,"clean",warn,io_err)
 !
end subroutine
