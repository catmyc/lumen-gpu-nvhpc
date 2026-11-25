!
! License-Identifier: GPL
!
! Copyright (C) 2016 The Yambo Team
!
! Authors (see AUTHORS file for details): CA
!
!> @brief Calculate current using the Souza-Iniguez-Vanderbilt formulation
!!
!! @param[in]       V_bands			time-dependent valence bands
!! @param[in]       k_map			k-points map in the BZ
!! @param[in]       Xk				k-points indexes
!! @param[in]       en				energies array
!!
!! @param[out]      NL_J			current vector
!
subroutine Berry_current_from_wf_derivative(en,Xk,k_map,V_bands,NL_J)
 !
 ! Evalute current using Eq. D1 of Souza et al. 
 ! PRB 69, 085106 (2004) 
 !
 use pars,           ONLY:SP,DP,cZERO=>cZERO_DP,pi=>pi_DP
 use electrons,      ONLY:n_sp_pol,levels,spin_occ
 use R_lattice,      ONLY:bz_samp,bz_map,nXkbz
 use D_lattice,      ONLY:a
 use vec_operate,    ONLY:get_id_perpendicular
 use parallel_m,     ONLY:PAR_COM_Xk_ibz_INDEX,PAR_IND_Xk_ibz,PAR_IND_Xk_bz
 use parallel_int,   ONLY:PP_redux_wait
 use QP_m,           ONLY:QP_nk
 use nl_optics,      ONLY:NL_bands
 use electric,       ONLY:l_no_res_symms,l_force_SndOrd
 !
 implicit none           
 !
 type(levels),  intent(in)  :: en
 type(bz_samp), intent(in)  :: Xk
 type(bz_map),  intent(in)  :: k_map
 complex(DP),   intent(out) :: NL_J(3)
 complex(DP),   intent(in)  :: V_bands(NL_bands(2),maxval(en%nbf),QP_nk,n_sp_pol)
 !
 ! Work Space
 !
 integer       :: ik,i1,iv,isp,ikbz,Nperpend,id,id2,id3,is
 integer       :: id_red,istep,max_step
 complex(DP)   :: NL_J_red(3)
 complex(DP)   :: VH_bands(NL_bands(1):NL_bands(2),maxval(en%nbf),Xk%nibz,n_sp_pol)
 complex(DP)   :: V_tilde(maxval(en%nbf),NL_bands(1):NL_bands(2),2)
 complex(DP)   :: delta_V_tilde(maxval(en%nbf),NL_bands(1):NL_bands(2),2)
 !
 ! Build the < v_n | H_k | 
 !
 VH_bands=cZERO
 do isp=1,n_sp_pol
   do ik=1,Xk%nibz
     !
     if(.not.PAR_IND_Xk_ibz%element_1D(ik)) cycle
     !
!$omp parallel do default(shared), private(i1)
     do i1=NL_bands(1),NL_bands(2)
       VH_bands(i1,:,ik,isp)=en%E(i1,ik,isp)*conjg(V_bands(i1,:,ik,isp))
     enddo
!$omp end parallel do
     !
   enddo
 enddo
 !
 call PP_redux_wait(VH_bands,COMM=PAR_COM_Xk_ibz_INDEX%COMM)
 !
 NL_J     = cZERO
 NL_J_red = cZERO
 !
 if (n_sp_pol==2) call error("Berry_current_from_wf_derivative not coded for n_sp_pol==2")
 !
 isp  =1
 !
 ! Calculate | \der_k v_k> and make the product < v_k | H_k | \der_k v_k >
 !
 do id_red=1,3
   !
   if(k_map%max_kdir(id_red)/=1) then   
     !
     call get_id_perpendicular(id_red,id2,id3)
     !
     Nperpend=k_map%max_kdir(id2)*k_map%max_kdir(id3)       
     !
     ! The k-derivative must be the same used for the field coupling in the dynamics
     ! (Build_W_operator, Build_Overlaps_det_NEQ): four-point formula (4*D(dk)-D(2dk))/3,
     ! Eq. 97 of PRB 63, 155107 (2001), with at least 6 k-points along the direction.
     ! With the two-point formula the DC current (shift current) is strongly underestimated
     ! above the gap: the derivative acts on the resonant first-order states, whose width
     ! in k is ~eta/|v|, much smaller than dk on usual grids.
     !
     max_step=1
     if(k_map%max_kdir(id_red)>=6.and..not.l_force_SndOrd) max_step=2
     !
     do ikbz=1,nXkbz
       !
       if(.not.PAR_IND_Xk_bz%element_1D(ikbz)) cycle
       !
       do istep=1,max_step
         call Build_tilde_vbands(en,Xk,ikbz,isp,istep,id_red,V_bands(:,:en%nbf(isp),:,isp),V_tilde)
!$OMP PARALLEL WORKSHARE  
         delta_V_tilde(:,:,istep)=(V_tilde(:,:,1)-V_tilde(:,:,2))/dble(istep*k_map%step)
!$OMP END PARALLEL WORKSHARE  
       enddo
       !
       ik = Xk%sstar(ikbz,1)
       !
       if(max_step==1) then
!$omp parallel do default(shared), private(iv), reduction(+:NL_J_red)
         do iv=1,en%nbf(isp)
           NL_J_red(id_red)=NL_J_red(id_red)+sum(VH_bands(:,iv,ik,isp)*delta_V_tilde(iv,:,1))
         enddo
!$omp end parallel do
       elseif(max_step==2) then
!$omp parallel do default(shared), private(iv), reduction(+:NL_J_red)
         do iv=1,en%nbf(isp)
           NL_J_red(id_red)=NL_J_red(id_red)+sum(VH_bands(:,iv,ik,isp) &
           &    *(4._DP*delta_V_tilde(iv,:,1)-delta_V_tilde(iv,:,2)))/3._DP
         enddo
!$omp end parallel do
       endif
       !
     enddo
     !
     ! Notice that the 2.0 originates from H i\der_k +i \der_k H = 2 * Re[H i\der_k]
     ! (inside the if: Nperpend is not defined for non-periodic directions)
     !
     NL_J_red(id_red)=2.0_DP*spin_occ*real(NL_J_red(id_red),DP)/dble(Nperpend)
     !
   endif
   !
 enddo
 !
 call PP_redux_wait(NL_J_red,COMM=PAR_COM_Xk_ibz_INDEX%COMM)
 !  
 ! Transform in cartesian coordinates
 ! 
!$omp parallel do default(shared), private(id)
 do id=1,3
   NL_J(id)=sum(NL_J_red(:)*a(:,id))/(4.0_DP*pi)
 enddo
!$omp end parallel do
 !
 ! Apply residual symmetries
 !
 if(.not.l_no_res_symms) call Apply_symm_vec_DP(NL_J)
 !
end subroutine Berry_current_from_wf_derivative
