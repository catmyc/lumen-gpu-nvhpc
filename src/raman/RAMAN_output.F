!
! License-Identifier: GPL
!
! Copyright (C) 2000-2021 the YAMBO team
!              http://www.yambo-code.org
!
! Authors (see AUTHORS file for details): PM
!
! Raman tensor output
!
! headers
!
#include<y_memory.h>
!
subroutine RAMAN_output(q)
 !! **RAMAN_output - Write Raman tensor results to files**
 !!
 !! Writes two output files:
 !!
 !! o-raman_1ph_modes:
 !!   Columns: omega_L[eV] | sum_ab|R_ab(mode1)|^2 | sum_ab|R_ab(mode2)|^2 | ...
 !!   One column per phonon mode, one row per omega_L point.
 !!
 !! o-raman_1ph_tot:
 !!   Columns: omega_L[eV] | sum_{nu,a,b} |R_ab(nu)|^2
 !!   Total Raman intensity (all modes + all polarizations), one row per omega_L.
 !!
 !! o-raman_1ph_tensor:
 !!   Full complex tensor components Re(R_ab) Im(R_ab) for each omega, mode, polarization.
 !!
 use pars,           ONLY:SP,schlen
 use units,          ONLY:HA2EV,HA2CMm1
 use R_lattice,      ONLY:bz_samp
 use ELPH,           ONLY:ph_freqs_sq,elph_branches,ph_modes
 use RAMAN,          ONLY:RAMAN_omega_grid,RAMAN_n_omega, &
&                          RAMAN_tensor_1ph_vs_omega,RAMAN_npol
 use com,            ONLY:msg,of_open_close
 use IO_m,           ONLY:NONE
 !
 use y_memory_alloc
 !
 implicit none
 !
 type(bz_samp) :: q
 !
 ! Work Space
 !
 integer  :: iw,il,i_pol_in,i_pol_out,nmodes,npol
 real(SP) :: ph_E,raman_intensity_sum,total_intensity
 real(SP), allocatable :: output_data(:)
 character(schlen), allocatable :: headers(:)
 character(schlen)   :: raman_file_name
 !
 nmodes=elph_branches(2)-elph_branches(1)+1
 npol=min(RAMAN_npol,3)
 !
 ! Write 1-phonon Raman intensity per mode
 !
 if (allocated(RAMAN_tensor_1ph_vs_omega)) then
   !
   !=====================================================
   ! FILE 1: omega_L | sum_ab|R_ab(mode1)|^2 | mode2 | ...
   !=====================================================
   !
   YAMBO_ALLOC(output_data,(nmodes+1))
   allocate(headers(nmodes+1))
   !
   raman_file_name='raman_1ph_modes'
   call of_open_close(raman_file_name,'ot')
   !
   call msg('o raman_1ph_modes','#')
   call msg('o raman_1ph_modes','# 1-phonon Raman intensity per mode')
   call msg('o raman_1ph_modes','# Columns: omega_L[eV] | sum_ab|R_ab(nu)|^2 for each mode nu')
   call msg('o raman_1ph_modes','#')
   !
   headers(1)='omega_L[eV]'
   do il=1,nmodes
     ph_E=sqrt(abs(ph_freqs_sq(1,il+elph_branches(1)-1)))
     write(headers(il+1),'(A,I0,A,F8.1,A)') 'mode',il+elph_branches(1)-1,'(',ph_E*HA2CMm1,'cm-1)'
   enddo
   call msg('o raman_1ph_modes','#',headers,INDENT=0,USE_TABS=.TRUE.)
   call msg('o raman_1ph_modes','#')
   !
   do iw=1,RAMAN_n_omega
     !
     output_data(1)=RAMAN_omega_grid(iw)*HA2EV
     !
     do il=1,nmodes
       !
       ! sum_{a,b} |R_{ab}(nu,omega_L)|^2
       raman_intensity_sum=0.0_SP
       do i_pol_in=1,npol
         do i_pol_out=1,npol
           raman_intensity_sum=raman_intensity_sum &
