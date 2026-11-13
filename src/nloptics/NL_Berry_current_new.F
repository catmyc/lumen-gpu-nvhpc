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
subroutine NL_Berry_current_new(en,Xk,k_map,V_bands,NL_J)
 !
 ! In the continuum the current of Souza et al. PRB 69, 085106 (2004), Eq. D1, can be written
 ! in two equivalent ways (the difference is the BZ integral of a total derivative):
 !
 !   J = spin_occ < Tr[ H_k  d_k rho_k ] >_BZ  =  - spin_occ < Tr[ rho_k  d_k H_k ] >_BZ
 !
 ! NL_Berry_current uses the first form: the finite difference acts on the time-dependent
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
 ! In IPA H_k = diag(E_k) is time-independent: the velocity is computed once and stored.
 ! (For non-local self-energies, e.g. SEX, H_k(t) must be used and the velocity rebuilt
 !  when H changes: this requires H at the neighbours, not implemented here.)
 !
 use pars,           ONLY:SP,cZERO,cONE,pi
 use electrons,      ONLY:n_sp_pol,levels,spin_occ
 use R_lattice,      ONLY:bz_samp,bz_map,nXkbz
 use D_lattice,      ONLY:a
 use vec_operate,    ONLY:k_periodic_idx
 use parallel_m,     ONLY:PAR_COM_Xk_ibz_INDEX,PAR_IND_Xk_bz
 use parallel_int,   ONLY:PP_redux_wait
 use QP_m,           ONLY:QP_nk
 use nl_optics,      ONLY:NL_bands
 use electric,       ONLY:l_no_res_symms,l_force_SndOrd
 use DIPOLES,        ONLY:DIP_S
 !
 implicit none
 !
 type(levels),  intent(in)  :: en
 type(bz_samp), intent(in)  :: Xk
 type(bz_map),  intent(in)  :: k_map
 complex(SP),   intent(out) :: NL_J(3)
 complex(SP),   intent(in)  :: V_bands(NL_bands(2),maxval(en%nbf),QP_nk,n_sp_pol)
 !
 ! Work Space
 !
 integer       :: ik,ikbz,iv,isp,id,id_red,istep,max_step,nb1,nb2,ikp,ikm,ikp_ibz,ikm_ibz,idx(3),i1
 complex(SP)   :: Smat(NL_bands(1):NL_bands(2),NL_bands(1):NL_bands(2))
 complex(SP)   :: Tp(NL_bands(1):NL_bands(2),NL_bands(1):NL_bands(2))
 complex(SP)   :: Tm(NL_bands(1):NL_bands(2),NL_bands(1):NL_bands(2))
 complex(SP)   :: Hp(NL_bands(1):NL_bands(2),NL_bands(1):NL_bands(2))
 complex(SP)   :: Hm(NL_bands(1):NL_bands(2),NL_bands(1):NL_bands(2))
 complex(SP)   :: Dk(NL_bands(1):NL_bands(2),NL_bands(1):NL_bands(2),2)
 complex(SP)   :: vV(NL_bands(1):NL_bands(2))
 complex(SP)   :: NL_J_loc(3)
 !
 complex(SP), allocatable, save :: v_k(:,:,:,:)   ! d_k H in the band basis at k, (nb1:nb2,nb1:nb2,3,nXkbz)
 logical,                  save :: l_v_done=.false.
 !
 if (n_sp_pol==2) call error("NL_Berry_current_new not coded for n_sp_pol==2")
 !
 isp=1
 nb1=NL_bands(1)
 nb2=NL_bands(2)
 !
 ! Velocity operator from the transported Hamiltonian (once)
 ! =========================================================
 if(.not.l_v_done) then
   !
   allocate(v_k(nb1:nb2,nb1:nb2,3,nXkbz))
   v_k=cZERO
   !
   do ikbz=1,nXkbz
     !
     if(.not.PAR_IND_Xk_bz%element_1D(ikbz)) cycle
     !
     do id_red=1,3
       !
       if(k_map%max_kdir(id_red)==1) cycle   ! non-periodic direction
       !
       ! Same stencil of Build_W_operator / Build_Overlaps_det_NEQ
       max_step=1
       if(k_map%max_kdir(id_red)>=6.and..not.l_force_SndOrd) max_step=2
       !
       do istep=1,max_step
         !
         idx=k_map%k_map_inv(ikbz,:)
         idx(id_red)=idx(id_red)+istep*k_map%step
         idx=k_periodic_idx(idx,k_map)
         ikp=k_map%k_map_dir(idx(1),idx(2),idx(3))
         !
         idx=k_map%k_map_inv(ikbz,:)
         idx(id_red)=idx(id_red)-istep*k_map%step
         idx=k_periodic_idx(idx,k_map)
         ikm=k_map%k_map_dir(idx(1),idx(2),idx(3))
         !
         ikp_ibz=Xk%sstar(ikp,1)
         ikm_ibz=Xk%sstar(ikm,1)
         !
         ! S(k,k+s dk) and S(k,k-s dk) = S(k-s dk,k)^+
         Smat=DIP_S(nb1:nb2,nb1:nb2,id_red+(istep-1)*3,ikbz,isp)
         call polar_factor(Smat,Tp)
         Smat=conjg(transpose(DIP_S(nb1:nb2,nb1:nb2,id_red+(istep-1)*3,ikm,isp)))
         call polar_factor(Smat,Tm)
         !
         ! H~(k') = T diag(E_k') T^+
         do i1=nb1,nb2
           Hp(:,i1)=Tp(:,i1)*en%E(i1,ikp_ibz,isp)
           Hm(:,i1)=Tm(:,i1)*en%E(i1,ikm_ibz,isp)
         enddo
         Hp=matmul(Hp,conjg(transpose(Tp)))
         Hm=matmul(Hm,conjg(transpose(Tm)))
         !
         ! derivative with respect to the reduced coordinate along id_red
         Dk(:,:,istep)=(Hp-Hm)*real(k_map%max_kdir(id_red),SP)/real(2*istep*k_map%step,SP)
         !
       enddo
       !
       if(max_step==2) Dk(:,:,1)=(4._SP*Dk(:,:,1)-Dk(:,:,2))/3._SP
       !
       ! Cartesian components: d_k = sum_d a_d/(2pi) d_kappa_d
       do id=1,3
         v_k(:,:,id,ikbz)=v_k(:,:,id,ikbz)+Dk(:,:,1)*a(id_red,id)/(2._SP*pi)
       enddo
       !
     enddo
     !
     ! Hermitian part (the transported H~ are Hermitian, this only removes round-off)
     do id=1,3
       v_k(:,:,id,ikbz)=0.5_SP*(v_k(:,:,id,ikbz)+conjg(transpose(v_k(:,:,id,ikbz))))
     enddo
     !
   enddo
   !
   l_v_done=.true.
   !
 endif
 !
 ! J = - spin_occ < Tr[ rho_k v_k ] >_BZ ,  rho_k = sum_v |V_v><V_v|
 ! =========================================================
 NL_J_loc=cZERO
 !
 do ikbz=1,nXkbz
   !
   if(.not.PAR_IND_Xk_bz%element_1D(ikbz)) cycle
   !
   ik = Xk%sstar(ikbz,1)
   !
   do id=1,3
     do iv=1,en%nbf(isp)
       vV=matmul(v_k(:,:,id,ikbz),V_bands(nb1:nb2,iv,ik,isp))
       NL_J_loc(id)=NL_J_loc(id)+sum(conjg(V_bands(nb1:nb2,iv,ik,isp))*vV)
     enddo
   enddo
   !
 enddo
 !
 NL_J_loc=-spin_occ*real(NL_J_loc,SP)/real(nXkbz,SP)
 !
 call PP_redux_wait(NL_J_loc,COMM=PAR_COM_Xk_ibz_INDEX%COMM)
 !
 NL_J=NL_J_loc
 !
 ! Apply residual symmetries
 !
 if(.not.l_no_res_symms) call Apply_symm_vec(NL_J)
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
     complex(SP), intent(in)  :: S(nb1:nb2,nb1:nb2)
     complex(SP), intent(out) :: T(nb1:nb2,nb1:nb2)
     complex(SP) :: Id(nb1:nb2,nb1:nb2)
     integer     :: it,ib
     Id=cZERO
     do ib=nb1,nb2
       Id(ib,ib)=cONE
     enddo
     T=S
     do it=1,100
       T=0.5_SP*matmul(T,3._SP*Id-matmul(conjg(transpose(T)),T))
     enddo
   end subroutine polar_factor
   !
end subroutine NL_Berry_current_new
