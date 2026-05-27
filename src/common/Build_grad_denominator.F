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
 ! Work space
 !
 real(SP) :: grad_tmp(bands(1):bands(2))
 integer  :: ik_minus,idx(3),ik_plus
 integer, parameter :: istep = 1
 !
 do ik=1,k%nibz
   do id_red = 1, 3
     grad_tmp=rZERO
     if (k_map%max_kdir(id_red) == 1) cycle
       !
       ! k - Δq
       idx = k_map%k_map_inv(iq_bz, :)
       idx(id_red) = idx(id_red) - istep
       idx = k_periodic_idx(idx, q_map)
       ik_minus = k_map%k_map_dir(idx(1), idx(2), idx(3))
       ik_ibz   =  k%sstar(ik_minus,1)
       grad_tmp = - denoms(:,ik_ibz)
       !
       ! q + Δq
       idx = k_map%k_map_inv(iq_bz, :)
       idx(id_red) = idx(id_red) + istep
       idx = k_periodic_idx(idx, k_map)
       ik_plus = k_map%k_map_dir(idx(1), idx(2), idx(3))
       ik_ibz   =  k%sstar(ik_minus,1)
       !
       grad_tmp = grad_tmp + denoms(:,ik_ibz)
       delta_q = 1.0_SP / k_map%max_kdir(id_red)
       !
       grad_denoms(:,ik)=gran_denoms(:,ik)+(grad_tmp(:)/delta_q)**2
       !
   end do
   grad_denoms(:,ik)=sqrt(grad_demons(:,ik))
 end do
   
end subroutine
