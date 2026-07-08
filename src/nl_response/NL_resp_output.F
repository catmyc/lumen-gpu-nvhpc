!
! License-Identifier: GPL
!
! Copyright (C) 2026 The Lumen Team
!
! Authors (see AUTHORS file for details): CA
!
subroutine NL_resp_output(Xw, xhi1_out, xhi2_out)
 !
 use pars,         ONLY:SP,schlen,pi
 use units,        ONLY:HA2EV
 use nl_resp,      ONLY:NR_n_freqs,NR_bands,NR_resp_func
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
 character(schlen)  :: nl_file(3),fname
 character(schlen)  :: headings(3,7),headings_dir(7)
 character(1)       :: dir(3)
 real(SP)           :: output_data(7)
 integer            :: iw,id,ifile
 !
 ! File names and headings
 ! =========================
 nl_file(1)='xhi1'
 nl_file(2)='shift_current'
 nl_file(3)='shg'
 !
 headings(:, 1)="E|eV]"
 headings(1, 2:7)=(/"Im(Xhi_x)","Re(Xhi_x)","Im(Xhi_y)","Re(Xhi_y)","Im(Xhi_z)","Im(Xhi_z)"/)
 headings(2, 2:7)=(/"Im SC_xx","Re SC_xx","Im SC_yy","Re SC_yy","Im SC_zz","Re SC_zz"/)
 headings(3, 2:7)=(/"Im SHG_xx","Re SHG_xx","Im SHG_yy","Re SHG_yy","Im SHG_zz","Re SHG_zz"/)
 !     
 ! Linear response
 ! ===============
 call of_open_close(trim(nl_file(1)),'ot')
 !
 call msg('o '//trim(nl_file(1)),'# Xhi(w)')
 call msg('o '//trim(nl_file(1)),'# Bands range    :',NR_bands,INDENT=0)
 call msg('o '//trim(nl_file(1)),'#')
 call msg('o '//trim(nl_file(1)),'#',headings(1,1:7),INDENT=0,USE_TABS=.TRUE.)
 !
 do iw=1,Xw%n_freqs
    output_data=(/real(Xw%p(iw))*HA2EV,aimag(xhi1_out(iw,1)),real(xhi1_out(iw,1)), &
&             aimag(xhi1_out(iw,2)),real(xhi1_out(iw,2)),aimag(xhi1_out(iw,3)),real(xhi1_out(iw,3))/)
     call msg('o '//trim(nl_file(1)),'',output_data,INDENT=-2,USE_TABS=.true.)
 enddo
 call of_open_close(trim(nl_file(1)))
 !
 ! Non-linear response
 ! ===================
 if(trim(NR_resp_func)=='sc') then
   ifile=2
 elseif(trim(NR_resp_func)=='shg') then
   ifile=3
 endif
 !
 dir(1)="x"
 dir(2)="y"
 dir(3)="z"
 !
 do id=1,3
   headings_dir=headings(ifile,1:7)//dir(id)
   fname=trim(nl_file(ifile))//"_"//dir(id)
   call of_open_close(fname,'ot')
   call msg('o '//trim(nl_file(ifile)),'# '//NR_resp_func)
   call msg('o '//trim(nl_file(ifile)),'# Bands range    :',NR_bands,INDENT=0)
   call msg('o '//trim(nl_file(ifile)),'#')
   call msg('o '//trim(nl_file(ifile)),'#',headings_dir,INDENT=0,USE_TABS=.TRUE.)
   call of_open_close(trim(nl_file(ifile)))
 enddo
 !
end subroutine NL_resp_output
