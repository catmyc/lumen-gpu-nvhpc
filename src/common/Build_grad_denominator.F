!
! License-Identifier: GPL
!
! Copyright (C) 2026 The Yambo Team
!
! Authors (see AUTHORS file for details): AC
!
! headers
!
#include<y_memory.h>
!
subroutine Build_grad_denominator(k,k_map,bands,denoms,grad_denoms)
 !
 ! Build gradients of the denominators to be used in adpative smearing
 ! see PRB 75, 195121 (2007)
 ! 
 use pars,           ONLY:SP
 use R_lattice,      ONLY:bz_samp,bz_map      
 !      
 implicit none
 !
 type(bz_samp), intent(in)    :: k
 type(bz_map),  intent(in)    :: k_map
 integer,       intent(in)    :: bands(2)
 real(SP),      intent(in)    :: denoms(bands(1):bands(2),k%nibz)
 real(SP),      intent(out)   :: grad_denoms(bands(1):bands(2),k%nibz)
 !
end subroutine
