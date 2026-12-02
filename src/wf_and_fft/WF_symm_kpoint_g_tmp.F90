!
! License-Identifier: GPL
!
! Copyright (C) 2015 The Yambo Team
!
! Authors (see AUTHORS file for details): MG CA DS AF
!
! Modified 2026-12-02 by Yuncheng Mao (lumen-gpu-nvhpc fork): NVIDIA GPU build fixes, see BUILD-NOTES.md
!
! headers
!
#include<dev_defs.h>                                                    
!
!
subroutine WF_symm_kpoint_g_tmp(b_to_load,ik,i_sp_pol,isymm,ig0,WF,WF_k_out)
 !
 ! Subroutine needed by dipole overlaps
 !
 use pars,          ONLY:SP,cZERO
 use electrons,     ONLY:n_spinor
 use wave_func,     ONLY:WAVEs,wf_nc_k,DEV_VAR(wf_igk)
 use wave_func,     ONLY:wf_igk
 use wave_func,     ONLY:wf_ng,wf_ng_overlaps
 use vec_operate,   ONLY:c2a
 use R_lattice,     ONLY:DEV_VAR(g_rot),DEV_VAR(g_phs),DEV_VAR(G_m_G),&
 &                       k_pt,rl_sop,g_vec
 use D_lattice,     ONLY:idt_index,DEV_VAR(spin_sop),sop_inv,dl_tra, &
 &                       dl_sop,S_contains_TR,nsym
#if defined _GPU
 use devxlib,       ONLY:devxlib_memcpy_d2d,devxlib_conjg_d
 use gpu_m,         ONLY:gpu_devsync
#endif
 !
 implicit none
 !
 integer,       intent(in) :: b_to_load(2)
 integer,       intent(in) :: ik,i_sp_pol,isymm,ig0
 type (WAVEs), target, intent(inout) :: WF
 complex(SP) DEV_ATTR, target, intent(out) :: WF_k_out(wf_ng_overlaps,n_spinor,b_to_load(1):b_to_load(2))
 !
 ! Work space
 !
 complex(SP)              DEV_ATTR :: WF_k_tmp(wf_ng_overlaps,n_spinor)
 complex(SP), pointer     DEV_ATTR :: WF_p(:,:)
 complex(SP), pointer     DEV_ATTR :: WF_p_out(:,:)
 complex(SP)              DEV_ATTR :: ssop_loc(n_spinor,n_spinor)
 integer                  DEV_ATTR :: wf_tab_loc(wf_ng,3)
 !
 real(SP)    :: krot(3),tr_sign
 complex(SP) :: gphase,kphase
 !
 integer :: ib,i_wf,isymm_m1
#if defined _GPU
 integer :: i_gpu_sync
