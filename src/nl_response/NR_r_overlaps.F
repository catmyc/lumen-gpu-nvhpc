!
! License-Identifier: GPL
!
! Copyright (C) 2026 The Lumen Team
!
! Authors (see AUTHORS file for details): CA
!
subroutine NR_r_overlaps(ikbz,i_sp_pol,E,k,r)
 !
 ! Interband position matrix elements r^a_jl = i<u_j|d_a u_l> (j,l not degenerate) between ALL
 ! bands in NR_bands at the BZ point ikbz, built only from the ground-state overlaps DIP_S:
 !
 !   r^{kappa_i}_jl ~ i/(2 dkappa_i) sum_{s=+-} s sum_{l' in p(G)} S_jl'(k,k+s) [S(G,p(G))^-1]_l'l
 !
 ! i.e. the covariant (dual-state) finite difference of PRB 69, 085106 (2004) restricted to the
 ! group G(l) of bands degenerate with l at k, and to the bands p(G) at k+s that continue them
 ! (matched by maximum overlap, see NR_band_transport). Intra-group elements are set to zero.
 ! Reduced -> Cartesian: r^a = sum_i a(i,a)/(2 pi) r^{kappa_i}. Error O(dk^2).
 ! The result is in the gauge of the wave-functions used for DIP_S at ikbz.
 !
 use pars,           ONLY:SP,pi,cI,cZERO
 use electrons,      ONLY:levels
 use DIPOLES,        ONLY:DIP_S
 use D_lattice,      ONLY:a
 use R_lattice,      ONLY:bz_samp,k_map
 use vec_operate,    ONLY:k_periodic_idx
 use nl_resp,        ONLY:NR_bands
 use functions,      ONLY:band_groups
 !
 implicit none
 !
 integer,       intent(in)  :: ikbz,i_sp_pol
 type(levels),  intent(in)  :: E
 type(bz_samp), intent(in)  :: k
 complex(SP),   intent(out) :: r(3,NR_bands(1):NR_bands(2),NR_bands(1):NR_bands(2))
 !
 ! Work Space
 !
 real(SP), parameter :: deg_thr=1.E-5_SP
 integer     :: b1,b2,ik,id_red,is,isg,idx(3),ik_m,l,lp,ia,nbf
 integer     :: blo(NR_bands(1):NR_bands(2)),bhi(NR_bands(1):NR_bands(2)),pmap(NR_bands(1):NR_bands(2))
 real(SP)    :: fac
 complex(SP) :: S(NR_bands(1):NR_bands(2),NR_bands(1):NR_bands(2))
 complex(SP) :: T(NR_bands(1):NR_bands(2),NR_bands(1):NR_bands(2))
 complex(SP) :: Tm(NR_bands(1):NR_bands(2),NR_bands(1):NR_bands(2))
 complex(SP) :: Dm(NR_bands(1):NR_bands(2),NR_bands(1):NR_bands(2))
 !
 b1=NR_bands(1)
 b2=NR_bands(2)
 ik=k%sstar(ikbz,1)
 nbf=E%nbf(i_sp_pol)
 call band_groups(E%E(b1:b2,ik,i_sp_pol),deg_thr,b1,blo,bhi)
 !
 r=cZERO
 !
 do id_red=1,3
   if (k_map%max_kdir(id_red)==1) cycle
   fac=real(k_map%max_kdir(id_red),SP)/(4._SP*pi*real(k_map%step,SP))
   do is=1,2
     isg=3-2*is
     if (isg==1) then
       S=DIP_S(b1:b2,b1:b2,id_red,ikbz,i_sp_pol)                         ! S(k,k+dk)
     else
       idx=k_map%k_map_inv(ikbz,:)
       idx(id_red)=idx(id_red)-k_map%step
       idx=k_periodic_idx(idx,k_map)
       ik_m=k_map%k_map_dir(idx(1),idx(2),idx(3))
       S=conjg(transpose(DIP_S(b1:b2,b1:b2,id_red,ik_m,i_sp_pol)))        ! S(k,k-dk)=S(k-dk,k)^+
     endif
     !
     ! Dual states of the matched groups: T(:,G) = S(:,p(G)) [S(G,p(G))]^-1
     call NR_band_transport(b1,b2,nbf,S,blo,bhi,pmap,Tm,Dm)
     T=matmul(S,Dm)
     !
     do ia=1,3
       r(ia,:,:)=r(ia,:,:)+cI*real(isg,SP)*fac*a(id_red,ia)*T(:,:)
     enddo
   enddo
 enddo
 !
 ! remove intra-group (Berry connection) elements
 do l=b1,b2
   do lp=blo(l),bhi(l)
     r(:,lp,l)=cZERO
   enddo
 enddo
 !
end subroutine NR_r_overlaps

