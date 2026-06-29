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
 use pars,           ONLY:pi,SP,cI,cZERO,cONE,schlen
 use electrons,      ONLY:levels,n_sp_pol
 use DIPOLES,        ONLY:DIP_iR
 use frequency,      ONLY:w_samp
 use R_lattice,      ONLY:bz_samp
 use nl_resp,        ONLY:NR_bands,NR_n_freqs
 use smearing,       ONLY:delta_rep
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
 integer      :: iv,ic,ik,id
 real(SP)     :: dipole(3)
 complex(SP)  :: pole
 character(2) :: ordering
 !
 xhi1_out=cZERO
 ordering='r'
 !
 do ik=1,k%nibz
   do iv=NR_bands(1),E%nbf(1)
     do ic=E%nbf(1),NR_bands(2)
        pole=E%E(iv,ik,1)-E%E(ic,ik,1)
        dipole(:)=abs((cI*DIP_iR(:,iv,ic,ik,1))**2)
        do id=1,3
          xhi1_out(:,id)=xhi1_out(:,id)+dipole(id)*delta_rep(Xw%p(:),pole,ordering,Xw%damp_type)
        enddo
     enddo
   enddo
 enddo     
 !
end subroutine Xhi1
