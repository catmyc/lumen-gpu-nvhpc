!
! License-Identifier: GPL
!
! Copyright (C) 2006 The Yambo Team
!
! Authors (see AUTHORS file for details): AM DV
!
subroutine excitons_degeneracy_average(N,BS_E_degs,R,C,VERB)
 !
 use pars,          ONLY:SP
 use com,           ONLY:msg
 use stderr,        ONLY:intc
 use BS_solvers,    ONLY:BSS_n_eig
 !
 implicit none
 !
 integer                 :: N,BS_E_degs(BSS_n_eig)
 real(SP)   , optional   :: R(N)
 complex(SP), optional   :: C(N)
 logical,     optional   :: VERB
 !
 ! Work space
 !
 integer     :: i_l,n_deg,i_deg,i_last
 real(SP)    :: R_sum
 complex(SP) :: C_sum
 !
 ! The members of a degenerate group are the states j with BS_E_degs(j)=i_l (i_l is the first one).
 ! Only the N states passed are averaged: BS_E_degs is defined for all the BSS_n_eig states and a
 ! group may extend beyond N. The members are not assumed to be contiguous.
 !
 do i_l=1,N
   !
   if (BS_E_degs(i_l)/=i_l) cycle
   !
   n_deg=0
   i_last=i_l
   R_sum=0._SP
   C_sum=(0._SP,0._SP)
   do i_deg=1,N
     if (BS_E_degs(i_deg)/=i_l) cycle
     n_deg=n_deg+1
     i_last=i_deg
     if (present(R)) R_sum=R_sum+R(i_deg)
     if (present(C)) C_sum=C_sum+C(i_deg)
   enddo
   !
   if (present(VERB)) then
     if (n_deg>1.and.VERB) call msg('s',' State '//trim(intc(i_l))//' Merged with states '//&
&                                        trim(intc(i_l))//' -> '//trim(intc(i_last)))
   endif
   !
   do i_deg=1,N
     if (BS_E_degs(i_deg)/=i_l) cycle
     if (present(R)) R(i_deg)=R_sum/real(n_deg,SP)
     if (present(C)) C(i_deg)=C_sum/real(n_deg,SP)
   enddo
   !
 enddo
 !
end subroutine excitons_degeneracy_average
