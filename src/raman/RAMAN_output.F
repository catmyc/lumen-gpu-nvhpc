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
 !! Outputs Raman tensor components to text files.
 !! For 1-phonon: writes |R_{ab}|^2 for each mode vs omega_L
 !! For 2-phonon: writes tensor components per q-point and mode pair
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
 implicit none
 !
 type(bz_samp) :: q
 !
 ! Work Space
 !
 integer  :: iw,il,i_pol_in,i_pol_out,nmodes
 real(SP) :: ph_E,raman_intensity
 integer, parameter  :: n_output=5
 real(SP)            :: output_data(n_output)
 character(schlen)   :: headers(n_output)
 character(schlen)   :: raman_file_name
 !
 nmodes=elph_branches(2)-elph_branches(1)+1
 !
 ! Write 1-phonon Raman tensor
 !
 if (allocated(RAMAN_tensor_1ph_vs_omega)) then
   !
   ! For each phonon mode, write a file with omega_L vs tensor components
   !
   raman_file_name='raman_1ph'
   call of_open_close(raman_file_name,'ot')
   !
   call msg('o raman_1ph','#')
   call msg('o raman_1ph','# 1-phonon Raman Tensor')
   call msg('o raman_1ph','# Columns: omega_L[eV] mode ph_freq[cm-1] |R_xx|^2 |R_avg|^2')
   call msg('o raman_1ph','#')
   !
   headers(1)='omega_L[eV]'
   headers(2)='mode'
   headers(3)='ph_freq[cm-1]'
   headers(4)='|R_xx|^2'
   headers(5)='|R_avg|^2'
   call msg('o raman_1ph','#',headers,INDENT=0,USE_TABS=.TRUE.)
   call msg('o raman_1ph','#')
   !
   do iw=1,RAMAN_n_omega
     do il=1,nmodes
       !
       ph_E=sqrt(abs(ph_freqs_sq(1,il+elph_branches(1)-1)))
       !
       ! |R_xx|^2
       raman_intensity=abs(RAMAN_tensor_1ph_vs_omega(iw,il,1,1))**2
       !
       ! Average over diagonal: (|R_xx|^2 + |R_yy|^2 + |R_zz|^2)/3
       output_data(5)=0.0_SP
       do i_pol_in=1,min(RAMAN_npol,3)
         output_data(5)=output_data(5)+abs(RAMAN_tensor_1ph_vs_omega(iw,il,i_pol_in,i_pol_in))**2
       enddo
       output_data(5)=output_data(5)/real(min(RAMAN_npol,3),SP)
       !
       output_data(1)=RAMAN_omega_grid(iw)*HA2EV
       output_data(2)=real(il+elph_branches(1)-1,SP)
       output_data(3)=ph_E*HA2CMm1
       output_data(4)=raman_intensity
       !
       call msg('o raman_1ph','',output_data,INDENT=-2,USE_TABS=.true.)
       !
     enddo
   enddo
   !
   call of_open_close(raman_file_name)
   !
   ! Also write the full tensor for each omega and mode
   !
   raman_file_name='raman_1ph_tensor'
   call of_open_close(raman_file_name,'ot')
   !
   call msg('o raman_1ph_tensor','#')
   call msg('o raman_1ph_tensor','# 1-phonon Raman Tensor Components')
   call msg('o raman_1ph_tensor','# omega_L[eV] mode Re(R_ab) Im(R_ab) for each (a,b)')
   call msg('o raman_1ph_tensor','#')
   !
   do iw=1,RAMAN_n_omega
     do il=1,nmodes
       do i_pol_in=1,min(RAMAN_npol,3)
         do i_pol_out=1,min(RAMAN_npol,3)
           output_data(1)=RAMAN_omega_grid(iw)*HA2EV
           output_data(2)=real(il+elph_branches(1)-1,SP)
           output_data(3)=real(i_pol_in,SP)
           output_data(4)=real(RAMAN_tensor_1ph_vs_omega(iw,il,i_pol_in,i_pol_out))
           output_data(5)=aimag(RAMAN_tensor_1ph_vs_omega(iw,il,i_pol_in,i_pol_out))
           call msg('o raman_1ph_tensor','',output_data,INDENT=-2,USE_TABS=.true.)
         enddo
       enddo
     enddo
   enddo
   !
   call of_open_close(raman_file_name)
   !
   call msg('sr','Raman 1-phonon results written to o-raman_1ph and o-raman_1ph_tensor')
   !
 endif
 !
end subroutine RAMAN_output
