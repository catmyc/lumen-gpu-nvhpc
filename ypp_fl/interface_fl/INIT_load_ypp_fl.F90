!
! License-Identifier: GPL
!
! Copyright (C) 2015 The Yambo Team
!
! Authors (see AUTHORS file for details): AM
!
subroutine INIT_ypp_load_fl(defs)
 !
 use it_tools,      ONLY:it
 use it_m,          ONLY:initdefs,V_nl_optics
 use YPP_real_time, ONLY:FL_freq_indx
 !
 implicit none
 !
 type(initdefs) :: defs
 !
 ! RunLevels...
 !==============
 !
 call INIT_ypp_load_nl(defs)
 !
 ! FL Post-Processing
 !
 call it(defs,'FreqIndx','Index for the frequency',FL_freq_indx)
 !
end subroutine
