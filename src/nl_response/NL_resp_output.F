!
! License-Identifier: GPL
!
! Copyright (C) 2026 The Lumen Team
!
! Authors (see AUTHORS file for details): CA
!
subroutine NL_output(title,header,n_col,n_freqs,xhi_out)
 !
 use pars,         ONLY:SP,schlen,pi
 !
 character(schlen), intent(in) :: title,header
 integer,           intent(in) :: n_col
 complex(SP),       intent(in) :: xhi_out(n_freqs,3,3)
 !
 implicit none
 !
end subroutine NL_output
