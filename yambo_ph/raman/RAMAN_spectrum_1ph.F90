!
! License-Identifier: GPL
!
! Copyright (C) 2025-2026 the Lumen team
!              https://www.lumen-code.org
!
! Authors (see AUTHORS file for details): PMI
!
! Broadened 1-phonon Raman spectrum
!
! headers
!
#include<y_memory.h>
!
subroutine RAMAN_spectrum_1ph(kind_label)
 !! **RAMAN_spectrum_1ph - Broadened 1-phonon Raman spectrum (Stokes)**
 !!
 !! Implements Eq. (D1) of Phys. Rev. B 113, 085201 (2026):
 !!
 !!   I(E) ~ sum_nu [ sum_ab |R_ab(nu, omega_L)|^2 ] * delta(E - omega_nu)
 !!
 !! with the delta-function replaced by a Lorentzian (default) or Gaussian
 !! profile of FWHM RamanSpectBroad [cm-1].
 !!
 !! One output file is written for each laser energy of the RamanOmRange grid:
 !!
 !!   o-raman_1ph_<kind>_spectrum_<omega_L>eV
 !!
 !! Each file contains:
 !!   - the unbroadened per-mode peaks as comment lines (mode, shift, intensity)
 !!   - the broadened spectrum: shift[cm-1] | intensity | shift[eV]
 !!     (intensity is column 2 so a plain "u 1:2" plot gives the spectrum)
 !!
 !! The unpolarised D1 sum is used: I_nu = sum_ab |R_ab(nu)|^2.
 !! A polarised |e_out . R . e_in|^2 branch can be added in mode_intensity().
 !!
 !! Acoustic modes below RamanPhTresh are NOT removed from the
 !! spectrum: they appear with whatever (typically zero) intensity comes out
 !! of the tensor calculation.
 !
 use pars,           ONLY:SP,schlen,rZERO,pi
 use units,          ONLY:HA2EV,HA2CMm1
 use ELPH,           ONLY:ph_freqs_sq,elph_branches,Q_io_map
 use RAMAN,          ONLY:RAMAN_tensor_1ph_vs_omega,RAMAN_omega_grid,RAMAN_n_omega, &
&                         RAMAN_npol,RAMAN_spect_range,RAMAN_spect_broad,RAMAN_spect_shape
 use com,            ONLY:msg,of_open_close
 !
 use y_memory_alloc
 !
 implicit none
 !
 character(*), intent(in) :: kind_label   ! 'ip' or 'exc' (output tag only)
 !
 ! Work Space
 !
 integer  :: iw,il_idx,ie,ne_spec,nmodes,iq_db,npol
 real(SP) :: fwhm,sigma,hwhm,emin,emax,step,de,profile
 real(SP) :: output_data(3)
 real(SP), allocatable :: ph_cm1(:),I_mode(:),shift_cm1(:),spectrum(:)
 character(schlen) :: fname,ch
 logical  :: l_gauss
 !
 ! Checks
 !
 if (.not.allocated(RAMAN_tensor_1ph_vs_omega)) &
&  call error('[RAMAN] Spectrum requested but the 1-phonon Raman tensor is not available')
 !
 if (RAMAN_n_omega<1.or..not.allocated(RAMAN_omega_grid)) &
&  call error('[RAMAN] No laser energy provided for the Raman spectrum (set RamanOmRange)')
 !
 if (any(RAMAN_omega_grid(:RAMAN_n_omega)<=rZERO)) &
