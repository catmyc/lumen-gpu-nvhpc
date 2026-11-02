!
! License-Identifier: GPL
!
! Copyright (C) 2006 The Yambo Team
!
! Authors (see AUTHORS file for details): CR AF DS
!
! headers
!
#include<y_memory.h>
!
! Parallel pseudo-Hermitian ChASE. Returns right eigenvectors only,
! row-distributed (mycol==0). Left vectors L=S R are built by the subroutine.
!
subroutine PARALLEL_PSEUDOHERM_chase(Mat, V_left, V_right, N, E, neig)
 !
 use pars,           ONLY:SP,rZERO,cZERO
 use parallel_int,   ONLY:PP_redux_wait
 use SLK_m,          ONLY:SLK_POOL,SLK_ORTHO
 use linear_algebra, ONLY:LINEAR_ALGEBRA_error,LINEAR_ALGEBRA_WS_reset,LALGEBRA_WS
 use BS_solvers,     ONLY:BSS_slepc_tol
 use matrix,         ONLY:PAR_matrix
 use timing_m,       ONLY:timing
 use chase_diag
 use y_memory_alloc
 !
 implicit none
 !
 integer,          intent(in)   :: N,neig
 type(PAR_matrix), intent(in)   :: Mat
 complex(SP),      intent(out)  :: V_left(N,neig)
 complex(SP),      intent(out)  :: V_right(N,neig)
 real(SP),         intent(out)  :: E(neig)

 integer   :: nr,nbr,nbc,nprow,npcol,myrow,mycol,ncols,nrows,rows(2),cols(2)
 integer   :: nex, ierr, deg, nmax, nelem, nleftA, nleftB, nleftC
 integer   :: comm
 character :: mode, opt, qr, grid_major
 complex(SP), allocatable :: Vtemp(:,:)
 real(SP),    allocatable :: Etemp(:)
 !
 integer :: myrank_intra, myrank_inter, intra_size, inter_size,&
&           myrank_slk_ortho_comm, slk_ortho_comm_size

 V_left=cZERO
 V_right=cZERO 
 E=rZERO
 if (SLK_ORTHO%coordinate(1)==-1) return

 call timing('PARALLEL_PSEUDOHERM_chase',OPR='start')
 !
 ! AF: Warning if neig too large (eg > 25-30% of n)
 ! AF: neig is here assumed to be the number of positive eigs
 !
#ifdef _DOUBLE
 deg = 20
#else
 deg = 10
#endif
 mode = 'R'
 opt = 'S'
 qr = 'C'
 grid_major = 'R'
 !
 nprow = SLK_ORTHO%grid(1)
 npcol = SLK_ORTHO%grid(2)
 myrow = SLK_ORTHO%coordinate(1)
 mycol = SLK_ORTHO%coordinate(2)
 nbr   = Mat%BLCnrows
 nbc   = Mat%BLCncols
 nrows = Mat%nrows
 ncols = Mat%ncols
 rows  = Mat%rows
 cols  = Mat%cols
 comm  = SLK_ORTHO%COMM
 nex   = min(100,neig)
 !
 ! The pseudo-Hermitian solver works on the +/- pairs: ChASE needs 2*(nev+nex) columns/values
 YAMBO_ALLOC(Vtemp,(nrows,2*(neig+nex)))
 YAMBO_ALLOC(Etemp,(2*(neig+nex)))
 !
 Vtemp = cZERO
 Etemp = rZERO
 ! 
 !call mpi_comm_rank(comm,myrank_slk_ortho_comm,ierr)
 !call mpi_comm_size(comm,slk_ortho_comm_size  ,ierr)
 !call mpi_barrier(comm,ierr)
 !
 call timing('ChASE init',OPR='start')
#if defined _DOUBLE
 call pzchase_init_pseudo( N, neig, nex, nrows, ncols, Mat%blc(:,:,1), nbr, &
 &                  Vtemp, Etemp, nprow, npcol, grid_major, comm, init=ierr)
#else
 call pcchase_init_pseudo( N, neig, nex, nrows, ncols, Mat%blc(:,:,1), nbr, &
 &                  Vtemp, Etemp, nprow, npcol, grid_major, comm, init=ierr)
#endif
 call timing('ChASE init',OPR='stop')
 !
 if (ierr/=1) call warning("ChASE did not init properly")

#if defined _DOUBLE
 call pzchase(deg,BSS_slepc_tol,mode,opt,qr)
#else
 call pcchase(deg,BSS_slepc_tol,mode,opt,qr)
#endif
 !
#if defined _DOUBLE
 call pzchase_finalize(ierr)
#else
 call pcchase_finalize(ierr)
#endif
 !
 if (ierr/=0) call warning("ChASE did not finalize properly")
 !
 call timing('ChASE Reorganize',OPR='start')
 !
 E(1:neig) = Etemp(1:neig)
 !
 ! Left eigenvectors: L = S R with S=diag(I,-I) for BSE pseudo-Hermitian.
 ! If R=(X,Y), then L=(X,-Y). Must copy the upper half as well.
 !
 !if (mycol==0 .and. nrows>0) V_blc(rows(1):rows(2),1:neig) = Vtemp(1:nrows,1:neig)
 if (neig >= cols(1)) then
   nmax=min(neig,cols(2))
   !nelem=nmax-cols(1)+1
   V_right(rows(1):rows(2),cols(1):nmax) = Vtemp(:nrows,cols(1):nmax)
   V_left( rows(1):rows(2),cols(1):nmax) = Vtemp(:nrows,cols(1):nmax)
   !
   ! Rows of the lower half (global index > N/2) change sign. nleftA is the first
   ! local row in the lower half (it can be before, inside or after the local rows)
   nleftA=max(1,N/2-rows(1)+2)
   if (nleftA<=nrows) V_left(rows(1)+nleftA-1:rows(2),cols(1):nmax) = -Vtemp(nleftA:nrows,cols(1):nmax)
   !
 endif
 ! 
 call timing('ChASE Reorganize',OPR='stop')
 !
 YAMBO_FREE(Etemp)
 YAMBO_FREE(Vtemp)
 !
 call timing('PARALLEL_PSEUDOHERM_chase',OPR='stop')
 !
end subroutine PARALLEL_PSEUDOHERM_chase
