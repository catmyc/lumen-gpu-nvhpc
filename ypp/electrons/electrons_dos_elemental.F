! 
! License-Identifier: GPL
!
! Copyright (C) 2018 The Yambo Team
!
! Authors (see AUTHORS file for details): AM DS
!
#include<y_memory.h>
!
subroutine electrons_dos_elemental(k,E,bands,el_dos,dos_E,spin_fac,pdos_fac, & 
& USE_the_DbGd,QUIET,FORCE_occ)
 !
 use com,            ONLY:msg
 use pars,           ONLY:SP,rZERO
 use electrons,      ONLY:levels,n_spin
 use smearing,       ONLY:smear_r
 use functions,      ONLY:Lorentzian_func,Gaussian_func,Fermi_fnc_derivative
 use R_lattice,      ONLY:bz_samp,k_map 
 use YPPm,           ONLY:DOS_broadening,DOS_E_steps,BrdType
 use interfaces,     ONLY:el_density_of_states
 use LIVE_t,         ONLY:live_timing
 use parallel_m,     ONLY:PP_indexes,myid,PP_indexes_reset
 use parallel_int,   ONLY:PP_redux_wait,PARALLEL_index 
 use IO_int,         ONLY:IO_and_Messaging_switch
 use parser_m,       ONLY:parser
 use stderr,         ONLY:STRING_match
 !
 use y_memory_alloc     
 !
 implicit none
 !
 type(bz_samp),     intent(in) :: k
 type(levels),      intent(in) :: E
 integer,           intent(in) :: bands(2)
 real(SP),          intent(in) :: dos_E(DOS_E_steps)
 real(SP),          intent(out):: el_dos(DOS_E_steps,n_spin)
 real(SP),pointer, optional, intent(in):: spin_fac(:,:,:)
 real(SP),pointer, optional, intent(in):: pdos_fac(:,:,:)
 logical, optional, intent(in) :: USE_the_DbGd,QUIET,FORCE_occ
 !
 ! Work Space
 ! 
 integer               :: i_E
 logical               :: LIVE_t_,USE_occ,l_spin,l_pdos
 type(PP_indexes)      :: px
 logical               :: l_adaptive_smear 
 real(SP), allocatable :: grad_denoms(:,:)
 !
 ! Use occupations?
 !==================
 !
 call parser('DOSUsesOcc',USE_occ)
 if (present(FORCE_occ)) USE_occ=FORCE_occ 
 !
 ! Broadening function
 ! ====================
 if(STRING_match(BrdType,"FermiDer")) then
   smear_r => Fermi_fnc_derivative
 elseif(STRING_match(BrdTYpe,"Lorentzian")) then
   smear_r => Lorentzian_func
 elseif(STRING_match(BrdTYpe,"Gaussian")) then
   smear_r => Gaussian_func
 else
  call error("Unknown error broadening function ")
 endif
 !
 l_adaptive_smear=.false.
 if(STRING_match(BrdType,"Adpative")) then
  if(n_spin/=1) then 
    call msg('s',"Adaptive smearing not implemented in polarized systems")
  else
    call msg('rs','Adaptive smearing ')
    l_adaptive_smear=.true.
    if(.not.allocated(k%k_table))       call k_build_up_BZ_tables(k)
    call k_map_nearest_by_dir(k,k_map) 
    !
    YAMBO_ALLOC(grad_denoms,(bands(1):bands(2),k%nibz))
    !
    call Build_grad_denominator(k,k_map,bands,E%E(bands(1):bands(2),:,1),grad_denoms)
  endif
 endif
 !
 ! Parallel setup and live_timing
 !================================
 !
 LIVE_t_=.TRUE.
 if (present(QUIET)) LIVE_t_=.not.QUIET
 !
 l_spin=.false.
 if (present(spin_fac)) l_spin=associated(spin_fac)
 !
 l_pdos=.false.
 if (present(pdos_fac)) l_pdos=associated(pdos_fac)
 !
 call PP_indexes_reset(px)
 call PARALLEL_index(px,(/DOS_E_steps/))
 !
 if (.not.LIVE_t_) call IO_and_Messaging_switch("-log")
 if (     LIVE_t_) call live_timing('DOS',px%n_of_elements(myid+1))
 !
 el_dos=rZERO
 !
 do i_E=1,DOS_E_steps
   !
   if (.not.px%element_1D(i_E)) cycle
   !
   if(l_adaptive_smear) then
   call el_density_of_states(k,E,dos_E(i_E),DOS_broadening,bands,el_dos(i_E,:),smear_r,  &             
&                              USE_W=.true.,USE_the_DbGd=USE_the_DbGd,USE_occupations=USE_occ,&
&                              WF_fac=spin_fac,PDOS_fac=pdos_fac,grad_denoms=grad_denoms) 
   else 
   call el_density_of_states(k,E,dos_E(i_E),DOS_broadening,bands,el_dos(i_E,:),smear_r,  &             
&                              USE_W=.true.,USE_the_DbGd=USE_the_DbGd,USE_occupations=USE_occ,&
&                              WF_fac=spin_fac,PDOS_fac=pdos_fac) 
   endif
   !
   if (LIVE_t_) call live_timing(steps=1)
   !
 enddo
 !
 if (LIVE_t_) call live_timing( )
 !
 call IO_and_Messaging_switch("+log")
 !
 call PP_redux_wait(el_dos)
 !
end subroutine
