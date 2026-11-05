!
! License-Identifier: GPL
!
! Copyright (C) 2026 The Lumen Team
!
! Authors (see AUTHORS file for details): CA
!
subroutine NL_resp_output(Xw, xhi1_out, xhi2_out)
 !
 ! Output of the linear (xhi1) and second-order DC responses:
 !   NRfunc = "sc"  -> shift_current_<a>     sigma^{abc}(0;w,-w)  [a.u., 1 a.u. = 8.9453 muA/V^2]
 !   NRfunc = "ic"  -> injection_current_<a> eta^{abc}(0;w,-w)    [a.u., 1 a.u. = 3.6981E+11 A/(V^2 s)]
 !   NRfunc = "shg" -> shg_<a>               chi^{abc}(-2w;w,w)   [a.u., 1 a.u. = 24.438 pm/V]
 ! One file for each current direction a = x,y,z; columns are the 6 (b,c) components
 ! xx,yy,zz,yz,xz,xy (real and imaginary parts). For the injection current
 ! Im eta^{abc} (b/=c) is the circular, Re eta^{abc} the linear injection.
 !
 use pars,         ONLY:SP,schlen
 use units,        ONLY:HA2EV
 use nl_resp,      ONLY:NR_n_freqs,NR_bands,NR_resp_func
 use frequency,    ONLY:w_samp
 use com,          ONLY:msg,of_open_close
 !
 implicit none
 !
 complex(SP),       intent(in) :: xhi1_out(NR_n_freqs,3)
 complex(SP),       intent(in) :: xhi2_out(NR_n_freqs,3,3,3)
 type(w_samp),      intent(in) :: Xw
 !
 ! Work Space
 !
 integer, parameter :: n_cmp=6
 integer, parameter :: cmp_b(n_cmp)=(/1,2,3,2,1,1/)
 integer, parameter :: cmp_c(n_cmp)=(/1,2,3,3,3,2/)
 character(schlen)  :: nl_file(4),fname,title(4),units_str(4),tag(4)
 character(schlen)  :: headings(7),headings_nl(1+2*n_cmp)
 character(1)       :: dir(3)
 real(SP)           :: output_data(7),output_nl(1+2*n_cmp)
 integer            :: iw,id,ifile,ic
 !
 dir=(/"x","y","z"/)
 !
 ! File names and headings
 ! =========================
 nl_file(1)='xhi1'
 nl_file(2)='shift_current'
 nl_file(3)='shg'
 nl_file(4)='injection_current'
 !
 title(2)    ='Shift current conductivity sigma^{abc}(0;w,-w)'
 title(3)    ='Second harmonic susceptibility chi^{abc}(-2w;w,w) (Berry-phase polarization)'
 title(4)    ='Injection current rate eta^{abc}(0;w,-w), dJ^a/dt = eta^{abc} E^b(w) E^c(-w)'
 units_str(2)='Atomic units: 1 a.u. = 8.9453 muA/V^2'
 units_str(3)='Atomic units (P = chi E E): 1 a.u. = 24.438 pm/V'
 units_str(4)='Atomic units: 1 a.u. = 3.6981E+11 A/(V^2 s)'
 tag(2)='SC'
 tag(3)='X2'
 tag(4)='IC'
 !
 headings(1)  ="E[eV]"
 headings(2:7)=(/"Im(Xhi_x)","Re(Xhi_x)","Im(Xhi_y)","Re(Xhi_y)","Im(Xhi_z)","Re(Xhi_z)"/)
 !
 ! Linear response
 ! ===============
 call of_open_close(trim(nl_file(1)),'ot')
 !
 call msg('o '//trim(nl_file(1)),'# Xhi(w)')
 call msg('o '//trim(nl_file(1)),'# Bands range    :',NR_bands,INDENT=0)
 call msg('o '//trim(nl_file(1)),'#')
 call msg('o '//trim(nl_file(1)),'#',headings,INDENT=0,USE_TABS=.TRUE.)
 call msg('o '//trim(nl_file(1)),'#')
 !
 do iw=1,Xw%n_freqs
   output_data=(/real(Xw%p(iw))*HA2EV,aimag(xhi1_out(iw,1)),real(xhi1_out(iw,1)), &
&                aimag(xhi1_out(iw,2)),real(xhi1_out(iw,2)),aimag(xhi1_out(iw,3)),real(xhi1_out(iw,3))/)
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
 elseif(trim(NR_resp_func)=='ic') then
   ifile=4
 else
   return
 endif
 !
 do id=1,3
   !
   fname=trim(nl_file(ifile))//"_"//dir(id)
   !
   headings_nl(1)="E[eV]"
   do ic=1,n_cmp
     headings_nl(2*ic)  ="Re "//trim(tag(ifile))//"_"//dir(id)//dir(cmp_b(ic))//dir(cmp_c(ic))
     headings_nl(2*ic+1)="Im "//trim(tag(ifile))//"_"//dir(id)//dir(cmp_b(ic))//dir(cmp_c(ic))
   enddo
   !
   call of_open_close(fname,'ot')
   call msg('o '//trim(fname),'# '//trim(title(ifile)))
   call msg('o '//trim(fname),'# Current direction : '//dir(id))
   call msg('o '//trim(fname),'# '//trim(units_str(ifile)))
   call msg('o '//trim(fname),'# Bands range    :',NR_bands,INDENT=0)
   call msg('o '//trim(fname),'#')
   call msg('o '//trim(fname),'#',headings_nl,INDENT=0,USE_TABS=.TRUE.)
   call msg('o '//trim(fname),'#')
   !
   do iw=1,Xw%n_freqs
     output_nl(1)=real(Xw%p(iw))*HA2EV
     do ic=1,n_cmp
       output_nl(2*ic)  = real(xhi2_out(iw,id,cmp_b(ic),cmp_c(ic)))
       output_nl(2*ic+1)=aimag(xhi2_out(iw,id,cmp_b(ic),cmp_c(ic)))
     enddo
     call msg('o '//trim(fname),'',output_nl,INDENT=-2,USE_TABS=.true.)
   enddo
   !
   call of_open_close(trim(fname))
   !
 enddo
 !
end subroutine NL_resp_output