&  call error('[RAMAN] Non-positive laser energy in RamanOmRange: cannot build the Raman spectrum')
 !
 fwhm=RAMAN_spect_broad
 if (fwhm<=rZERO) call error('[RAMAN] RamanSpectBroad (FWHM) must be > 0')
 !
 select case (trim(RAMAN_spect_shape))
   case ('lorentzian','Lorentzian','LORENTZIAN')
     l_gauss=.false.
   case ('gaussian','Gaussian','GAUSSIAN')
     l_gauss=.true.
   case default
     call error('[RAMAN] RamanSpectShape must be "lorentzian" or "gaussian"')
 end select
 !
 sigma=fwhm/(2._SP*sqrt(2._SP*log(2._SP)))
 hwhm =fwhm/2._SP
 !
 npol=min(RAMAN_npol,3)
 !
 ! Phonon energies at Gamma in cm-1
 !
 nmodes=elph_branches(2)-elph_branches(1)+1
 iq_db =Q_io_map(1)
 YAMBO_ALLOC(ph_cm1,(nmodes))
 do il_idx=1,nmodes
   ph_cm1(il_idx)=sqrt(abs(ph_freqs_sq(iq_db,il_idx+elph_branches(1)-1)))*HA2CMm1
 enddo
 !
 ! Stokes-shift axis [cm-1].
 ! Auto grid follows yambopy's ip_raman_spectrum_oneph:
 !   emin = min(0, min(ph)-5*FWHM), emax = max(ph)+5*FWHM
 !   step = max(FWHM/4, (emax-emin)/5000)
 !
 if (nint(RAMAN_spect_range(3))>=2.and.RAMAN_spect_range(2)>RAMAN_spect_range(1)) then
   emin=RAMAN_spect_range(1)
   emax=RAMAN_spect_range(2)
   ne_spec=nint(RAMAN_spect_range(3))
   step=(emax-emin)/real(ne_spec-1,SP)
 else
   emin=min(0._SP,minval(ph_cm1)-5._SP*fwhm)
   emax=maxval(ph_cm1)+5._SP*fwhm
   step=max(fwhm/4._SP,(emax-emin)/5000._SP)
   ne_spec=nint((emax-emin)/step)+1
 endif
 !
 YAMBO_ALLOC(shift_cm1,(ne_spec))
 YAMBO_ALLOC(spectrum,(ne_spec))
 YAMBO_ALLOC(I_mode,(nmodes))
 !
 do ie=1,ne_spec
   shift_cm1(ie)=emin+real(ie-1,SP)*step
 enddo
 !
 ! One output file per laser energy
 !
 do iw=1,RAMAN_n_omega
   !
   ! Per-mode intensity
   !
   do il_idx=1,nmodes
     I_mode(il_idx)=mode_intensity(iw,il_idx)
   enddo
   !
   ! Broadened spectrum
   !
   spectrum=rZERO
   do il_idx=1,nmodes
     do ie=1,ne_spec
       de=shift_cm1(ie)-ph_cm1(il_idx)
       if (l_gauss) then
         profile=exp(-0.5_SP*(de/sigma)**2)/(sigma*sqrt(2._SP*pi))
       else
         profile=(hwhm/pi)/(de**2+hwhm**2)
       endif
       spectrum(ie)=spectrum(ie)+I_mode(il_idx)*profile
     enddo
   enddo
   !
   ! Output
   !
   write(fname,'(3a,f0.4,a)') 'raman_1ph_',trim(kind_label),'_spectrum_',RAMAN_omega_grid(iw)*HA2EV,'eV'
   call of_open_close(fname,'ot')
   !
   call msg('o '//trim(fname),'#')
   call msg('o '//trim(fname),'# 1-phonon '//trim(kind_label)//' Raman spectrum (Stokes), unpolarised: I_nu = sum_ab |R_ab(nu)|^2')
   write(ch,'(a,f12.6,a)') '# omega_L     = ',RAMAN_omega_grid(iw)*HA2EV,' eV'
   call msg('o '//trim(fname),trim(ch))
   write(ch,'(a,f12.6,a)') '# FWHM        = ',fwhm,' cm-1'
   call msg('o '//trim(fname),trim(ch))
   call msg('o '//trim(fname),'# Peak shape  = '//trim(RAMAN_spect_shape))
   call msg('o '//trim(fname),'#')
   call msg('o '//trim(fname),'# Unbroadened per-mode peaks:')
   call msg('o '//trim(fname),'#  mode    shift[cm-1]       shift[eV]        intensity')
   do il_idx=1,nmodes
     write(ch,'(a,i5,3(2x,es16.8))') '# ',il_idx+elph_branches(1)-1, &
&          ph_cm1(il_idx),ph_cm1(il_idx)/HA2CMm1*HA2EV,I_mode(il_idx)
     call msg('o '//trim(fname),trim(ch))
   enddo
   call msg('o '//trim(fname),'#')
   call msg('o '//trim(fname),'#  shift[cm-1]      intensity       shift[eV]')
   call msg('o '//trim(fname),'#')
   !
   do ie=1,ne_spec
     output_data(1)=shift_cm1(ie)
     output_data(2)=spectrum(ie)
     output_data(3)=shift_cm1(ie)/HA2CMm1*HA2EV
     call msg('o '//trim(fname),'',output_data,INDENT=-2,USE_TABS=.true.)
   enddo
   !
   call of_open_close(fname)
   !
   call msg('sr','Raman 1-phonon spectrum written to: o-'//trim(fname))
   !
 enddo
 !
 YAMBO_FREE(ph_cm1)
 YAMBO_FREE(I_mode)
 YAMBO_FREE(shift_cm1)
 YAMBO_FREE(spectrum)
 !
 contains
   !
   function mode_intensity(iw_in,il_in) result(I_out)
     !
     ! Per-mode Raman intensity at laser energy index iw_in.
     !
     ! Unpolarised Eq. (D1) sum: I = sum_ab |R_ab|^2.
     ! NOTE: the polarised case |sum_ab e_out(a) R_ab e_in(b)|^2 should be
     ! added here as an alternative branch when polarisation vectors are
     ! introduced in the input.
     !
     integer, intent(in) :: iw_in,il_in
     real(SP) :: I_out
     integer  :: ia,ib
     !
     I_out=rZERO
     do ia=1,npol
       do ib=1,npol
         I_out=I_out+abs(RAMAN_tensor_1ph_vs_omega(iw_in,il_in,ia,ib))**2
       enddo
     enddo
     !
   end function mode_intensity
   !
end subroutine RAMAN_spectrum_1ph
