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
 !   r^{kappa_i}_jl ~ i/(2 dkappa_i) sum_{s=+-} s sum_{l' in G(l)} S_jl'(k,k+s) [S_GG(k,k+s)^-1]_l'l
 !
 ! i.e. the covariant (dual-state) finite difference of PRB 69, 085106 (2004) restricted to the
 ! group G(l) of bands degenerate with l at k. Intra-group elements are set to zero.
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
 integer     :: b1,b2,ik,id_red,is,isg,idx(3),ik_m,l,j,lp,ng,ia
 integer     :: blo(NR_bands(1):NR_bands(2)),bhi(NR_bands(1):NR_bands(2))
 real(SP)    :: fac
 complex(SP) :: S(NR_bands(1):NR_bands(2),NR_bands(1):NR_bands(2))
 complex(SP) :: T(NR_bands(1):NR_bands(2),NR_bands(1):NR_bands(2))
 complex(SP) :: Sg(NR_bands(2)-NR_bands(1)+1,NR_bands(2)-NR_bands(1)+1)
 !
 b1=NR_bands(1)
 b2=NR_bands(2)
 ik=k%sstar(ikbz,1)
 call NR_band_groups(E%E(b1:b2,ik,i_sp_pol),b2-b1+1,deg_thr,blo,bhi)
 blo=blo+b1-1
 bhi=bhi+b1-1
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
     ! Group dual states: T(:,G) = S(:,G) [S(G,G)]^-1
     l=b1
     do while (l<=b2)
       ng=bhi(l)-blo(l)+1
       Sg(1:ng,1:ng)=S(blo(l):bhi(l),blo(l):bhi(l))
       call NR_small_inverse(ng,Sg(1:ng,1:ng))
       T(:,blo(l):bhi(l))=matmul(S(:,blo(l):bhi(l)),Sg(1:ng,1:ng))
       l=bhi(l)+1
     enddo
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
!
subroutine NR_band_groups(en,nb,thr,blo,bhi)
 ! blo(i):bhi(i) = indices (1..nb) of the bands degenerate with band i (en sorted)
 use pars, ONLY:SP
 implicit none
 integer,  intent(in)  :: nb
 real(SP), intent(in)  :: en(nb),thr
 integer,  intent(out) :: blo(nb),bhi(nb)
 integer :: i1,i2
 i1=1
 do while (i1<=nb)
   i2=i1
   do while (i2<nb)
     if (abs(en(i2+1)-en(i1))>thr) exit
     i2=i2+1
   enddo
   blo(i1:i2)=i1
   bhi(i1:i2)=i2
   i1=i2+1
 enddo
end subroutine NR_band_groups
!
subroutine NR_small_inverse(n,M)
 ! In-place inverse of a small complex matrix (Gauss-Jordan with partial pivoting)
 use pars, ONLY:SP
 implicit none
 integer,     intent(in)    :: n
 complex(SP), intent(inout) :: M(n,n)
 integer     :: i,j,p
 complex(SP) :: A(n,2*n),tmp(2*n),piv
 A=(0._SP,0._SP)
 A(:,1:n)=M
 do i=1,n
   A(i,n+i)=(1._SP,0._SP)
 enddo
 do i=1,n
   p=i-1+maxloc(abs(A(i:n,i)),1)
   if (p/=i) then
     tmp=A(i,:); A(i,:)=A(p,:); A(p,:)=tmp
   endif
   piv=A(i,i)
   if (abs(piv)<1.E-12_SP) call error(' NR_small_inverse: singular overlap block (k-grid too coarse?)')
   A(i,:)=A(i,:)/piv
   do j=1,n
     if (j==i) cycle
     A(j,:)=A(j,:)-A(j,i)*A(i,:)
   enddo
 enddo
 M=A(:,n+1:2*n)
end subroutine NR_small_inverse
