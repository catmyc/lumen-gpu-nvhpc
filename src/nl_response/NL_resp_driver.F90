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
 use nl_resp,        ONLY:NR_resp_func,NR_n_freqs,NR_dr,NR_er,NR_damp_type,NR_bands,NR_deg_thr,NR_deg_stats
 use units,          ONLY:HA2EV
 use parallel_int,   ONLY:PP_redux_wait
 use parallel_int,   ONLY:PARALLEL_global_indexes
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
 ! All the k-points are loaded on every CPU ("Kdef" scheme): the finite differences in k
 ! need the dipoles and the overlaps at the neighbours of each k.
 call DIPOLE_dimensions(E,Dip,NR_bands,(/0._SP,0._SP,0._SP/))
 call DIPOLE_IO(k,E,Dip,'read ',io_err,'Kdef')
 if(io_err/=0) call error("Error in Dipoles I/O")
 call OVERLAPS_IO(k,E,Dip,'read',io_err,'Kdef')
 if(io_err/=0) call error("Error in Overlaps I/O")
 !
 ! Map of the k-points along the reciprocal lattice directions (needed for the k-derivatives)
 !
 if(.not.allocated(k_map%k_map_dir)) call k_map_nearest_by_dir(k,k_map)
 !
 ! Parallel distribution of k-points and frequencies (NR_CPU / NR_ROLEs = "w k")
 ! ===========================================================================
 call PARALLEL_global_indexes(E,k,q," ",RESET=.TRUE.)
 call PARALLEL_global_indexes(E,k,q,"NL_Response")
 !
 ! Linear response is just as example
 ! ==================================
 call Xhi1(E,k,Xw,xhi1_out)
 !
 ! Degeneracy threshold for the k-derivatives (NRDegThr)
 ! ======================================================
 ! Bands closer than NR_deg_thr are treated as one degenerate group (non-Abelian covariant
 ! derivative, no xi = DH/(i w) correction). Grouping two transitions is accurate as long as
 ! their splitting is << eta, hence the default 0.25*eta (minimum 1E-5 Ha).
 if (NR_deg_thr<0._SP) NR_deg_thr=max(0.25_SP*minval(NR_dr),1.E-5_SP)
 call msg('r','[NR] Degeneracy threshold [meV]',NR_deg_thr*HA2EV*1000._SP)
 NR_deg_stats=0._SP
 !
 ! Nonlinear response function
 ! ===========================
 if(trim(NR_resp_func)=='sc') then
   call NR_Shift_Current(E,k,Xw,xhi2_out)
 elseif(trim(NR_resp_func)=='ic') then
   call Injection_Current(E,k,Xw,xhi2_out)
 elseif(trim(NR_resp_func)=='shg') then
   call SHG(E,k,Xw,xhi2_out)
 else
   call error("Unknown response function "//trim(NR_resp_func)//" (use sc, ic or shg)")
 endif
 !
 ! Diagnostics of the degeneracy threshold (operator method: sc and shg)
 if (trim(NR_resp_func)=='sc'.or.trim(NR_resp_func)=='shg') then
   call PP_redux_wait(NR_deg_stats)
   ! Information only: a few nearly degenerate pairs (e.g. close to a high-symmetry point) can
   ! dominate the result even when their percentage is small. Check the convergence with
   ! two thresholds (e.g. 0.1*eta and 0.25*eta) and two k-grids.
   if (NR_deg_stats(2)>0._SP) then
     call msg('r','[NR] Intra-block pairs grouped by NRDegThr [%]',100._SP*NR_deg_stats(1)/NR_deg_stats(2))
   endif
 endif
 !
 ! Print output
 ! ============
 call NL_resp_output(Xw, xhi1_out, xhi2_out)
 !
 YAMBO_FREE(xhi2_out)
 YAMBO_FREE(xhi1_out)
 !
 call PARALLEL_global_indexes(E,k,q," ",RESET=.TRUE.)
 !
end subroutine NL_resp_driver
