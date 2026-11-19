!
! License-Identifier: GPL
!
! Copyright (C) 2026 The Lumen Team
!
! Authors (see AUTHORS file for details): CA
!
subroutine NR_band_transport(n1,n2,nbf,Sk,blo,bhi,pmap,Tm,Dm)
 !
 ! Parallel transport between k and a neighbour k' = k + s dk, from the overlaps
 !   Sk(n,m) = <u_n(k)|u_m(k')>,   n,m in [n1,n2]
 !
 ! On coarse grids the band with index n at k' is often not the continuation of band n at k
 ! (crossings, |S_nn| << 1). Bands are therefore followed by character: inside the valence
 ! [n1,nbf] and inside the conduction [nbf+1,n2] manifold, each band n at k is matched to the
 ! band pmap(n) at k' with the largest |S|^2 (greedy assignment). For each degenerate group
 ! G = [blo(n),bhi(n)] at k:
 !
 !   Tm(G,p(G)) = polar (unitary) part of S(G,p(G))                (transport,  S/|S| if |G|=1)
 !   Dm(p(G),G) = [S(G,p(G))]^-1                                   (dual states of PRB 69, 085106)
 !
 ! all other elements are zero. If S(G,p(G)) is singular the dual falls back on Tm^+.
 ! On a fine grid pmap(n)=n, |S_nn| -> 1 and both reduce to the usual band-index expressions.
 !
 use pars,  ONLY:SP,cZERO
 !
 implicit none
 !
 integer,     intent(in)  :: n1,n2,nbf
 complex(SP), intent(in)  :: Sk(n1:n2,n1:n2)
 integer,     intent(in)  :: blo(n1:n2),bhi(n1:n2)
 integer,     intent(out) :: pmap(n1:n2)
 complex(SP), intent(out) :: Tm(n1:n2,n1:n2),Dm(n1:n2,n1:n2)
 !
 ! Work Space
 !
 integer     :: l,ng,it
 logical     :: ok
 complex(SP) :: P(n2-n1+1,n2-n1+1),Q(n2-n1+1,n2-n1+1),Id(n2-n1+1,n2-n1+1)
 !
 call match(n1,min(nbf,n2))
 if (nbf<n2) call match(max(nbf+1,n1),n2)
 !
 Tm=cZERO
 Dm=cZERO
 l=n1
 do while (l<=n2)
   ng=bhi(l)-blo(l)+1
   P(1:ng,1:ng)=Sk(blo(l):bhi(l),pmap(blo(l):bhi(l)))
   !
   ! dual: [S(G,p(G))]^-1
   Q(1:ng,1:ng)=P(1:ng,1:ng)
   call NR_small_inverse(ng,Q(1:ng,1:ng),ok)
   !
   ! transport: unitary polar factor of S(G,p(G))
   if (ng==1) then
     if (abs(P(1,1))>1.E-6_SP) P(1,1)=P(1,1)/abs(P(1,1))
   else
     ! Newton-Schulz X <- X (3 - X^+ X)/2, converges for singular values in (0,sqrt(3))
     Id(1:ng,1:ng)=cZERO
     do it=1,ng
       Id(it,it)=(1._SP,0._SP)
     enddo
     do it=1,60
       P(1:ng,1:ng)=0.5_SP*matmul(P(1:ng,1:ng),3._SP*Id(1:ng,1:ng)- &
&                   matmul(conjg(transpose(P(1:ng,1:ng))),P(1:ng,1:ng)))
     enddo
   endif
   Tm(blo(l):bhi(l),pmap(blo(l):bhi(l)))=P(1:ng,1:ng)
   !
   if (ok) then
     Dm(pmap(blo(l):bhi(l)),blo(l):bhi(l))=Q(1:ng,1:ng)
   else
     Dm(pmap(blo(l):bhi(l)),blo(l):bhi(l))=conjg(transpose(P(1:ng,1:ng)))
   endif
   l=bhi(l)+1
 enddo
 !
 contains
   !
   subroutine match(m1,m2)
     ! pmap(n) = band at k' matched to band n at k, greedy on |S(n,m)|^2 within [m1,m2]
     integer, intent(in) :: m1,m2
     real(SP) :: A(m1:m2,m1:m2)
     integer  :: i,loc(2)
     A=abs(Sk(m1:m2,m1:m2))**2
     do i=m1,m2
       loc=maxloc(A)+m1-1
       pmap(loc(1))=loc(2)
       A(loc(1),:)=-1._SP
       A(:,loc(2))=-1._SP
     enddo
   end subroutine match
   !
end subroutine NR_band_transport
!
subroutine NR_small_inverse(n,M,ok)
 ! In-place inverse of a small complex matrix (Gauss-Jordan with partial pivoting).
 ! ok=.false. (and M unchanged) if the matrix is numerically singular.
 use pars, ONLY:SP
 implicit none
 integer,     intent(in)    :: n
 complex(SP), intent(inout) :: M(n,n)
 logical,     intent(out)   :: ok
 integer     :: i,j,p
 complex(SP) :: A(n,2*n),tmp(2*n),piv
 ok=.false.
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
   if (abs(piv)<1.E-6_SP) return
   A(i,:)=A(i,:)/piv
   do j=1,n
     if (j==i) cycle
     A(j,:)=A(j,:)-A(j,i)*A(i,:)
   enddo
 enddo
 M=A(:,n+1:2*n)
 ok=.true.
end subroutine NR_small_inverse
