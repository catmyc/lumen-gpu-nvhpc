!
! License-Identifier: GPL
!
! Copyright (C) 2016 The Yambo Team
!
! Authors (see AUTHORS file for details): AM CA DS
!
! headers
!
subroutine ELPH_databases_COPY_gkkp()
 !
 use pars,                ONLY:lchlen
 use IO_m,                ONLY:rm_file,cp_file,OP_RD_CL,NONE,DUMP
 use com,                 ONLY:msg,core_io_path,more_io_path,jobstr
 use stderr,              ONLY:intc
 use R_lattice,           ONLY:nqbz
 use IO_int,              ONLY:io_control
 use LIVE_t,              ONLY:live_timing
 use IO_int,              ONLY:io_control
 !
 implicit none
 !
 ! Work Space
 !
 character(lchlen)  :: filename,infile,outfile,in_path
 integer, external  :: io_ELPH
 integer            :: iq,ID_gkkp,io_err
 !
 ! Copy gkkp_expanded if presents
 !
 call section('=',"GKKP-databases")
 !
 call io_control(ACTION=OP_RD_CL,COM=NONE,MODE=DUMP,SEC=(/1/),ID=ID_gkkp)
 io_err=io_ELPH(ID_gkkp,'gkkp_expanded') 
 !
 if(io_err==0) then
   !      
    if (trim(jobstr)/='') then
      in_path =trim(jobstr)//"/"
   else
      in_path='SAVE/'
   endif
   !
   call live_timing('Copying gkkp files',nqbz+1)
   !
   do iq=0,nqbz
     !
     if(iq==0) then
       filename ='ndb.elph_gkkp_expanded'
     else
       filename ='ndb.elph_gkkp_expanded_fragment_'//trim(intc(iq))
     endif
     infile=trim(in_path)//trim(filename)
     !
     outfile="./"//trim(more_io_path)//"/SAVE/"//trim(filename)
     call cp_file(trim(infile),trim(outfile),io_err)
     if(io_err/=0) call error(' Error copying the gkkp_expanded files')
     !
     call live_timing(steps=1)
     !
   enddo
   !
   call live_timing()
   !
 else
   call msg('s','Electron-phonon DBs not present')
 endif
 !
end subroutine
