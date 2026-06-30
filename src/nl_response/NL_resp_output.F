!
! License-Identifier: GPL
!
! Copyright (C) 2026 The Lumen Team
!
! Authors (see AUTHORS file for details): CA
!
subroutine NL_resp_output(Xw, xhi1_out,xhi2_out)
 !
 use pars,         ONLY:SP,schlen,pi
 use units,        ONLY:HA2EV
 use nl_resp,      ONLY:NR_n_freqs,NR_bands
 use frequency,    ONLY:w_samp
 use com,          ONLY:msg,of_open_close
 !
 implicit none
 !
 complex(SP),       intent(in) :: xhi1_out(NR_n_freqs,3)
 complex(SP),       intent(in) :: xhi2_out(NR_n_freqs,3,3)
 type(w_samp),      intent(in) :: Xw
 !
 ! Work Space
 !      
 character(schlen)  :: file_name(3)
 character(schlen)  :: headings(3,10)
 real(SP)           :: output_data(7)
 integer	    :: iw
 !
 ! File names and headings
 ! =========================
 file_name(1)='xhi1'
 file_name(2)='shift_current'
 file_name(3)='shg'
 !
 headings(:, 1)="E|eV]"
 headings(1, 2:7)=(/"Im(Xhi_x)","Re(Xhi_x)","Im(Xhi_y)","Re(Xhi_y)","Im(Xhi_z)","Im(Xhi_z)"/)
 headings(2, 2:4)=(/"SC_x","SC_y","SC_z"/)
 headings(3, 2:4)=(/"SHG_x","SHG_y","SHG_z"/)
 !     
 ! Linear response
 ! ===============
 call of_open_close(trim(file_name(1)),'ot')
 !
 call msg('o '//file_name(1),'# Xhi(w)')
 call msg('o '//file_name(1),'# Bands range    :',NR_bands,INDENT=0)
 call msg('o '//file_name(1),'#')
 call msg('o '//file_name(1),'#',headings(1,1:7),INDENT=0,USE_TABS=.TRUE.)
 !
 do iw=1,Xw%n_freqs
    output_data=(/real(Xw%p(iw))*HA2EV,aimag(xhi1_out(iw,1)),real(xhi1_out(iw,1)), &
&             aimag(xhi1_out(iw,2)),real(xhi1_out(iw,2)),aimag(xhi1_out(iw,3)),real(xhi1_out(iw,3))/)
     call msg('o '//file_name(1),'',output_data,INDENT=-2,USE_TABS=.true.)
 enddo
 call of_open_close(trim(file_name(1)))
 !
 ! Non-linear response
 ! ===================
 !
end subroutine NL_resp_output
