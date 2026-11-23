!
! License-Identifier: GPL
!
! Copyright (C) 2016 The Yambo Team
!
! Authors (see AUTHORS file for details): CA MG
!
! This subroutine fill the W_electric matrix 
!
subroutine SC_add_efield(E,k,i_sp_pol,V_bands,Pol)
 !
 use pars,           ONLY:SP,DP,cZERO
 use units,          ONLY:SPEED_OF_LIGHT
 use fields,         ONLY:A_tot,A_ext,Efield
 use R_lattice,      ONLY:bz_samp
 use QP_m,           ONLY:QP_nk
 use electrons,      ONLY:levels
 use electric,       ONLY:W_electric
 use SC,             ONLY:SC_bands
 !
 implicit none
 !
 type(bz_samp), intent(in)  :: k
 type(levels),  intent(in)  :: E
 integer,       intent(in)  :: i_sp_pol
 complex(SP),   intent(in)  :: V_bands(SC_bands(1):SC_bands(2),E%nbf(i_sp_pol),QP_nk)
 complex(SP),   intent(out) :: Pol(3)
 !
 ! The Berry phase routines work in double precision (see hamiltonian_libs)
 !
 complex(DP) :: Wk(3,SC_bands(1):SC_bands(2),SC_bands(1):SC_bands(2))
 complex(DP) :: W_tmp(SC_bands(1):SC_bands(2),SC_bands(1):SC_bands(2))
 complex(DP) :: V_DP(SC_bands(1):SC_bands(2),E%nbf(i_sp_pol),QP_nk)
 complex(DP) :: E_vec_pot(3)
 !
 ! Working space
 !
 integer :: ik
 logical :: l_induced_field=.false.
 !
 ! Calculate the Berry Polarization and update the Overlaps
 !
 if (i_sp_pol==1) Pol=cZERO
 !
 call SC_Berry_polarization(E,k,i_sp_pol,V_bands,Pol)
 !
 if( Efield(1)%ef_name=="NONE") return
 !
 ! External Field
 !
 A_ext%vecpot_vel=-SPEED_OF_LIGHT*Efield(1)%amplitude*Efield(1)%versor
 !
 A_tot%vecpot_vel=A_ext%vecpot_vel
 if (l_induced_field) A_tot%vecpot_vel=A_tot%vecpot_vel+Pol
 !
 ! Calculated in the WFo basis
 !
 W_electric=cZERO
 V_DP=V_bands
 E_vec_pot=-A_tot%vecpot_vel/SPEED_OF_LIGHT
 !
 do ik=1,QP_nk
   call Build_W_operator(E,k,ik,i_sp_pol,V_DP,Wk)
   W_tmp=(0._DP,0._DP)
   call Apply_W_field(E_vec_pot,Wk,W_tmp)
   W_electric(:,:,ik,i_sp_pol)=W_electric(:,:,ik,i_sp_pol)+cmplx(W_tmp,kind=SP)
 enddo
 !
end subroutine SC_add_efield
!
!> Wrapper to the (double precision) Berry_polarization_NEQ for the
!> single precision rotation matrices of the SC code
subroutine SC_Berry_polarization(E,k,i_sp_pol,V_bands,Pol)
 !
 use pars,           ONLY:SP,DP
 use R_lattice,      ONLY:bz_samp
 use QP_m,           ONLY:QP_nk
 use electrons,      ONLY:levels
 use SC,             ONLY:SC_bands
 !
 implicit none
 !
 type(bz_samp), intent(in)    :: k
 type(levels),  intent(in)    :: E
 integer,       intent(in)    :: i_sp_pol
 complex(SP),   intent(in)    :: V_bands(SC_bands(1):SC_bands(2),E%nbf(i_sp_pol),QP_nk)
 complex(SP),   intent(inout) :: Pol(3)
 !
 complex(DP) :: V_DP(SC_bands(1):SC_bands(2),E%nbf(i_sp_pol),QP_nk),Pol_DP(3)
 !
 V_DP  =V_bands
 Pol_DP=Pol
 call Berry_polarization_NEQ(E,k,i_sp_pol,V_DP,Pol_DP)
 Pol   =cmplx(Pol_DP,kind=SP)
 !
end subroutine SC_Berry_polarization
