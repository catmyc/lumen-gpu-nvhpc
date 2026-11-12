!
! License-Identifier: GPL
!
! Copyright (C) 2026 The Yambo Team
!
! Authors (see AUTHORS file for details): AM DS AF
!
subroutine K_block_tables(i_block,i_Tgrp_k,i_Tgrp_p,H_pos_start,mode_now)
 !
 ! Table of the transitions and energies of the kernel block i_block.
 !
 ! They are filled at the elements on the diagonal of the whole matrix
 ! (H_pos(1)==H_pos(2)), where H_pos defines the position inside the full bse matrix
 ! (or inside the R/C block). Elements already computed in a restarted run
 ! are not touched.
 !
 ! Used by K_kernel_default and by the batched evaluation of the kernel.
 !
 use BS,            ONLY:BS_blk,BS_T_grp,l_BSE_restart
 !
 implicit none
 !
 integer,      intent(in) :: i_block,i_Tgrp_k,i_Tgrp_p,H_pos_start(2)
 character(1), intent(in) :: mode_now
 !
 ! Work Space
 !
 integer :: i_Tk,i_Tp,i_p_bz,i_v_p,i_c_p,i_p_sp_pol_c,i_p_sp_pol_v
 !
 ! H_pos_start(1)+i_Tk == H_pos_start(2)+i_Tp
 !
 do i_Tp=1,BS_T_grp(i_Tgrp_p)%size
   !
   i_Tk=i_Tp+H_pos_start(2)-H_pos_start(1)
   if (i_Tk<1.or.i_Tk>BS_T_grp(i_Tgrp_k)%size) cycle
   !
   if (BS_blk(i_block)%done(i_Tk,i_Tp)=="t".and.l_BSE_restart) cycle
   !
   i_p_bz=BS_T_grp(i_Tgrp_p)%table(i_Tp,1)
   i_v_p =BS_T_grp(i_Tgrp_p)%table(i_Tp,2)
   i_c_p =BS_T_grp(i_Tgrp_p)%table(i_Tp,3)
   i_p_sp_pol_c=BS_T_grp(i_Tgrp_p)%table(i_Tp,4)
   i_p_sp_pol_v=BS_T_grp(i_Tgrp_p)%table(i_Tp,5)
   !
   BS_blk(i_block)%table(:,i_Tp)=BS_T_grp(i_Tgrp_p)%table(i_Tp,:)
   BS_blk(i_block)%E(i_Tp)      =BS_T_grp(i_Tgrp_p)%E(i_Tp,1)
   if (mode_now=="C") then
     ! Swap c and v
     BS_blk(i_block)%table(2,i_Tp)=BS_T_grp(i_Tgrp_p)%table(i_Tp,3)
     BS_blk(i_block)%table(3,i_Tp)=BS_T_grp(i_Tgrp_p)%table(i_Tp,2)
   endif
   !
   if (.not.mode_now=="C") BS_blk(i_block)%table(:,i_Tk)=(/i_p_bz,i_v_p,i_c_p,i_p_sp_pol_c,i_p_sp_pol_v/)
   if (     mode_now=="C") BS_blk(i_block)%table(:,i_Tk)=(/i_p_bz,i_c_p,i_v_p,i_p_sp_pol_c,i_p_sp_pol_v/)
   !
 enddo
 !
end subroutine K_block_tables
