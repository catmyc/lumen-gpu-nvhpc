! 
! License-Identifier: GPL
!
! Copyright (C) 2026 The Lumen Team
!
! Authors (see AUTHORS file for details): AC
!
! headers
!
#include<y_memory.h>
!
module nl_resp
 !
 use pars,            ONLY:SP,schlen
 !
 implicit none
 !
 integer  :: NR_bands(2)
 integer  :: NR_nbands
 integer  :: NR_n_freqs
 real(SP) :: NR_er(2)
 real(SP) :: NR_dr(2)
 character(schlen) :: NR_damp_type
 character(schlen) :: NR_resp_func
 character(schlen) :: NR_units      ! output units: esu (default), au, SI
 real(SP) :: NR_deg_thr              ! degeneracy threshold [Ha] for the k-derivatives (NRDegThr)
                                     ! < 0 (default): 0.25*eta, set in NL_resp_driver
 real(SP) :: NR_deg_stats(2)         ! (1) intra-block pairs grouped only because of NR_deg_thr
                                     ! (2) all intra-block pairs (NR_operator_derivative)
 !
end module nl_resp
