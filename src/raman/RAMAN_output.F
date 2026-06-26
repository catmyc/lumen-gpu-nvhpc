!
! License-Identifier: GPL
!
! Copyright (C) 2025-2026 the Lumen team
!       https://www.lumen-code.org/ 
!
! Authors (see AUTHORS file for details): PMI
!
! Raman tensor output
!
! headers
!
#include<y_memory.h>
!
subroutine RAMAN_output(q,label)
 !! **RAMAN_output - Write Raman tensor results to files**
 !!
 !! Optional LABEL appends "_<label>" to the 1-phonon file names so that
 !! several tensors (e.g. the IP/exc components of a combined RamanIPExc run)
 !! can be written without overwriting one another. With no label the standard
 !! file names (raman_1ph_modes / _tot / _tensor) are used.
 !!
 !! 1-PHONON FILES (written when RAMAN_tensor_1ph_vs_omega is allocated):
 !!
 !! o-raman_1ph_modes:
 !!   Columns: omega_L[eV] | sum_ab|R_ab(mode1)|^2 | sum_ab|R_ab(mode2)|^2 | ...
 !!
 !! o-raman_1ph_tot:
 !!   Columns: omega_L[eV] | sum_{nu,a,b} |R_ab(nu)|^2
 !!
 !! o-raman_1ph_tensor:
 !!   Full complex tensor: omega_L[eV] mode pol_in pol_out Re Im
 !!
 !! 2-PHONON FILES (written when RAMAN_tensor_2ph is allocated):
 !!
 !! o-raman_2ph_tot:
 !!   Total intensity summed over all (q, mode-pairs, polarizations) vs omega_L.
 !!   Columns: omega_L[eV] | EE_tot | AA_tot | AE_tot
 !!
 !! o-raman_2ph_spectrum:
 !!   Phonon-shift-resolved intensity at the first omega_L grid point.
 !!   One row per (q, mode-pair). Phonon shifts use time-reversal: omega(-q)=omega(q).
 !!   Columns: shift_EE[cm-1] EE_int | shift_AA[cm-1] AA_int | shift_AE[cm-1] AE_int
 !!
 use pars,           ONLY:SP,schlen
 use units,          ONLY:HA2EV,HA2CMm1
 use R_lattice,      ONLY:bz_samp
 use ELPH,           ONLY:ph_freqs_sq,elph_branches,ph_modes,Q_io_map
 use RAMAN,          ONLY:RAMAN_omega_grid,RAMAN_n_omega, &
