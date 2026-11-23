!
! License-Identifier: GPL
!
! Copyright (C) 2016 The Yambo Team
!
! Authors (see AUTHORS file for details): MG CA
!
!> @brief Calculate the density matrix variation \Delta \rho_{ij}
!!
!! @param[in]       V_bands                     time-dependent valence bands
!! @param[in]       en                          energies array
!!
!! @param[out]      dG                          \Delta G-lesser diagonal part = -i\rho
!
subroutine NL_build_dG_lesser(en,V_bands,dG) 
 !
 ! Single precision output (used by floquet and for the carriers number), see NL_build_dG_lesser_DP
 !
 use pars,           ONLY:SP,DP
 use electrons,      ONLY:levels,n_sp_pol
 use nl_optics,      ONLY:NL_bands
 use QP_m,           ONLY:QP_nk
 !
 implicit none
 !
 type(levels), intent(in)  :: en
 complex(DP),  intent(in)  :: V_bands(NL_bands(2),maxval(en%nbf),QP_nk,n_sp_pol)
 complex(SP),  intent(out) :: dG(NL_bands(1):NL_bands(2),NL_bands(1):NL_bands(2),QP_nk,n_sp_pol)
 !
 complex(DP), allocatable :: dG_DP(:,:,:,:)
 !
 allocate(dG_DP(NL_bands(1):NL_bands(2),NL_bands(1):NL_bands(2),QP_nk,n_sp_pol))
 call NL_build_dG_lesser_DP(en,V_bands,dG_DP)
 dG=cmplx(dG_DP,kind=SP)
 deallocate(dG_DP)
 !
end subroutine NL_build_dG_lesser
!
subroutine NL_build_dG_lesser_DP(en,V_bands,dG) 
 !
 ! Mixed precision: dG = i occ ( V V^dag - 1_occ ) is computed and stored in double precision
 ! (dG is the variation of the density matrix used by the collisions and by the damping)
 !
 use pars,           ONLY:SP,DP,cI_DP,cZERO_DP
 use electrons,      ONLY:levels,spin_occ,n_sp_pol
 use nl_optics,      ONLY:NL_bands
 use QP_m,           ONLY:QP_nk
 use parallel_m,     ONLY:PAR_IND_Xk_ibz,PAR_COM_Xk_ibz_INDEX
 use parallel_int,   ONLY:PP_redux_wait
#if defined _TIMING
 use timing_m,       ONLY:timing
#endif
 !
 implicit none
 !
 type(levels), intent(in)  :: en
 complex(DP),  intent(in)  :: V_bands(NL_bands(2),maxval(en%nbf),QP_nk,n_sp_pol)
 complex(DP),  intent(out) :: dG(NL_bands(1):NL_bands(2),NL_bands(1):NL_bands(2),QP_nk,n_sp_pol)
 !
 ! Workspace
 !
 integer     :: i1,i2,is,ik,nbf
 complex(DP) :: dG_DP
 !
#if defined _TIMING
 call timing('NL build_dG',OPR='start')
#endif
 !
!$OMP PARALLEL WORKSHARE  
 dG=cZERO_DP
!$OMP END PARALLEL WORKSHARE  
 !
 do is=1,n_sp_pol
 nbf=en%nbf(1)
 do ik=1,QP_nk
   if (.not.PAR_IND_Xk_ibz%element_1D(ik)) cycle
!$omp parallel do default(shared), private(i1,i2,dG_DP)
   do i1=NL_bands(1),NL_bands(2)             
     do i2=i1,NL_bands(2)
       dG_DP=dot_product(V_bands(i2,1:nbf,ik,is),V_bands(i1,1:nbf,ik,is))
       if (i1==i2.and.i1<=en%nbf(is)) dG_DP=dG_DP-1._DP
       ! dG = i*occ*(V V^dag - 1) is anti-hermitian
       dG(i1,i2,ik,is)=cI_DP*spin_occ*dG_DP
       if (i1/=i2) dG(i2,i1,ik,is)=cI_DP*spin_occ*conjg(dG_DP)
     enddo
   enddo
!$omp end parallel do
 enddo
 enddo
 !
 call PP_redux_wait(dG,COMM=PAR_COM_Xk_ibz_INDEX%COMM )
 !
#if defined _TIMING
 call timing('NL build_dG',OPR='stop')
#endif
 !
end subroutine NL_build_dG_lesser_DP
