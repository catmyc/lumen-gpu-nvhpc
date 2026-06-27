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
subroutine Shift_Current(E,k,q,Dip,xhi_out)
 !
 use pars,           ONLY:pi,SP,cZERO,cONE,schlen
 use electrons,      ONLY:levels,n_sp_pol
 use DIPOLES,        ONLY:DIPOLE_t
 use R_lattice,      ONLY:bz_samp
 use nl_res,         ONLY:NR_n_freqs
 use y_memory_alloc
 !
 implicit none
 !
 type(levels),   intent(in) :: E
 type(bz_samp),  intent(in) :: k,q
 type(DIPOLE_t), intent(in) :: Dip
 complex(SP),   intent(out) :: xhi_out(NR_n_freqs,3)
 !
 ! Work Space
 !
 xhi_out=cZERO
 !
end subroutine Shift_Current
