!
! License-Identifier: GPL
!
! Copyright (C) 2026 The Lumen Team
!
! Authors (see AUTHORS file for details): CA
!
subroutine NL_resp_output(Xw, xhi1_out, xhi2_out)
 !
 ! Output of the linear (xhi1) and second-order responses:
 !   NRfunc = "sc"  -> shift_current_<a>     sigma^{abc}(0;w,-w)
 !   NRfunc = "ic"  -> injection_current_<a> eta^{abc}(0;w,-w)
 !   NRfunc = "shg" -> shg_<a>               chi^{abc}(-2w;w,w)
 ! One file for each current direction a = x,y,z; columns are the 6 (b,c) components
 ! xx,yy,zz,yz,xz,xy (real and imaginary parts). For the injection current
 ! Im eta^{abc} (b/=c) is the circular, Re eta^{abc} the linear injection.
 !
 ! The responses are computed in atomic units and converted according to NRUnits:
 !
 !   NRUnits    xhi1            shg              shift current             injection current
 !   "esu"      dimensionless   esu (cm/statV)   esu = cm^2/(statC s)      esu = cm^2/(statC s^2)   (default)
 !   "au"       a.u.            a.u.             a.u.                      a.u.
 !   "SI"       SI (4 pi xhi)   m/V              A/V^2                     A/(V^2 s)
 !
 ! esu = Gaussian units: J in statA/cm^2, E in statV/cm, P in statC/cm^2.
 ! YamboPy (Xn_from_sine etc.) has the same choice through the keyword units='esu' (default),
 ! 'au' or 'SI', for both X_probe_order_n and Sigma_probe_order_n; the units are written in
 ! the header of its output files. (Older YamboPy versions gave the currents always in SI:
 ! 1 A/V^2 = 2.6944E+14 esu.)
 !
 ! Conversion factors (CODATA 2018), for one atomic unit:
 !   sigma : e^3/(hbar E_h)              = 8.9453E-06 A/V^2
 !           a0^2/(e t_au)                = 2.4102E+09 esu
 !   eta   : e^3/(hbar E_h) / t_au       = 3.6981E+11 A/(V^2 s)
 !           a0^2/(e t_au^2)              = 9.9641E+25 esu
 !   chi2  : 4 pi e a0/E_h               = 2.4437E-11 m/V
 !           e a0 c 1E-4/E_h              = 5.8303E-08 esu (cm/statV)
 ! (YamboPy uses rounded constants: its numbers differ by less than 0.05%.)
 !
 use pars,         ONLY:SP,DP,schlen,lchlen,pi
 use units,        ONLY:HA2EV
 use nl_resp,      ONLY:NR_n_freqs,NR_bands,NR_resp_func,NR_units,NR_dr,NR_damp_type,NR_deg_thr
 use frequency,    ONLY:w_samp
 use com,          ONLY:msg,of_open_close
 use stderr,       ONLY:STRING_same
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
 !
 ! physical constants (CODATA 2018, SI)
 real(DP), parameter :: e_SI   =1.602176634E-19_DP
 real(DP), parameter :: hbar_SI=1.054571817E-34_DP
 real(DP), parameter :: Eh_SI  =4.3597447222071E-18_DP
 real(DP), parameter :: a0_SI  =5.29177210903E-11_DP
 real(DP), parameter :: c_SI   =2.99792458E+08_DP
 !
 character(schlen)  :: nl_file(4),fname,title(4),units_str(4),tag(4),units_mode
 character(lchlen)  :: note(4,3)
 character(schlen)  :: headings(7),headings_nl(1+2*n_cmp)
 character(1)       :: dir(3)
 real(SP)           :: output_data(7),output_nl(1+2*n_cmp),fac(4)
 real(DP)           :: sigma_SI,eta_SI,chi2_SI,chi2_esu,t_au,sigma_esu,eta_esu,e_esu,a0_cm
 integer            :: iw,id,ifile,ic,i_n
 !
 dir=(/"x","y","z"/)
 !
 ! Conversion factors from atomic units
 ! ====================================
 t_au    =hbar_SI/Eh_SI
 sigma_SI=(e_SI/hbar_SI)*(e_SI/Eh_SI)*e_SI           ! A/V^2      (written to avoid underflow)
 eta_SI  =sigma_SI/t_au                              ! A/(V^2 s)
 chi2_SI =4._DP*real(pi,DP)*e_SI*a0_SI/Eh_SI         ! m/V
 chi2_esu=e_SI*a0_SI*c_SI*1.E-4_DP/Eh_SI             ! cm/statV
 e_esu   =e_SI*c_SI*10._DP                           ! statC
 a0_cm   =a0_SI*100._DP                              ! cm
 sigma_esu=(a0_cm/e_esu)*(a0_cm/t_au)                ! cm^2/(statC s)   = statA cm^-2/(statV cm^-1)^2
 eta_esu =sigma_esu/t_au                             ! cm^2/(statC s^2)
 !
 units_mode=NR_units
 if (len_trim(units_mode)==0) units_mode='esu'
 !
 if (STRING_same(units_mode,'esu')) then
   fac=(/1._SP,real(sigma_esu,SP),real(chi2_esu,SP),real(eta_esu,SP)/)
   units_str(1)='dimensionless (Gaussian/atomic units), as YamboPy X_probe_order_1'
   units_str(2)='esu = cm^2/(statC s) = statA cm^-2/(statV/cm)^2   (1 A/V^2 = 2.6944E+14 esu)'
   units_str(3)='esu (cm/statV), as YamboPy X_probe_order_2'
   units_str(4)='esu = cm^2/(statC s^2)   (1 A/(V^2 s) = 2.6944E+14 esu)'
 elseif (STRING_same(units_mode,'au')) then
   fac=1._SP
   units_str(1)='atomic units (dimensionless)'
   write(units_str(2),'(a,es12.5,a)') 'atomic units: 1 a.u. =',sigma_SI*1.E6_DP,' muA/V^2'
   write(units_str(3),'(a,es12.5,a)') 'atomic units: 1 a.u. =',chi2_SI*1.E12_DP,' pm/V'
   write(units_str(4),'(a,es12.5,a)') 'atomic units: 1 a.u. =',eta_SI,' A/(V^2 s)'
 elseif (STRING_same(units_mode,'SI')) then
   fac=(/real(4._DP*pi,SP),real(sigma_SI,SP),real(chi2_SI,SP),real(eta_SI,SP)/)
   units_str(1)='SI, dimensionless (chi_SI = 4 pi chi_Gaussian)'
   units_str(2)='A/V^2'
   units_str(3)='m/V'
   units_str(4)='A/(V^2 s)'
 else
   call error(' NRUnits must be one of: esu, au, SI')
 endif
 !
 ! File names and headings
 ! =========================
 nl_file(1)='xhi1'
 nl_file(2)='shift_current'
 nl_file(3)='shg'
 nl_file(4)='injection_current'
 !
 title(1)    ='Linear susceptibility chi^{aa}(w) (sum over states), P(w) = chi(w) E(w)'
 title(2)    ='Shift current conductivity sigma^{abc}(0;w,-w), J^a_DC = 2 sigma^{abc} E^b(w) E^c(-w)'
 title(3)    ='Second harmonic susceptibility chi^{abc}(-2w;w,w), P^a(2w) = chi^{abc} E^b(w) E^c(w)'
 title(4)    ='Injection current rate eta^{abc}(0;w,-w), dJ^a/dt = eta^{abc} E^b(w) E^c(-w)'
 tag(1)='Xhi'
 tag(2)='SC'
 tag(3)='X2'
 tag(4)='IC'
 note=' '
 note(1,1)='Normalization: per unit volume of the cell (2D systems: rescale by L_z/t_eff)'
 note(2,1)=note(1,1)
 note(3,1)=note(1,1)
 note(4,1)=note(1,1)
 note(2,2)='Electron charge -e (same sign of the Lumen real-time current). YamboPy order 0 (Sigma_probe_order_0)'
 note(2,3)='contains -2 sigma: multiply it by -1/2 to compare with this file. Ibanez-Azpiroz et al. use e>0 (opposite sign).'
 note(3,2)='Same convention of YamboPy X_probe_order_2: P(2w) = chi E(w)E(w), E(t) = E0 sin(wt), E(w) = i E0/2.'
 note(4,2)='Im eta^{abc} (b/=c): circular injection; Re eta^{abc}: linear injection (zero with time reversal).'
 !
 headings(1)  ="E[eV]"
 headings(2:7)=(/"Im(Xhi_x)","Re(Xhi_x)","Im(Xhi_y)","Re(Xhi_y)","Im(Xhi_z)","Re(Xhi_z)"/)
 !
 ! Linear response
 ! ===============
 call of_open_close(trim(nl_file(1)),'ot')
 !
 call msg('o '//trim(nl_file(1)),'# '//trim(title(1)))
 call msg('o '//trim(nl_file(1)),'# Units          : '//trim(units_str(1)))
 call msg('o '//trim(nl_file(1)),'# '//trim(note(1,1)))
 call header_common(nl_file(1))
 call msg('o '//trim(nl_file(1)),'#')
 call msg('o '//trim(nl_file(1)),'#',headings,INDENT=0,USE_TABS=.TRUE.)
 call msg('o '//trim(nl_file(1)),'#')
 !
 do iw=1,Xw%n_freqs
   output_data=(/real(Xw%p(iw))*HA2EV,aimag(xhi1_out(iw,1)),real(xhi1_out(iw,1)), &
&                aimag(xhi1_out(iw,2)),real(xhi1_out(iw,2)),aimag(xhi1_out(iw,3)),real(xhi1_out(iw,3))/)
   output_data(2:7)=output_data(2:7)*fac(1)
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
   call msg('o '//trim(fname),'# Units          : '//trim(units_str(ifile)))
   do i_n=1,3
     if (len_trim(note(ifile,i_n))>0) call msg('o '//trim(fname),'# '//trim(note(ifile,i_n)))
   enddo
   call header_common(fname)
   call msg('o '//trim(fname),'# Columns        : 1 = photon energy [eV]; then Re and Im of the (b,c) components')
   call msg('o '//trim(fname),'#                  xx, yy, zz, yz, xz, xy of the tensor with first index a = '//dir(id))
   call msg('o '//trim(fname),'#')
   call msg('o '//trim(fname),'#',headings_nl,INDENT=0,USE_TABS=.TRUE.)
   call msg('o '//trim(fname),'#')
   !
   do iw=1,Xw%n_freqs
     output_nl(1)=real(Xw%p(iw))*HA2EV
     do ic=1,n_cmp
       output_nl(2*ic)  = real(xhi2_out(iw,id,cmp_b(ic),cmp_c(ic)))*fac(ifile)
       output_nl(2*ic+1)=aimag(xhi2_out(iw,id,cmp_b(ic),cmp_c(ic)))*fac(ifile)
     enddo
     call msg('o '//trim(fname),'',output_nl,INDENT=-2,USE_TABS=.true.)
   enddo
   !
   call of_open_close(trim(fname))
   !
 enddo
 !
 contains
   !
   subroutine header_common(file)
     character(*), intent(in) :: file
     call msg('o '//trim(file),'# Output units   : '//trim(units_mode)//'  (NRUnits = esu | au | SI)')
     call msg('o '//trim(file),'# Bands range    :',NR_bands,INDENT=0)
     call msg('o '//trim(file),'# Broadening     : '//trim(NR_damp_type)//', eta [eV] =',NR_dr*HA2EV,INDENT=0)
     call msg('o '//trim(file),'# Degeneracy thr : [meV] (NRDegThr) =',NR_deg_thr*HA2EV*1000._SP,INDENT=0)
   end subroutine header_common
   !
end subroutine NL_resp_output