#endif
 integer :: ic,ic_max,ig,igp,igr,igs,i_spinor
 !
 ! Host loop: read the host copy of wf_igk (in the CUDA build reading wf_igk_d element by element
 ! from the host meant one device-to-host transfer per element)
 ic_max=wf_nc_k(ik)
 do ic=1,wf_nc_k(ik)
   ig=wf_igk(ic,ik)
   if(ig<=wf_ng) cycle
   ic_max=ic-1
   exit
 enddo
 !
 if(isymm==idt_index.and.ig0==1) then
   WF_k_out=cZERO
   nullify(WF_p)
   nullify(WF_p_out)
   do ib=b_to_load(1),b_to_load(2)
     i_wf=WF%index(ib,ik,i_sp_pol)
     WF_p => DEV_VAR(WF%c)(:,:,i_wf)
     WF_p_out => WF_k_out(:,:,ib)
     !
     if (n_spinor==1) then
       !
       !DEV_ACC_DEBUG data present(WF_p_out,WF_p)
       !DEV_ACC parallel loop private(ig)
       !DEV_CUF kernel do(1) <<<*,*>>>
       !DEV_OMPGPU target map(present,alloc:WF_p_out,WF_p)
       !DEV_OMPGPU teams loop
       do ic=1,ic_max
         ig=DEV_VAR(wf_igk)(ic,ik)
         WF_p_out(ig,1)=WF_p(ig,1)
       enddo
       !DEV_OMPGPU end target
       !DEV_ACC_DEBUG end data
       !
     else
       !
       !DEV_ACC_DEBUG data present(WF_p_out,WF_p)
       !DEV_ACC parallel loop private(ig)
       !DEV_CUF kernel do(1) <<<*,*>>>
       !DEV_OMPGPU target map(present,alloc:WF_p_out,WF_p)
       !DEV_OMPGPU teams loop
       do ic=1,ic_max
         ig=DEV_VAR(wf_igk)(ic,ik)
         WF_p_out(ig,1)=WF_p(ig,1)
         WF_p_out(ig,2)=WF_p(ig,2)
       enddo
       !DEV_OMPGPU end target
       !DEV_ACC_DEBUG end data
       !
     endif
     !
     nullify(WF_p)
     nullify(WF_p_out)
   enddo
   return
 endif
 !
 isymm_m1=sop_inv(isymm)
 !  
 !krot=k_pt(ik,:)
 !call c2a(v_in=krot,mode='ki2c')
 !krot=matmul(dl_sop(:,:,isymm),krot)
 krot=matmul(rl_sop(:,:,isymm),k_pt(ik,:))
 call c2a(v_in=krot,mode='ki2c')
 !
 ! Phase of the exact rotated function psi(g^-1 r), with g: r -> R r - t.
 ! Each plane wave at K=R(k+G) gets exp(i t.K). For TR-derived syms the phase is applied
 ! before the complex conjugation, where K is opposite to the true rotation of k+G.
 !
 tr_sign=1._SP
 if (S_contains_TR(isymm)) tr_sign=-1._SP
 kphase=cmplx(cos(tr_sign*dot_product(dl_tra(:,isymm),krot)),sin(tr_sign*dot_product(dl_tra(:,isymm),krot)))
 !
 if (n_spinor==2) ssop_loc=DEV_VAR(spin_sop)(:,:,isymm)
 !
 ! Table of the rotated G-vectors, built on the device (in the CUDA build this was a host loop with a
 ! host<->device transfer for every element of wf_igk_d, g_rot_d, G_m_G_d and wf_tab_loc)
 !DEV_CUF kernel do(1) <<<*,*>>>
 do ic=1,ic_max
   ig=DEV_VAR(wf_igk)(ic,ik)
   igr=DEV_VAR(g_rot)(ig,isymm)
   wf_tab_loc(ic,1)=ig
   wf_tab_loc(ic,2)=igr
   wf_tab_loc(ic,3)=DEV_VAR(G_m_G)(igr,ig0)
 enddo
 !
 nullify(WF_p)
 nullify(WF_p_out)
 !
 do ib=b_to_load(1),b_to_load(2)
   !
   WF_k_tmp=cZERO
   !
   i_wf=WF%index(ib,ik,i_sp_pol)
   WF_p => DEV_VAR(WF%c)(:,:,i_wf)
   WF_p_out => WF_k_out(:,:,ib)
   !
   if (n_spinor==1) then
     !
     !DEV_ACC_DEBUG data present(WF_k_tmp,g_rot,WF_p)
     !DEV_ACC parallel loop private(ig,igr,igs)
     !DEV_CUF kernel do(1) <<<*,*>>>
     !DEV_OMPGPU target map(present,alloc:WF_k_tmp,g_rot,WF_p)
     !DEV_OMPGPU teams loop
     do ic=1,ic_max
       ig =wf_tab_loc(ic,1)
       igr=wf_tab_loc(ic,2)
       igs=wf_tab_loc(ic,3)
       gphase=cmplx(cos(tr_sign*DEV_VAR(g_phs)(igr,isymm)),-sin(tr_sign*DEV_VAR(g_phs)(igr,isymm)))
       WF_k_tmp(igs,1)=WF_p(ig,1)*gphase*kphase
     enddo
     !DEV_OMPGPU end target
     !DEV_ACC_DEBUG end data
     !
   else
     !
     !DEV_ACC_DEBUG data present(WF_k_tmp,g_rot,WF_p)
     !DEV_ACC parallel loop private(ig,igs)
     !DEV_CUF kernel do(1) <<<*,*>>>
     !DEV_OMPGPU target map(present,alloc:WF_k_tmp,g_rot,WF_p)
     !DEV_OMPGPU teams loop
     do ic=1,ic_max
       ig =wf_tab_loc(ic,1)
       igr=wf_tab_loc(ic,2)
       igs=wf_tab_loc(ic,3)
       gphase=cmplx(cos(tr_sign*DEV_VAR(g_phs)(igr,isymm)),-sin(tr_sign*DEV_VAR(g_phs)(igr,isymm)))
       WF_k_tmp(igs,1)=ssop_loc(1,1)*WF_p(ig,1)+ssop_loc(1,2)*WF_p(ig,2)
       WF_k_tmp(igs,2)=ssop_loc(2,1)*WF_p(ig,1)+ssop_loc(2,2)*WF_p(ig,2)
       WF_k_tmp(igs,:)=WF_k_tmp(igs,:)*gphase*kphase
     enddo
     !DEV_OMPGPU end target
     !DEV_ACC_DEBUG end data
   endif
   !
   ! take care of time reversal if needed
#if defined _GPU
   if(S_contains_TR(isymm)) call devxlib_conjg_d(WF_k_tmp)
   call devxlib_memcpy_d2d(WF_p_out,WF_k_tmp)
   !
   ! The copy can be asynchronous: wait for it before WF_k_tmp (a device array local to the
   ! routine) is zeroed for the next band, or released when the routine returns.
   i_gpu_sync=gpu_devsync()
#else
   if(S_contains_TR(isymm)) WF_k_tmp=conjg(WF_k_tmp)
   WF_p_out=WF_k_tmp
#endif
   !
   nullify(WF_p)
   nullify(WF_p_out)
   !
 enddo
 !
end subroutine WF_symm_kpoint_g_tmp
