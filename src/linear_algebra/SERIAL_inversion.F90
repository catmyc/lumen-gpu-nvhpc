!
! License-Identifier: GPL
!
! Copyright (C) 2006 The Yambo Team
!
! Authors (see AUTHORS file for details): AM
!
! headers
!
#include<y_memory.h>
!
subroutine SERIAL_inversion(n,M,det,eval_det)
 !
 use pars,           ONLY: SP,cONE
 use drivers,        ONLY: l_nl_optics,l_real_time
 use linear_algebra, ONLY: LINEAR_ALGEBRA_error,la_xgetrf,la_xgetri,&
&                          LINEAR_ALGEBRA_WS_reset,LALGEBRA_WS
 use timing_m,       ONLY: timing
 use y_memory_alloc
 !
 implicit none
 !
 integer           :: n
 complex(SP)       :: M(n,n),det
 logical           :: eval_det
 !
 !ws
 integer           :: i_loop 
 type(LALGEBRA_WS) :: WS
 !
 if(.not.(l_nl_optics.or.l_real_time)) then
   call timing('SERIAL_inversion',OPR='start')
   YAMBO_ALLOC(WS%v_int,(n))
 else
   allocate(WS%v_int(n))
 endif
 !
 call la_xgetrf(n,n,M,n,WS%v_int,WS%i_fail)
 !
 if(WS%i_fail/=0) call LINEAR_ALGEBRA_error('GETRF (SI)','WS%v_cmplxspace failed')
 !
 ! Evaluate determinant if required
 !
 det=cONE
 !
 if(eval_det) then
   do i_loop=1,n
     det=det*M(i_loop,i_loop)
     if(WS%v_int(i_loop).ne.i_loop) det=-det
   enddo
 endif
 !
 if(.not.(l_nl_optics.or.l_real_time)) then
   YAMBO_ALLOC(WS%v_cmplx,(1))
 else
   allocate(WS%v_cmplx(1))
 endif
 !
 call la_xgetri(n,M,n,WS%v_int,WS%v_cmplx,-1,WS%i_fail)
 !
 WS%dim=int(real(WS%v_cmplx(1)))
 if(.not.(l_nl_optics.or.l_real_time)) then
   YAMBO_FREE(WS%v_cmplx)
   YAMBO_ALLOC(WS%v_cmplx,(WS%dim))
 else
   deallocate(WS%v_cmplx)
   allocate(WS%v_cmplx(WS%dim))
 endif
 !
 call la_xgetri(n,M,n,WS%v_int,WS%v_cmplx,WS%dim,WS%i_fail)
 !
 if(WS%i_fail/=0) call LINEAR_ALGEBRA_error('GETRI (SI)','failed')
 !
 call LINEAR_ALGEBRA_WS_reset(WS)
 !
 if(.not.(l_nl_optics.or.l_real_time)) call timing('SERIAL_inversion',OPR='stop')
 !
end subroutine
!
!> Double-precision version of SERIAL_inversion, used by the
!> mixed-precision real-time codes (tdberry/floquet) also when the
!> rest of the code is compiled in single precision.
subroutine SERIAL_inversion_DP(n,M,det,eval_det)
 !
 use pars,           ONLY: DP,cONE_DP
 use linear_algebra, ONLY: LINEAR_ALGEBRA_error
 !
 implicit none
 !
 integer           :: n
 complex(DP)       :: M(n,n),det
 logical           :: eval_det
 !
 !ws
 integer                  :: i_loop,i_fail,lwork
 integer,     allocatable :: ipiv(:)
 complex(DP), allocatable :: work(:)
 complex(DP)              :: work_query(1)
 !
 allocate(ipiv(n))
 !
 call ZGETRF(n,n,M,n,ipiv,i_fail)
 if(i_fail/=0) call LINEAR_ALGEBRA_error('ZGETRF (SI_DP)','failed')
 !
 det=cONE_DP
 if(eval_det) then
   do i_loop=1,n
     det=det*M(i_loop,i_loop)
     if(ipiv(i_loop).ne.i_loop) det=-det
   enddo
 endif
 !
 call ZGETRI(n,M,n,ipiv,work_query,-1,i_fail)
 lwork=max(1,int(real(work_query(1))))
 allocate(work(lwork))
 call ZGETRI(n,M,n,ipiv,work,lwork,i_fail)
 if(i_fail/=0) call LINEAR_ALGEBRA_error('ZGETRI (SI_DP)','failed')
 !
 deallocate(ipiv,work)
 !
end subroutine SERIAL_inversion_DP