&            +abs(RAMAN_tensor_1ph_vs_omega(iw,il,i_pol_in,i_pol_out))**2
         enddo
       enddo
       output_data(il+1)=raman_intensity_sum
       !
     enddo
     !
     call msg('o raman_1ph_modes','',output_data,INDENT=-2,USE_TABS=.true.)
     !
   enddo
   !
   call of_open_close(raman_file_name)
   YAMBO_FREE(output_data)
   deallocate(headers)
   !
   !=====================================================
   ! FILE 2: omega_L | sum_{nu,a,b} |R_ab(nu)|^2
   !=====================================================
   !
   YAMBO_ALLOC(output_data,(2))
   allocate(headers(2))
   !
   raman_file_name='raman_1ph_tot'
   call of_open_close(raman_file_name,'ot')
   !
   call msg('o raman_1ph_tot','#')
   call msg('o raman_1ph_tot','# 1-phonon total Raman intensity (all modes + polarizations)')
   call msg('o raman_1ph_tot','# sum_{nu,a,b} |R_{ab}(nu)|^2 vs omega_L')
   call msg('o raman_1ph_tot','#')
   !
   headers(1)='omega_L[eV]'
   headers(2)='sum_nu_ab|R_ab(nu)|^2'
   call msg('o raman_1ph_tot','#',headers,INDENT=0,USE_TABS=.TRUE.)
   call msg('o raman_1ph_tot','#')
   !
   do iw=1,RAMAN_n_omega
     !
     total_intensity=0.0_SP
     do il=1,nmodes
       do i_pol_in=1,npol
         do i_pol_out=1,npol
           total_intensity=total_intensity &
&            +abs(RAMAN_tensor_1ph_vs_omega(iw,il,i_pol_in,i_pol_out))**2
         enddo
       enddo
     enddo
     !
     output_data(1)=RAMAN_omega_grid(iw)*HA2EV
     output_data(2)=total_intensity
     call msg('o raman_1ph_tot','',output_data,INDENT=-2,USE_TABS=.true.)
     !
   enddo
   !
   call of_open_close(raman_file_name)
   YAMBO_FREE(output_data)
   deallocate(headers)
   !
   !=====================================================
   ! FILE 3: Full complex tensor components
   !=====================================================
   !
   YAMBO_ALLOC(output_data,(6))
   allocate(headers(6))
   !
   raman_file_name='raman_1ph_tensor'
   call of_open_close(raman_file_name,'ot')
   !
   call msg('o raman_1ph_tensor','#')
   call msg('o raman_1ph_tensor','# 1-phonon Raman Tensor Components')
   call msg('o raman_1ph_tensor','# omega_L[eV] mode pol_in pol_out Re(R_ab) Im(R_ab)')
   call msg('o raman_1ph_tensor','#')
   !
   headers(1)='omega_L[eV]'
   headers(2)='mode'
   headers(3)='pol_in'
   headers(4)='pol_out'
   headers(5)='Re(R_ab)'
   headers(6)='Im(R_ab)'
   call msg('o raman_1ph_tensor','#',headers,INDENT=0,USE_TABS=.TRUE.)
   call msg('o raman_1ph_tensor','#')
   !
   do iw=1,RAMAN_n_omega
     do il=1,nmodes
       do i_pol_in=1,npol
         do i_pol_out=1,npol
           output_data(1)=RAMAN_omega_grid(iw)*HA2EV
           output_data(2)=real(il+elph_branches(1)-1,SP)
           output_data(3)=real(i_pol_in,SP)
           output_data(4)=real(i_pol_out,SP)
           output_data(5)=real(RAMAN_tensor_1ph_vs_omega(iw,il,i_pol_in,i_pol_out))
           output_data(6)=aimag(RAMAN_tensor_1ph_vs_omega(iw,il,i_pol_in,i_pol_out))
           call msg('o raman_1ph_tensor','',output_data,INDENT=-2,USE_TABS=.true.)
         enddo
       enddo
     enddo
   enddo
   !
   call of_open_close(raman_file_name)
   YAMBO_FREE(output_data)
   deallocate(headers)
   !
   call msg('sr','Raman 1-phonon results written to:')
   call msg('sr','  o-raman_1ph_modes  (intensity per mode vs omega_L)')
   call msg('sr','  o-raman_1ph_tot    (total intensity vs omega_L)')
   call msg('sr','  o-raman_1ph_tensor (full tensor components)')
   !
 endif
 !
end subroutine RAMAN_output
