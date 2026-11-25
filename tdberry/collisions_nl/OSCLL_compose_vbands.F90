!
!        Copyright (C) 2020-2023 the Yambo team
!
! Authors (see AUTHORS file for details): CA
! 
! This file is distributed under the terms of the GNU 
! General Public License. You can redistribute it and/or 
! modify it under the terms of the GNU General Public 
! License as published by the Free Software Foundation; 
! either version 2, or (at your option) any later version.
!
! This program is distributed in the hope that it will 
! be useful, but WITHOUT ANY WARRANTY; without even the 
! implied warranty of MERCHANTABILITY or FITNESS FOR A 
! PARTICULAR PURPOSE.  See the GNU General Public License 
! for more details.
!
! You should have received a copy of the GNU General Public 
! License along with this program; if not, write to the Free 
! Software Foundation, Inc., 59 Temple Place - Suite 330,Boston, 
! MA 02111-1307, USA or visit http://www.gnu.org/copyleft/gpl.txt.
!
subroutine OSCLL_compose_vbands(V_input,H_nl,k,q,E,i_k,i_sp_pol) 
 !
 ! This subroutine calculate the long-range part of the Screened exchange
 ! (LSEX) or of the exchange (LHF) from the oscillators and the time-dependent valence bands
 !
 !  Sigma_nm(k) = occ sum_{q,G1,G2} W(q,G1,G2) sum_v conjg(O_m(v,G2)) O_n(v,G1) 
 !
 ! with O_n(v,G) = sum_b OSCLL(n,b,k,q,G) V(b,v,k-q).
 !
 ! MIXED PRECISION: OSCLL and W are stored in single precision, the arithmetic is
 ! in double precision. The oscillators are written as O_eq + O, where O is built from
 ! delta V = V_bands - V_bands(t=0), and Sigma[V]-Sigma[V_eq] is evaluated directly
 ! (no cancellation with the equilibrium Sigma).
 !
 use electrons,      ONLY:n_sp_pol,levels,spin_occ
 use pars,           ONLY:SP,DP,cZERO_DP,cONE_DP
 use nl_optics,      ONLY:NL_bands
 use collision_ext,  ONLY:ng_oscll,OSCLL,W
 use QP_m,           ONLY:QP_nk
 use R_lattice,      ONLY:bz_samp,qindx_S
 use parallel_m,     ONLY:PAR_Xk_ibz_index
#if defined _TIMING
 use timing_m,       ONLY:timing
#endif
 !
 implicit none
 !
 complex(DP),   intent(inout) :: H_nl(NL_bands(1):NL_bands(2),NL_bands(1):NL_bands(2))
 integer,       intent(in)    :: i_k,i_sp_pol
 type(bz_samp), intent(in)    :: k,q
 type(levels),  intent(in)    :: E
 complex(DP),   intent(in)    :: V_input(NL_bands(2),maxval(E%nbf),QP_nk,n_sp_pol)
 !
 ! Work Space
 !
 complex(DP) :: dV_kmq(NL_bands(1):NL_bands(2),maxval(E%nbf),q%nbz)
 complex(DP) :: OSCLL_val(maxval(E%nbf),NL_bands(1):NL_bands(2),ng_oscll,q%nbz)  ! variation of the oscillators
 complex(DP) :: OSCLL_eq (maxval(E%nbf),NL_bands(1):NL_bands(2),ng_oscll,q%nbz)  ! equilibrium oscillators
 complex(DP) :: OSCLL_sum(q%nbz,ng_oscll,ng_oscll)
 integer     :: i_kmq,i_n,i_m,iv,iqbz,ig1,ig2,ik_mem,nbf
 !
 ik_mem=PAR_Xk_ibz_index(i_k)
 nbf   =E%nbf(i_sp_pol)
 !
#if defined _TIMING
 call timing('OSCLL compose NL',OPR='start')
#endif
 !
 ! delta V at k-q
 !
!$omp parallel do default(shared), private(iqbz,i_kmq,iv)
 do iqbz=1,q%nbz
   i_kmq=k%sstar(qindx_S(i_k,iqbz,1),1)
   dV_kmq(:,:,iqbz)=V_input(NL_bands(1):,:,i_kmq,i_sp_pol)
   do iv=NL_bands(1),nbf
     dV_kmq(iv,iv,iqbz)=dV_kmq(iv,iv,iqbz)-cONE_DP
   enddo
 enddo
!$omp end parallel do
 !
 ! Oscillators: variation (from delta V) and equilibrium (V=identity)
 !
 OSCLL_val=cZERO_DP
 OSCLL_eq =cZERO_DP
!$omp parallel do default(shared), private(iqbz,ig1,i_n,iv), collapse(2)
 do iqbz=1,q%nbz
   do ig1=1,ng_oscll
     do i_n=NL_bands(1),NL_bands(2)
       do iv=1,nbf
         OSCLL_val(iv,i_n,ig1,iqbz)=sum(OSCLL(i_n,:,ik_mem,i_sp_pol,iqbz,ig1)*dV_kmq(:,iv,iqbz))
         if(iv>=NL_bands(1)) OSCLL_eq(iv,i_n,ig1,iqbz)=OSCLL(i_n,iv,ik_mem,i_sp_pol,iqbz,ig1)
       enddo
     enddo
   enddo
 enddo
!$omp end parallel do
 !
 do i_n=NL_bands(1),NL_bands(2)
   do i_m=i_n,NL_bands(2)
    !
    ! sum_v conjg(O_m(G2)) O_n(G1) with O -> O_eq+O, minus the equilibrium part
    !
!$omp parallel do default(shared), private(iqbz,ig1,ig2), collapse(3)
    do ig2=1,ng_oscll
      do ig1=1,ng_oscll
        do iqbz=1,q%nbz
          OSCLL_sum(iqbz,ig1,ig2)=dot_product(OSCLL_eq (:nbf,i_m,ig2,iqbz),OSCLL_val(:nbf,i_n,ig1,iqbz))+ &
&                                 dot_product(OSCLL_val(:nbf,i_m,ig2,iqbz),OSCLL_eq (:nbf,i_n,ig1,iqbz))+ &
&                                 dot_product(OSCLL_val(:nbf,i_m,ig2,iqbz),OSCLL_val(:nbf,i_n,ig1,iqbz))
        enddo
      enddo
    enddo
!$omp end parallel do
    !
    H_nl(i_n,i_m)=H_nl(i_n,i_m)+spin_occ*sum(OSCLL_sum*W)
    !
   enddo
 enddo
 !
 ! Symmetrization
 !
 do i_n=NL_bands(1),NL_bands(2)
   do i_m=i_n+1,NL_bands(2)
     H_nl(i_m,i_n)=conjg(H_nl(i_n,i_m))
   enddo
   H_nl(i_n,i_n)=real(H_nl(i_n,i_n),DP)
 enddo
 !
#if defined _TIMING
 call timing('OSCLL compose NL',OPR='stop')
#endif
 !
end subroutine OSCLL_compose_vbands
