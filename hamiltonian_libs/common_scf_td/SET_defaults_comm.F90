!
! License-Identifier: GPL
!
! Copyright (C) 2006 The Yambo Team
!
! Authors (see AUTHORS file for details): DS
!
subroutine SET_defaults_comm()
 !
 use pars,           ONLY:SP
 use QP_m,           ONLY:QP_ng_Sc
 use collision_ext,  ONLY:COLLISIONS_naming,COLLISIONS_cutoff,COLLISIONS_CV_only, &
&                         COLLISIONS_load_SP,COLLISIONS_compr,COLL_bands_frozen_ch
 use hamiltonian,    ONLY:H_potential
 !
 implicit none
 !
 call COLLISIONS_naming( 0 , "all" )
 !
 ! COLLISIONS I/O
 !
 QP_ng_Sc=-1
#if defined _PAR_IO
 COLLISIONS_cutoff=0.0000_SP
#else
 COLLISIONS_cutoff=0.0005_SP
#endif
 !
 COLLISIONS_CV_only=.FALSE.
 COLLISIONS_load_SP=.FALSE.
 COLLISIONS_compr  =.FALSE.
 !
 COLL_bands_frozen_ch=""
 !
 H_potential="NONE"
 !
end subroutine
