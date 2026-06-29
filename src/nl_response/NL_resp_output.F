!
! License-Identifier: GPL
!
! Copyright (C) 2026 The Lumen Team
!
! Authors (see AUTHORS file for details): CA
!
subroutine NL_output(title,header,n_col,xhi1_out,xhi2_out)
 !
 use pars,         ONLY:SP,schlen,pi
 use nl_resp,      ONLY:NR_n_freqs
 !
 implicit none
 !
 character(schlen), intent(in) :: title,header
 integer,           intent(in) :: n_col
 complex(SP),       intent(in) :: xhi2_out(NR_n_freqs,3,3)
 !
end subroutine NL_output