&                          RAMAN_tensor_1ph_vs_omega,RAMAN_tensor_2ph,RAMAN_npol
 use com,            ONLY:msg,of_open_close
 use IO_m,           ONLY:NONE
 !
 use y_memory_alloc
 !
 implicit none
 !
 type(bz_samp) :: q
 character(*), intent(in), optional :: label
 !
 ! Work Space
 !
 integer  :: iw,il,jl,il_idx,jl_idx,iq_bz,i_proc
 integer  :: i_pol_in,i_pol_out,nmodes,nq,npol
 real(SP) :: ph_E,ph_E_il,ph_E_jl
 real(SP) :: raman_intensity_sum,total_intensity
 real(SP) :: shift_EE,shift_AA,shift_AE
 real(SP) :: intensity_EE,intensity_AA,intensity_AE
 real(SP), allocatable :: output_data(:)
 character(schlen), allocatable :: headers(:)
 character(schlen)   :: raman_file_name
 character(schlen)   :: lab,nm_modes,nm_tot,nm_tensor
 !
 nmodes = elph_branches(2) - elph_branches(1) + 1
 nq     = q%nbz
 npol   = min(RAMAN_npol,3)
 !
 ! Optional file-name suffix (for component dumps of a combined run)
 !
 lab=''
 if (present(label)) then
   if (len_trim(label)>0) lab='_'//trim(label)
 endif
 nm_modes ='raman_1ph_modes'//trim(lab)
 nm_tot   ='raman_1ph_tot'//trim(lab)
 nm_tensor='raman_1ph_tensor'//trim(lab)
 !
 ! ======================================================================
 ! 1-PHONON OUTPUT
 ! ======================================================================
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
   raman_file_name=nm_modes
   call of_open_close(raman_file_name,'ot')
   !
   call msg('o '//trim(nm_modes),'#')
   call msg('o '//trim(nm_modes),'# 1-phonon Raman intensity per mode')
   call msg('o '//trim(nm_modes),'# Columns: omega_L[eV] | sum_ab|R_ab(nu)|^2 for each mode nu')
   call msg('o '//trim(nm_modes),'#')
   !
   headers(1)='omega_L[eV]'
   do il=1,nmodes
     ph_E=sqrt(abs(ph_freqs_sq(1,il+elph_branches(1)-1)))
     write(headers(il+1),'(A,I0,A,F8.1,A)') 'mode',il+elph_branches(1)-1,'(',ph_E*HA2CMm1,'cm-1)'
   enddo
   call msg('o '//trim(nm_modes),'#',headers,INDENT=0,USE_TABS=.TRUE.)
   call msg('o '//trim(nm_modes),'#')
   !
   do iw=1,RAMAN_n_omega
     output_data(1)=RAMAN_omega_grid(iw)*HA2EV
     do il=1,nmodes
       raman_intensity_sum=0.0_SP
       do i_pol_in=1,npol
         do i_pol_out=1,npol
           raman_intensity_sum=raman_intensity_sum &
&            +abs(RAMAN_tensor_1ph_vs_omega(iw,il,i_pol_in,i_pol_out))**2
         enddo
       enddo
       output_data(il+1)=raman_intensity_sum
     enddo
     call msg('o '//trim(nm_modes),'',output_data,INDENT=-2,USE_TABS=.true.)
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
   raman_file_name=nm_tot
   call of_open_close(raman_file_name,'ot')
   !
   call msg('o '//trim(nm_tot),'#')
   call msg('o '//trim(nm_tot),'# 1-phonon total Raman intensity (all modes + polarizations)')
   call msg('o '//trim(nm_tot),'# sum_{nu,a,b} |R_{ab}(nu)|^2 vs omega_L')
   call msg('o '//trim(nm_tot),'#')
   !
   headers(1)='omega_L[eV]'
   headers(2)='sum_nu_ab|R_ab(nu)|^2'
   call msg('o '//trim(nm_tot),'#',headers,INDENT=0,USE_TABS=.TRUE.)
   call msg('o '//trim(nm_tot),'#')
   !
   do iw=1,RAMAN_n_omega
     total_intensity=0.0_SP
     do il=1,nmodes
       do i_pol_in=1,npol
         do i_pol_out=1,npol
           total_intensity=total_intensity &
&            +abs(RAMAN_tensor_1ph_vs_omega(iw,il,i_pol_in,i_pol_out))**2
         enddo
       enddo
     enddo
     output_data(1)=RAMAN_omega_grid(iw)*HA2EV
     output_data(2)=total_intensity
     call msg('o '//trim(nm_tot),'',output_data,INDENT=-2,USE_TABS=.true.)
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
   raman_file_name=nm_tensor
   call of_open_close(raman_file_name,'ot')
   !
   call msg('o '//trim(nm_tensor),'#')
   call msg('o '//trim(nm_tensor),'# 1-phonon Raman Tensor Components')
   call msg('o '//trim(nm_tensor),'# omega_L[eV] mode pol_in pol_out Re(R_ab) Im(R_ab)')
   call msg('o '//trim(nm_tensor),'#')
   !
   headers(1)='omega_L[eV]'
   headers(2)='mode'
   headers(3)='pol_in'
   headers(4)='pol_out'
   headers(5)='Re(R_ab)'
   headers(6)='Im(R_ab)'
   call msg('o '//trim(nm_tensor),'#',headers,INDENT=0,USE_TABS=.TRUE.)
   call msg('o '//trim(nm_tensor),'#')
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
           call msg('o '//trim(nm_tensor),'',output_data,INDENT=-2,USE_TABS=.true.)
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
 ! ======================================================================
 ! 2-PHONON OUTPUT
 ! ======================================================================
 !
 if (allocated(RAMAN_tensor_2ph)) then
   !
   !===========================================================================
   ! FILE 4: omega_L | EE_tot | AA_tot | AE_tot
   ! Total 2-phonon intensity vs omega_L, summed over all (q, mode pairs, pol).
   ! proc=1: EE (Stokes, emit both), proc=2: AA (anti-Stokes), proc=3: AE (mixed)
   !===========================================================================
   !
   YAMBO_ALLOC(output_data,(4))
   allocate(headers(4))
   !
   raman_file_name='raman_2ph_tot'
   call of_open_close(raman_file_name,'ot')
   !
   call msg('o raman_2ph_tot','#')
   call msg('o raman_2ph_tot','# 2-phonon total Raman intensity vs omega_L')
   call msg('o raman_2ph_tot','# Summed over all BZ q-points, mode pairs, and polarizations')
   call msg('o raman_2ph_tot','# EE = Stokes (emit both phonons)')
   call msg('o raman_2ph_tot','# AA = anti-Stokes (absorb both phonons)')
   call msg('o raman_2ph_tot','# AE = mixed (absorb first, emit second)')
   call msg('o raman_2ph_tot','#')
   !
   headers(1)='omega_L[eV]'
   headers(2)='EE_tot'
   headers(3)='AA_tot'
   headers(4)='AE_tot'
   call msg('o raman_2ph_tot','#',headers,INDENT=0,USE_TABS=.TRUE.)
   call msg('o raman_2ph_tot','#')
   !
   do iw=1,RAMAN_n_omega
     !
     output_data(1) = RAMAN_omega_grid(iw)*HA2EV
     output_data(2) = 0.0_SP   ! EE
     output_data(3) = 0.0_SP   ! AA
     output_data(4) = 0.0_SP   ! AE
     !
     do iq_bz=1,nq
       do il_idx=1,nmodes
         do jl_idx=1,nmodes
           do i_pol_in=1,npol
             do i_pol_out=1,npol
               output_data(2) = output_data(2) + &
&               abs(RAMAN_tensor_2ph(iw,1,iq_bz,il_idx,jl_idx,i_pol_in,i_pol_out))**2
               output_data(3) = output_data(3) + &
&               abs(RAMAN_tensor_2ph(iw,2,iq_bz,il_idx,jl_idx,i_pol_in,i_pol_out))**2
               output_data(4) = output_data(4) + &
&               abs(RAMAN_tensor_2ph(iw,3,iq_bz,il_idx,jl_idx,i_pol_in,i_pol_out))**2
             enddo
           enddo
         enddo
       enddo
     enddo
     !
     call msg('o raman_2ph_tot','',output_data,INDENT=-2,USE_TABS=.true.)
     !
   enddo
   !
   call of_open_close(raman_file_name)
   YAMBO_FREE(output_data)
   deallocate(headers)
   !
   !===========================================================================
   ! FILE 5: 2-phonon phonon-shift-resolved spectrum at iw=1
   !
   ! For each (iq_bz, il_idx, jl_idx) pair, list:
   !   shift_EE  = omega(iq_bz,jl) + omega(iq_bz,il)   [EE Stokes shift, positive]
   !   shift_AA  = -(omega(iq_bz,il) + omega(iq_bz,jl)) [AA anti-Stokes shift, negative]
   !   shift_AE  = omega(iq_bz,jl) - omega(iq_bz,il)   [AE mixed shift]
   ! Time-reversal symmetry used: omega(-q,nu) = omega(q,nu).
   ! Intensities are summed over polarizations at omega_L = RAMAN_omega_grid(1).
   ! Post-process by sorting on shift and applying a broadening kernel to get
   ! a continuous 2-phonon Raman spectrum.
   !===========================================================================
   !
   YAMBO_ALLOC(output_data,(6))
   allocate(headers(6))
   !
   raman_file_name='raman_2ph_spectrum'
   call of_open_close(raman_file_name,'ot')
   !
   call msg('o raman_2ph_spectrum','#')
   call msg('o raman_2ph_spectrum','# 2-phonon Raman phonon-shift spectrum')
   call msg('o raman_2ph_spectrum','# Evaluated at omega_L = first grid point')
   write(raman_file_name,'(A,F8.4,A)') '# omega_L = ',RAMAN_omega_grid(1)*HA2EV,' eV'
   call msg('o raman_2ph_spectrum',trim(raman_file_name))
   raman_file_name='raman_2ph_spectrum'
   call msg('o raman_2ph_spectrum','# One row per (q, mode_il, mode_jl) combination')
   call msg('o raman_2ph_spectrum','# Time-reversal: omega(-q,nu) = omega(q,nu)')
   call msg('o raman_2ph_spectrum','# To obtain the spectrum: sort on shift, apply broadening')
   call msg('o raman_2ph_spectrum','#')
   !
   headers(1)='shift_EE[cm-1]'
   headers(2)='EE_int'
   headers(3)='shift_AA[cm-1]'
   headers(4)='AA_int'
   headers(5)='shift_AE[cm-1]'
   headers(6)='AE_int'
   call msg('o raman_2ph_spectrum','#',headers,INDENT=0,USE_TABS=.TRUE.)
   call msg('o raman_2ph_spectrum','#')
   !
   do iq_bz=1,nq
     do il_idx=1,nmodes
       do jl_idx=1,nmodes
         !
         il = elph_branches(1) + il_idx - 1
         jl = elph_branches(1) + jl_idx - 1
         !
         ! Phonon frequencies at this q-point (time-reversal: omega(-q)=omega(q))
         ph_E_il = sqrt(abs(ph_freqs_sq(Q_io_map(iq_bz), il)))
         ph_E_jl = sqrt(abs(ph_freqs_sq(Q_io_map(iq_bz), jl)))
         !
         ! Raman shifts for each process (in cm-1)
         shift_EE =  (ph_E_jl + ph_E_il) * HA2CMm1   ! EE: emit jl@q + il@-q
         shift_AA = -(ph_E_il + ph_E_jl) * HA2CMm1   ! AA: absorb il@q + jl@-q
         shift_AE =  (ph_E_jl - ph_E_il) * HA2CMm1   ! AE: emit jl@-q, absorb il@q
         !
         ! Intensities at iw=1, summed over polarizations
         intensity_EE = 0.0_SP
         intensity_AA = 0.0_SP
         intensity_AE = 0.0_SP
         do i_pol_in=1,npol
           do i_pol_out=1,npol
             intensity_EE = intensity_EE + &
&             abs(RAMAN_tensor_2ph(1,1,iq_bz,il_idx,jl_idx,i_pol_in,i_pol_out))**2
             intensity_AA = intensity_AA + &
&             abs(RAMAN_tensor_2ph(1,2,iq_bz,il_idx,jl_idx,i_pol_in,i_pol_out))**2
             intensity_AE = intensity_AE + &
&             abs(RAMAN_tensor_2ph(1,3,iq_bz,il_idx,jl_idx,i_pol_in,i_pol_out))**2
           enddo
         enddo
         !
         output_data(1) = shift_EE
         output_data(2) = intensity_EE
         output_data(3) = shift_AA
         output_data(4) = intensity_AA
         output_data(5) = shift_AE
         output_data(6) = intensity_AE
         !
         call msg('o raman_2ph_spectrum','',output_data,INDENT=-2,USE_TABS=.true.)
         !
       enddo
     enddo
   enddo
   !
   call of_open_close(raman_file_name)
   YAMBO_FREE(output_data)
   deallocate(headers)
   !
   call msg('sr','Raman 2-phonon results written to:')
   call msg('sr','  o-raman_2ph_tot      (total intensity EE/AA/AE vs omega_L)')
   call msg('sr','  o-raman_2ph_spectrum (phonon-shift spectrum at first omega_L)')
   !
 endif
 !
end subroutine RAMAN_output
