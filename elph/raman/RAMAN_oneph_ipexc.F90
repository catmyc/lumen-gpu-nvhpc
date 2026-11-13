!
! License-Identifier: GPL
!
! Copyright (C) 2025-2026 the Lumen team
!              https://www.lumen-code.org
!
! Authors (see AUTHORS file for details): PMI
!
! Combined IP + excitonic 1-phonon Raman tensor (subtractive embedding)
!
! headers
!
#include<y_memory.h>
!
subroutine RAMAN_oneph_ipexc(E,k,q,X)
 !! **RAMAN_oneph_ipexc - Combined IP + excitonic 1-phonon Raman**
 !!
 !! Subtractive-embedding combination of the IP and excitonic (BSE) Raman
 !! tensors:
 !!
 !!   R_total = R_IP(full band range) - R_IP(BSE window) + R_BSE(BSE window)
 !!
 !! The bracket [ R_BSE(window) - R_IP(window) ] is the pure excitonic
 !! correction (the part due to the e-h kernel) inside the BSE band window;
 !! adding it to the IP background dresses the near-gap transitions
 !! excitonically while leaving everything else at IP level. 
 !!
 !! Band windows:
 !!   - full IP window  -> RAMAN_bands (RamanBands input; falls back to
 !!                        elph_bands when left at its (1,1) default)
 !!   - BSE window      -> BS_bands, taken from the BSE database
 !!
 use pars,      ONLY:SP,cZERO
 use electrons, ONLY:levels
 use R_lattice, ONLY:bz_samp
 use X_m,       ONLY:X_t
 use BS,        ONLY:BS_bands
 use ELPH,      ONLY:elph_branches,Q_io_map
 use RAMAN,     ONLY:RAMAN_tensor_1ph_vs_omega,RAMAN_tensor_1ph_vs_omega_free, &
&                    RAMAN_tensor_1ph_vs_omega_alloc,RAMAN_damping_setup, &
&                    RAMAN_bands,RAMAN_n_omega
 use IO_m,      ONLY:OP_RD_CL,OP_RD,RD_CL,REP,VERIFY,DUMP
 use IO_int,    ONLY:io_control
 use com,       ONLY:msg
 !
 use y_memory_alloc
 !
 implicit none
 !
 type(levels)  :: E
 type(bz_samp) :: k,q
 type(X_t)     :: X
 !
 ! Work Space
 !
 complex(SP), allocatable :: R_tot(:,:,:,:)
 integer                  :: nmodes,RAMAN_bands_save(2),bse_window(2)
 integer                  :: ID_raman,ID_elph,io_err,elph_branches_save(2)
 integer, external        :: io_RAMAN_1ph_exc,io_ELPH
 !
 call section('=','Combined IP + Excitonic 1-phonon Raman')
 !
 nmodes = elph_branches(2) - elph_branches(1) + 1
 !
 YAMBO_ALLOC(R_tot,(RAMAN_n_omega,nmodes,3,3))
 R_tot = cZERO
 RAMAN_bands_save = RAMAN_bands          ! preserve the user's full IP window
 !
 ! ===================================================================
 ! Pass 1/3: excitonic (BSE). Run first: it loads the BSE database and
 ! leaves BS_bands set. The kernel frees all heavy BSE machinery on
 ! return (BSS_free / BSE_free / EXCPH_gkkp_free), so only the small
 ! integer BS_bands survives into the IP passes.
 !
 ! If ndb.raman_1ph_exc exists and its header matches the current input
 ! (k-grid, phonon branches, exciton ranges, polarizations, omega_L grid,
 ! phonon threshold, damping) the stored tensor and BS_bands are reused
 ! and the BSE pass is skipped.
 ! ===================================================================
 !
 call msg('sr','[RAMAN IPExc] Pass 1/3: excitonic (BSE) contribution')
 !
 call RAMAN_damping_setup()               ! effective damping, as checked in the DB header
 call RAMAN_tensor_1ph_vs_omega_alloc(RAMAN_n_omega,nmodes)
 call io_control(ACTION=OP_RD_CL,COM=REP,MODE=VERIFY,SEC=(/1,2/),ID=ID_raman)
 io_err=io_RAMAN_1ph_exc(ID_raman)
 !
 if (io_err==0) then
   !
   call msg('sr','[RAMAN IPExc] Excitonic tensor read from ndb.raman_1ph_exc: BSE pass skipped')
   !
   ! RAMAN_oneph_exc would have loaded the Gamma phonon frequencies used
   ! by RAMAN_output for the mode labels: load them here instead.
   !
   elph_branches_save = elph_branches
   call io_control(ACTION=OP_RD,COM=REP,MODE=DUMP,SEC=(/1/),ID=ID_elph)
   io_err=io_ELPH(ID_elph,'gkkp_expanded')
   if (io_err/=0) call error('[RAMAN IPExc] gkkp_expanded database not found')
   elph_branches = elph_branches_save
   call io_control(ACTION=RD_CL,SEC=(/Q_io_map(1)+1/),ID=ID_elph)
   io_err=io_ELPH(ID_elph,'gkkp_expanded no_matrix_elements')
   if (io_err/=0) call error('[RAMAN IPExc] Error reading ph_freqs_sq from gkkp_expanded')
   !
 else
   !
   call msg('sr','[RAMAN IPExc] ndb.raman_1ph_exc missing or incompatible: computing the BSE pass')
   call RAMAN_tensor_1ph_vs_omega_free()
   call RAMAN_oneph_exc(E,k,q,X)
   !
 endif
 bse_window = BS_bands                    ! snapshot the BSE window now
 if (bse_window(1)<1.or.bse_window(2)<bse_window(1)) &
&  call error('[RAMAN IPExc] BSE band window (BS_bands) is not set after the excitonic pass')
 call RAMAN_output(q,'exc')
 R_tot = R_tot + RAMAN_tensor_1ph_vs_omega
 call RAMAN_tensor_1ph_vs_omega_free()
 !
 ! ===================================================================
 ! Pass 2/3: IP over the full requested band range (the background)
 ! ===================================================================
 !
 call msg('sr','[RAMAN IPExc] Pass 2/3: IP over the full band range')
 RAMAN_bands = RAMAN_bands_save
 call RAMAN_oneph_ip(E,k,q,X)
 call RAMAN_output(q,'ip_full')
 R_tot = R_tot + RAMAN_tensor_1ph_vs_omega
 call RAMAN_tensor_1ph_vs_omega_free()
 !
 ! ===================================================================
 ! Pass 3/3: IP over the BSE window only (subtracted to avoid double
 ! counting the in-window transitions now treated excitonically)
 ! ===================================================================
 !
 call msg('sr','[RAMAN IPExc] Pass 3/3: IP over the BSE band range (subtracted)')
 RAMAN_bands = bse_window
 call RAMAN_oneph_ip(E,k,q,X)
 call RAMAN_output(q,'ip_bsewin')
 R_tot = R_tot - RAMAN_tensor_1ph_vs_omega
 !
 ! Deposit the combined tensor back into the shared array (still allocated
 ! from pass 3) so the driver's RAMAN_output / RAMAN_spectrum_1ph emit it.
 !
 RAMAN_tensor_1ph_vs_omega = R_tot
 RAMAN_bands = RAMAN_bands_save           ! restore for downstream messaging
 !
 YAMBO_FREE(R_tot)
 !
 call msg('sr','[RAMAN IPExc] Combined tensor = IP(full) - IP(BSE win) + BSE(BSE win)')
 !
end subroutine RAMAN_oneph_ipexc
