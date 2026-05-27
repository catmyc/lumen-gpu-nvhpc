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
 use pars,           ONLY:SP,rZERO
 use R_lattice,      ONLY:bz_samp,bz_map      
 use electrons,      ONLY:levels
 use D_lattice,      ONLY:a
 use vec_operate,    ONLY:k_periodic_idx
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
 real(SP) :: grad_tmp(bands(1):bands(2)),delta_q,grad_cart(bands(1):bands(2),3)
 integer  :: ik_minus,idx(3),ik_plus,ikp_ibz,ikm_ibz,ik_bz,id_red,ik,id,ib
 integer, parameter :: istep = 1
 !
 grad_denoms=rZERO
 !
 do ik=1,k%nibz
   !
   ik_bz=k%k_table(ik,1)
   grad_cart=rZERO
   !
   do id_red = 1, 3
     grad_tmp=rZERO
     if (k_map%max_kdir(id_red) == 1) cycle
       !
       ! k - Δq
       idx = k_map%k_map_inv(ik_bz, :)
       idx(id_red) = idx(id_red) - istep*k_map%step
       idx = k_periodic_idx(idx, k_map)
       ik_minus = k_map%k_map_dir(idx(1), idx(2), idx(3))
       ikm_ibz   =  k%sstar(ik_minus,1)
       grad_tmp = - denoms(:,ikm_ibz)
       !
       ! q + Δq
       idx = k_map%k_map_inv(ik_bz, :)
       idx(id_red) = idx(id_red) + istep*k_map%step
       idx = k_periodic_idx(idx, k_map)
       ik_plus = k_map%k_map_dir(idx(1), idx(2), idx(3))
       ikp_ibz   =  k%sstar(ik_plus,1)
       !
       delta_q = real(k_map%step,SP)/real(k_map%max_kdir(id_red),SP)
       grad_tmp = (grad_tmp + denoms(:,ikp_ibz))/delta_q
       !
       ! Transform in cartesian coordinates
       !
       do id=1,3
         grad_cart(:,id)=grad_cart(:,id)+grad_tmp(:)*a(id_red,id)
       enddo
       !
   end do
   grad_denoms(:,ik)=sqrt(grad_cart(:,1)**2+grad_cart(:,2)**2+grad_cart(:,3)**2)
   write(100,*) grad_denoms(:,ik)
 end do
 !
 do ik=1,k%nibz
 do ib=bands(1),bands(2)
   if(grad_denoms(ib,ik)<1._SP) grad_denoms(ib,ik)=1._SP
   if(grad_denoms(ib,ik)>4._SP) grad_denoms(ib,ik)=4._SP
 enddo
 enddo
 !  
end subroutine
