!
! License-Identifier: GPL
!
! Copyright (C) 2026 The Lumen Team
!
! Authors (see AUTHORS file for details): CA
!
!> @brief Current in the length gauge with the k-derivative acting on the Hamiltonian
!!
!! @param[in]       en                          energies array
!! @param[in]       Xk                          k-points
!! @param[in]       k_map                       k-points map in the BZ
!! @param[in]       V_bands                     time-dependent valence bands
!!
!! @param[out]      NL_J                        current vector (to be divided by DL_vol)
!
subroutine Berry_current_from_H_derivative(en,Xk,k_map,V_bands,NL_J)
 !
 ! In the continuum the current of Souza et al. PRB 69, 085106 (2004), Eq. D1, can be written
 ! in two equivalent ways (the difference is the BZ integral of a total derivative):
 !
 !   J = spin_occ < Tr[ H_k  d_k rho_k ] >_BZ  =  - spin_occ < Tr[ rho_k  d_k H_k ] >_BZ
 !
 ! Berry_current_from_wf_derivative uses the first form: the finite difference acts on the time-dependent
 ! valence states (dual states), which contain the resonant first-order coherences and
 ! populations, narrow in k (~eta/|v|). On usual grids the DC component (shift current) is
 ! then strongly underestimated and the higher order stencil does not cure it.
 !
 ! Here we use the second form. The covariant derivative of H is built from the
 ! Hamiltonian at the neighbours, transported into the band basis at k with the unitary
 ! (polar) part of the overlap matrix S(k,k') = <u_i(k)|u_j(k')> in the NL_bands window:
 !
 !   T(k,k') = S (S^+ S)^{-1/2}       H~(k') = T H(k') T^+
 !
 !   d_kappa H = N/(2 s dk) [H~(k+s dk) - H~(k-s dk)]   (s=1, or (4 D(1)-D(2))/3 as in
 !                                                       Build_W_operator)
 !   d_k = sum_d a_d/(2 pi) d_kappa_d
 !
 ! The derivative acts on a smooth function of k: the error is O(dk^2) (O(dk^4)) on the
 ! velocity operator itself and the DC current coincides with Tr[rho v] (dipoles).
 ! The polar factor of the whole window is basis independent: band crossings inside the
 ! window are handled automatically.
 !
 ! H_k = diag(E_k) + DeltaSigma_k(t)
 !
 ! * diag(E_k): time independent, its derivative v0_k is computed once and stored.
 ! * DeltaSigma_k(t): non-local part of the time-dependent Hamiltonian (TD-SEX, TD-HF with
 !   collisions, LSEX/LHF with oscillators), stored by NL_Hamiltonian in NL_Sigma_nl for all
 !   the IBZ k-points (allocated only if the current is evaluated with the H-derivative current (default) and the
 !   Hamiltonian contains a non-local self-energy). Its derivative gives the term
 !   i[Sigma,r] of the velocity, missing in the current from the dipoles DIP_v.
 !   Local potentials (Hartree, local xc) commute with r and are not included; the
 !   macroscopic terms (JGM, LRC) act as an electric field and are not included either.
 !   As for V_bands, DeltaSigma at a point of the star of k is the one at the IBZ point
 !   (only the symmetries compatible with the field are used).
 !
 ! Storage (only for the BZ points of this CPU, PAR_Xk_bz_index):
 !   v0_k(nb,nb,3,PAR_Xk_nbz)                  always
 !   T_k(nb,nb,2 (+/-),2 (step),3,PAR_Xk_nbz)  only with a non-local self-energy
 !
 use pars,           ONLY:SP,DP,cZERO=>cZERO_DP,cONE=>cONE_DP,pi=>pi_DP
 use electrons,      ONLY:n_sp_pol,levels,spin_occ
 use R_lattice,      ONLY:bz_samp,bz_map,nXkbz
 use D_lattice,      ONLY:a
 use vec_operate,    ONLY:k_periodic_idx
 use parallel_m,     ONLY:PAR_COM_Xk_ibz_INDEX,PAR_IND_Xk_bz,PAR_Xk_bz_index,PAR_Xk_nbz
 use parallel_int,   ONLY:PP_redux_wait
 use QP_m,           ONLY:QP_nk
 use nl_optics,      ONLY:NL_bands,NL_Sigma_nl
 use electric,       ONLY:l_no_res_symms,l_force_SndOrd
 use DIPOLES,        ONLY:DIP_S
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
 integer       :: ik,ikbz,ik_loc,iv,isp,id,id_red,istep,is,nb1,nb2,ikn,i1,idx(3),isg
 complex(DP)   :: Smat(NL_bands(1):NL_bands(2),NL_bands(1):NL_bands(2))
 complex(DP)   :: Tn(NL_bands(1):NL_bands(2),NL_bands(1):NL_bands(2))
 complex(DP)   :: Hn(NL_bands(1):NL_bands(2),NL_bands(1):NL_bands(2),2)
 complex(DP)   :: Dk(NL_bands(1):NL_bands(2),NL_bands(1):NL_bands(2),2)
 complex(DP)   :: vtot(NL_bands(1):NL_bands(2),NL_bands(1):NL_bands(2),3)
 complex(DP)   :: vV(NL_bands(1):NL_bands(2))
 complex(DP)   :: NL_J_loc(3)
 logical       :: l_sigma
 !
 complex(DP), allocatable, save :: v0_k(:,:,:,:)         ! d_k diag(E) in the band basis at k
 complex(DP), allocatable, save :: T_k(:,:,:,:,:,:)      ! transport k <- k +/- s dk
 integer,     allocatable, save :: ik_nb(:,:,:,:)        ! IBZ index of k +/- s dk
 integer,                  save :: max_step(3)
 logical,                  save :: l_v_done=.false.
 !
 if (n_sp_pol==2) call error("Berry_current_from_H_derivative not coded for n_sp_pol==2")
 !
 isp=1
 nb1=NL_bands(1)
 nb2=NL_bands(2)
 l_sigma=allocated(NL_Sigma_nl)
 !
 ! Static part: transport and velocity from the transported energies (once)
 ! ==========================================================================
 if(.not.l_v_done) then
   !
   ! Same stencil of Build_W_operator / Build_Overlaps_det_NEQ
   max_step=1
   do id_red=1,3
     if(k_map%max_kdir(id_red)>=6.and..not.l_force_SndOrd) max_step(id_red)=2
   enddo
   !
   allocate(v0_k(nb1:nb2,nb1:nb2,3,max(PAR_Xk_nbz,1)))
   v0_k=cZERO
   if (l_sigma) then
     allocate(T_k(nb1:nb2,nb1:nb2,2,2,3,max(PAR_Xk_nbz,1)))
     allocate(ik_nb(2,2,3,max(PAR_Xk_nbz,1)))
     T_k=cZERO
     ik_nb=0
   endif
   !
   do ikbz=1,nXkbz
     !
     if(.not.PAR_IND_Xk_bz%element_1D(ikbz)) cycle
     ik_loc=PAR_Xk_bz_index(ikbz)
     !
     do id_red=1,3
       !
       if(k_map%max_kdir(id_red)==1) cycle   ! non-periodic direction
       !
       do istep=1,max_step(id_red)
         do is=1,2
           isg=3-2*is                         ! is=1: k+s dk, is=2: k-s dk
           idx=k_map%k_map_inv(ikbz,:)
           idx(id_red)=idx(id_red)+isg*istep*k_map%step
           idx=k_periodic_idx(idx,k_map)
           ikn=k_map%k_map_dir(idx(1),idx(2),idx(3))
           !
           ! S(k,k+s dk) = DIP_S(k) ;  S(k,k-s dk) = S(k-s dk,k)^+ = DIP_S(k-s dk)^+
           if (isg==1) then
             Smat=DIP_S(nb1:nb2,nb1:nb2,id_red+(istep-1)*3,ikbz,isp)
           else
             Smat=conjg(transpose(DIP_S(nb1:nb2,nb1:nb2,id_red+(istep-1)*3,ikn,isp)))
           endif
           call polar_factor(Smat,Tn)
           !
           do i1=nb1,nb2
             Hn(:,i1,is)=Tn(:,i1)*en%E(i1,Xk%sstar(ikn,1),isp)
           enddo
           Hn(:,:,is)=matmul(Hn(:,:,is),conjg(transpose(Tn)))
           !
           if (l_sigma) then
             T_k(:,:,is,istep,id_red,ik_loc)=Tn
             ik_nb(is,istep,id_red,ik_loc)=Xk%sstar(ikn,1)
           endif
         enddo
         Dk(:,:,istep)=(Hn(:,:,1)-Hn(:,:,2))*real(k_map%max_kdir(id_red),DP)/real(2*istep*k_map%step,DP)
       enddo
       !
       if(max_step(id_red)==2) Dk(:,:,1)=(4._DP*Dk(:,:,1)-Dk(:,:,2))/3._DP
       !
       ! Cartesian components: d_k = sum_d a_d/(2pi) d_kappa_d
       do id=1,3
         v0_k(:,:,id,ik_loc)=v0_k(:,:,id,ik_loc)+Dk(:,:,1)*a(id_red,id)/(2._DP*pi)
       enddo
       !
     enddo
     !
     ! Hermitian part (the transported H~ are Hermitian, this only removes round-off)
     do id=1,3
       v0_k(:,:,id,ik_loc)=0.5_DP*(v0_k(:,:,id,ik_loc)+conjg(transpose(v0_k(:,:,id,ik_loc))))
     enddo
     !
   enddo
   !
   l_v_done=.true.
   !
 endif
 !
 ! J = - spin_occ < Tr[ rho_k (v0_k + d_k DeltaSigma_k) ] >_BZ ,  rho_k = sum_v |V_v><V_v|
 ! ==========================================================================================
 NL_J_loc=cZERO
 !
 do ikbz=1,nXkbz
   !
   if(.not.PAR_IND_Xk_bz%element_1D(ikbz)) cycle
   ik_loc=PAR_Xk_bz_index(ikbz)
   !
   ik = Xk%sstar(ikbz,1)
   !
   vtot=v0_k(:,:,:,ik_loc)
   !
   if (l_sigma) then
     do id_red=1,3
       if(k_map%max_kdir(id_red)==1) cycle
       do istep=1,max_step(id_red)
         do is=1,2
           Hn(:,:,is)=matmul(matmul(T_k(:,:,is,istep,id_red,ik_loc), &
&                     cmplx(NL_Sigma_nl(nb1:nb2,nb1:nb2,ik_nb(is,istep,id_red,ik_loc),isp),kind=DP)), &
&                     conjg(transpose(T_k(:,:,is,istep,id_red,ik_loc))))
         enddo
         Dk(:,:,istep)=(Hn(:,:,1)-Hn(:,:,2))*real(k_map%max_kdir(id_red),DP)/real(2*istep*k_map%step,DP)
       enddo
       if(max_step(id_red)==2) Dk(:,:,1)=(4._DP*Dk(:,:,1)-Dk(:,:,2))/3._DP
       Dk(:,:,1)=0.5_DP*(Dk(:,:,1)+conjg(transpose(Dk(:,:,1))))
       do id=1,3
         vtot(:,:,id)=vtot(:,:,id)+Dk(:,:,1)*a(id_red,id)/(2._DP*pi)
       enddo
     enddo
   endif
   !
   do id=1,3
     do iv=1,en%nbf(isp)
       vV=matmul(vtot(:,:,id),V_bands(nb1:nb2,iv,ik,isp))
       NL_J_loc(id)=NL_J_loc(id)+sum(conjg(V_bands(nb1:nb2,iv,ik,isp))*vV)
     enddo
   enddo
   !
 enddo
 !
 NL_J_loc=-spin_occ*real(NL_J_loc,DP)/real(nXkbz,DP)
 !
 call PP_redux_wait(NL_J_loc,COMM=PAR_COM_Xk_ibz_INDEX%COMM)
 !
 NL_J=NL_J_loc
 !
 ! Apply residual symmetries
 !
 if(.not.l_no_res_symms) call Apply_symm_vec_DP(NL_J)
 !
 contains
   !
   subroutine polar_factor(S,T)
     !
     ! Unitary polar factor T = S (S^+ S)^{-1/2} by Newton-Schulz iterations
     ! X <- X (3 - X^+ X)/2, convergent for singular values in (0,sqrt(3)).
     ! The singular values of an overlap matrix are <= 1; zero singular values
     ! (states leaving the window) give a partial isometry.
     !
     complex(DP), intent(in)  :: S(nb1:nb2,nb1:nb2)
     complex(DP), intent(out) :: T(nb1:nb2,nb1:nb2)
     complex(DP) :: Id(nb1:nb2,nb1:nb2)
     integer     :: it,ib
     Id=cZERO
     do ib=nb1,nb2
       Id(ib,ib)=cONE
     enddo
     T=S
     do it=1,100
       T=0.5_DP*matmul(T,3._DP*Id-matmul(conjg(transpose(T)),T))
     enddo
   end subroutine polar_factor
   !
end subroutine Berry_current_from_H_derivative
