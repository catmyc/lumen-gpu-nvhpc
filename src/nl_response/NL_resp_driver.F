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
 use frequency,      ONLY:w_samp,W_reset
 use DIPOLES,        ONLY:DIPOLE_t
 use R_lattice,      ONLY:bz_samp,qindx_free,k_map
 use nl_resp,        ONLY:NR_resp_func,NR_n_freqs,NR_dr,NR_er,NR_damp_type,NR_bands
 use y_memory_alloc
 !
 implicit none
 !
 type(levels),   intent(in) :: E
 type(bz_samp),  intent(inout) :: k
 type(bz_samp),  intent(in)    :: q
 type(DIPOLE_t), intent(in) :: Dip
 !
 ! Work Space
 !
 complex(SP), allocatable :: xhi2_out(:,:,:,:)
 complex(SP), allocatable :: xhi1_out(:,:)
 integer      :: io_err
 type(w_samp) :: Xw
 !
 YAMBO_ALLOC(xhi2_out,(NR_n_freqs,3,3,3))
 YAMBO_ALLOC(xhi1_out,(NR_n_freqs,3))
 !
 ! Energy points
 !===============
 call W_reset(Xw)
 Xw%n_freqs=NR_n_freqs
 Xw%er=NR_er
 Xw%dr=NR_dr
 Xw%damp_type=NR_damp_type
 call FREQUENCIES_setup(Xw)
 !
 ! Load Dipoles
 ! =============
 call DIPOLE_dimensions(E,Dip,NR_bands,(/0._SP,0._SP,0._SP/))
 call DIPOLE_IO(k,E,Dip,'read ',io_err,'DIP')
 if(io_err/=0) call error("Error in Dipoles I/O")
 call OVERLAPS_IO(k,E,Dip,'read',io_err,'DIP')
 if(io_err/=0) call error("Error in Overlaps I/O")
 !
 ! Map of the k-points along the reciprocal lattice directions (needed for the k-derivatives)
 !
 if(.not.allocated(k_map%k_map_dir)) call k_map_nearest_by_dir(k,k_map)
 !
 ! Linear response is just as example
 ! ==================================
 call Xhi1(E,k,Xw,xhi1_out)
 !
 ! Nonlinear response function
 ! ===========================
 if(trim(NR_resp_func)=='sc') then
   call Shift_Current(E,k,Xw,xhi2_out)
 elseif(trim(NR_resp_func)=='ic') then
   call Injection_Current(E,k,Xw,xhi2_out)
 elseif(trim(NR_resp_func)=='shg') then
   call error("SHG not implemented yet")
 else
   call error("Unknown response function "//trim(NR_resp_func)//" (use sc, ic or shg)")
 endif
 !
 ! Print output
 ! ============
 call NL_resp_output(Xw, xhi1_out, xhi2_out)
 !
 YAMBO_FREE(xhi2_out)
 YAMBO_FREE(xhi1_out)
 !
end subroutine NL_resp_driver
