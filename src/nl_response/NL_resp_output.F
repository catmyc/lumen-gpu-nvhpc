!
! License-Identifier: GPL
!
! Copyright (C) 2026 The Lumen Team
!
! Authors (see AUTHORS file for details): CA
!
subroutine NL_resp_output(xhi1_out,xhi2_out)
 !
 use pars,         ONLY:SP,schlen,pi
 use nl_resp,      ONLY:NR_n_freqs
 !
 implicit none
 !
 character(schlen), intent(in) :: title,header
 integer,           intent(in) :: n_col
 complex(SP),       intent(in) :: xhi&_out(NR_n_freqs,3)
 complex(SP),       intent(in) :: xhi2_out(NR_n_freqs,3,3)
 character(schlen)  :: file_name(3)
 character(schlen)  :: headings(3,10)
 !
 ! File names and headings
 ! =========================
 file_name(1)='xhi1'
 file_name(2)='shift_current'
 file_name(3)='shg'
 !
 headings(:, 1)="E|eV]"
 headings(1, 2:4)=(/"Xhi_x","Xhi_y","Xhi_z"/)
 headings(2, 2:4)=(/"SC_x","SC_y","SC_z"/)
 headings(3, 2:4)=(/"SHG_x","SHG_y","SHG_z"/)
 !     
 ! Linear response
 ! ===============
 call of_open_close(trim(file_name(1)),'ot')
 call of_open_close(trim(file_name(1)))
 !
 ! Non-linear response
 ! ===================
 !
end subroutine NL_resp_output
