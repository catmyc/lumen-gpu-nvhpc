! 
! License-Identifier: GPL
!
! Copyright (C) 2026 The Yambo Team
!
! Authors (see AUTHORS file for details): CA
!
! headers
!
#include<y_memory.h>
!
subroutine NL_resp_driver(E,X,Xw,k,q,Dip)
 !
 use pars,           ONLY:pi,SP,cZERO,cONE,schlen
 use com,            ONLY:msg
 use electrons,      ONLY:levels,n_sp_pol
 use X_m,            ONLY:global_gauge,X_t
 use DIPOLES,        ONLY:DIPOLE_t
 use R_lattice,      ONLY:bz_samp,qindx_free
 use frequency,      ONLY:w_samp
 use y_memory_alloc
 !
 implicit none
 !
 ! Notice that E is never changed!
 !
 type(levels)      :: E
 type(bz_samp)     :: k,q
 type(X_t)         :: X(2)
 type(DIPOLE_t)    :: Dip
 type(w_samp)      :: Xw(2)
 !
end subroutine NL_resp_driver
