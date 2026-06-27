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
subroutine NL_resp_driver(E,k,q,Dip)
 !
 use pars,           ONLY:pi,SP,cZERO,cONE,schlen
 use com,            ONLY:msg
 use electrons,      ONLY:levels,n_sp_pol
 use X_m,            ONLY:global_gauge
 use DIPOLES,        ONLY:DIPOLE_t
 use R_lattice,      ONLY:bz_samp,qindx_free
 use nl_res,         ONLY:NR_resp_func,NR_n_freqs
 use y_memory_alloc
 !
 implicit none
 !
 type(levels),   intent(in) :: E
 type(bz_samp),  intent(in) :: k,q
 type(DIPOLE_t), intent(in) :: Dip
 !
 ! Work Space
 !
 complex(SP), allocatable :: xhi_out(:,:)
 !
 YAMBO_ALLOC(xhi_out(NR_n_freqs,3))
 !
 if(trim(NR_resp_func)=='sc') then
   call Shift_Current(E,k,q,Dip,xhi_out)
 elseif(trim(NR_resp_func)=='shg') then
   call error("SHG not implemented yet")
 else
   call error("Unknown response function")
 endoif
 !
 ! Print output
 !
end subroutine NL_resp_driver
