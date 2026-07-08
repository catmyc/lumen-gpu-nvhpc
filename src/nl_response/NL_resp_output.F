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
 character(schlen)  :: xhi_file,nl_file(2)
 character(schlen)  :: headings(3,7),headings_dir(7)
 character(1)       :: dir(3)
 real(SP)           :: output_data(7)
 integer            :: iw,id,ifile
 !
 ! File names and headings
 ! =========================
 xhi_file='xhi1'
 nl_file(1)='shift_current'
 nl_file(2)='shg'
 !
 headings(:, 1)="E|eV]"
 headings(1, 2:7)=(/"Im(Xhi_x)","Re(Xhi_x)","Im(Xhi_y)","Re(Xhi_y)","Im(Xhi_z)","Im(Xhi_z)"/)
 headings(2, 2:4)=(/"SC_x","SC_y","SC_z"/)
 headings(3, 2:4)=(/"SHG_x","SHG_y","SHG_z"/)
 !     
 ! Linear response
 ! ===============
 call of_open_close(trim(xhi_file),'ot')
 !
 call msg('o '//xhi_file,'# Xhi(w)')
 call msg('o '//xhi_file,'# Bands range    :',NR_bands,INDENT=0)
 call msg('o '//xhi_file,'#')
 call msg('o '//xhi_file,'#',headings(1,1:7),INDENT=0,USE_TABS=.TRUE.)
 !
 do iw=1,Xw%n_freqs
    output_data=(/real(Xw%p(iw))*HA2EV,aimag(xhi1_out(iw,1)),real(xhi1_out(iw,1)), &
&             aimag(xhi1_out(iw,2)),real(xhi1_out(iw,2)),aimag(xhi1_out(iw,3)),real(xhi1_out(iw,3))/)
     call msg('o '//xhi_file,'',output_data,INDENT=-2,USE_TABS=.true.)
 enddo
 call of_open_close(trim(xhi_file))
 !
 ! Non-linear response
 ! ===================
 if(trim(NR_resp_func)=='sc') then
   ifile=1
 elseif(trim(NR_resp_func)=='shg') then
   ifile=2
 endif
 !
 dir(1)="x"
 dir(2)="y"
 dir(3)="z"
 !
 do id=1,3
   headings_dir=headings(ifile,1:7)//dir(id)
   call of_open_close(trim(nl_file(ifile)//"_"//dir(id)),'ot')
   call msg('o '//nl_file(ifile),'# '//NR_resp_func)
   call msg('o '//nl_file(ifile),'# Bands range    :',NR_bands,INDENT=0)
   call msg('o '//nl_file(ifile),'#')
   call msg('o '//nl_file(ifile),'#',headings_dir,INDENT=0,USE_TABS=.TRUE.)
   call of_open_close(trim(nl_file(ifile)))
 enddo
 !
end subroutine NL_resp_output
