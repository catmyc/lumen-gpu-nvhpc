!
! License-Identifier: GPL
!
! Copyright (C) 2016 The Yambo Team
!
! Authors (see AUTHORS file for details): MG CA
!
subroutine Apply_W_field(E_vec_pot,Wk,H_nl_sc)
 !
 ! H = H + E . W  (length gauge, W from the Berry phase, see Build_W_operator)
 ! Everything in double precision (mixed-precision real-time codes)
 !
 use pars,           ONLY:DP
 use hamiltonian,    ONLY:H_ref_bands,H_ref_bands_frozen
 !
 implicit none
 !
 complex(DP),  intent(in)      :: E_vec_pot(3)
 complex(DP),  intent(in)      :: Wk(3,H_ref_bands(1):H_ref_bands(2),H_ref_bands(1):H_ref_bands(2))
 complex(DP),  intent(inout)   :: H_nl_sc(H_ref_bands(1):H_ref_bands(2),H_ref_bands(1):H_ref_bands(2))
 !
 ! Work Space
 !
 integer :: i1,i2,id
 !
 !$omp parallel do default(shared), private(i1,i2,id)
 do i1=H_ref_bands(1),H_ref_bands(2)
   if ( H_ref_bands_frozen(i1)==1 ) cycle
   do i2=H_ref_bands(1),H_ref_bands(2)
     if ( H_ref_bands_frozen(i2)==1 ) cycle
     do id=1,3
       H_nl_sc(i1,i2)=H_nl_sc(i1,i2)+E_vec_pot(id)*Wk(id,i1,i2)
     enddo
   enddo
 enddo
 !$omp end parallel do
 !
end subroutine Apply_W_field
