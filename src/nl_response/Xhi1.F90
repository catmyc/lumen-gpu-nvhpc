! 
! License-Identifier: GPL
!
! Copyright (C) 2026 The Yambo Team
!
! Authors (see AUTHORS file for details): CA
!
! headers
!
#include<y_memory.h>
!
subroutine Xhi1(E,k,Xw,xhi1_out)
 !
 ! Linear susceptibility (IP / QP energies), P^a(w) = chi^{aa}(w) E^a(w):
 !
 !   chi^{aa}(w) = (e^2 f / V) (1/N_k) sum_k sum_{cv} |r^a_cv|^2 [ 1/(w_cv - w - i eta) + 1/(w_cv + w + i eta) ]
 !
 ! so that Re chi(0) > 0 and Im chi > 0 (absorption). delta_rep with ordering 'R' gives
 ! 1/(w - w_cv + i eta) - 1/(w + w_cv + i eta), i.e. minus the bracket above: hence the overall
 ! minus sign. (Before Nov 2026 the sign was missing: Re chi(0) < 0 and Im chi < 0.)
 ! All Cartesian components are kept here, also along non-periodic directions (r^z from the
 ! real-space dipoles): the linear zz response of a slab is well defined.
 !
 use pars,           ONLY:pi,SP,cI,cZERO,cONE,schlen
 use electrons,      ONLY:levels,n_sp_pol,spin_occ
 use DIPOLES,        ONLY:DIP_iR
 use frequency,      ONLY:w_samp
 use D_lattice,      ONLY:DL_vol
 use R_lattice,      ONLY:bz_samp
 use nl_resp,        ONLY:NR_bands,NR_n_freqs
 use smearing,       ONLY:delta_rep
 use LIVE_t,         ONLY:live_timing
 !     
 use y_memory_alloc
 !
 implicit none
 !
 type(levels),   intent(in) :: E
 type(bz_samp),  intent(in) :: k
 type(w_samp),   intent(in) :: Xw
 complex(SP),   intent(out) :: xhi1_out(NR_n_freqs,3)
 !
 ! Work Space
 !
 integer      :: iv,ic,ik,is,ikbz,id,i_spin
 complex(SP)  :: pole,dipole(3)
 real(SP)     :: eh_occ
 character(2) :: ordering
 !
 xhi1_out=cZERO
 ordering='R'
 i_spin=1
 !
 call live_timing("XHI1:",k%nbz)
 do ikbz=1,k%nbz
   ik=k%sstar(ikbz,1)
   is=k%sstar(ikbz,2)
   do iv=NR_bands(1),E%nbf(i_spin)
     do ic=E%nbf(i_spin)+1,NR_bands(2)
        eh_occ = E%f(iv,ik,i_spin)*(spin_occ-E%f(ic,ik,i_spin))
        pole=E%E(ic,ik,i_spin)-E%E(iv,ik,i_spin)
        call DIPOLE_rotate(ic,iv,ikbz,1,"DIP_iR",k,dipole)
        do id=1,3
          xhi1_out(:,id)=xhi1_out(:,id)+dipole(id)*conjg(dipole(id))*eh_occ*delta_rep(Xw%p(:),pole,ordering,Xw%damp_type)
        enddo
     enddo
   enddo
   call live_timing(steps=1)    
 enddo     
 call live_timing( )    
 xhi1_out=-xhi1_out/spin_occ/real(k%nbz,SP)/DL_vol    ! minus sign: see the header
 !
end subroutine Xhi1
