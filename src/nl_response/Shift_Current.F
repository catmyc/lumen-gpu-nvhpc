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
subroutine Shift_Current(E,k,q,Dip,Xw,xhi_out)
 !
 use pars,           ONLY:pi,SP,cZERO,cONE,schlen
 use electrons,      ONLY:levels,n_sp_pol
 use DIPOLES,        ONLY:DIPOLE_t
 use frequency,      ONLY:w_samp
 use R_lattice,      ONLY:bz_samp
 use nl_res,         ONLY:NR_bands
 use smearing,       ONLY:delta_rep
 use y_memory_alloc
 !
 implicit none
 !
 type(levels),   intent(in) :: E
 type(bz_samp),  intent(in) :: k,q
 type(DIPOLE_t), intent(in) :: Dip
 type(w_samp),   intent(in) :: Xw
 complex(SP),   intent(out) :: xhi_out(NR_n_freqs,3)
 !
 ! Work Space
 !
 integer      :: iv,ic,ik,id
 complex(SP)  :: shift_vec(3)
 real(SP)     :: pole
 character(2) :: ordering
 !
 xhi_out=cZERO
 shift_vec=cONE
 ordering='r'
 !
 do ik=1,k%nkibz
   do iv=NR_bands(1),E%nbf(1)
     do ic=E%nbf(1),NR_bands(2)
!        shift_vec=Shift_Vector(iv,ic,ik)
        pole=E%E(iv,ik,1)-E%E(ic,ik,1)
        do id=1,3
          xhi_out(:,id)=xhi_out(:,id)+shift_vec(id)* delta_rep(Xw%p(:),pole,ordering,Xw%damp_type)
        enddo
     enddo
   enddo
 enddo     
 !
end subroutine Shift_Current
