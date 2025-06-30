#!/bin/bash
#
# License-Identifier: GPL
#
# Copyright (C) 2021 The Yambo Team
#
# Authors (see AUTHORS file for details): AM DS
#
# Note: make sure there is no locale setting creating not needed differences.
#
LC_ALL=C
export LC_ALL
#
BASE=$PWD
#
ARGS=$@;
source ./sbin/compilation/helper.inc.sh
#
# OPTIONS
source ./sbin/compilation/options.sh
#
# Projects
source ./sbin/compilation/projects.sh
#
if [ "$global" == "yes" ]  ; then
 source ./sbin/compilation/global_conf_check.sh
 exit 0
fi
#
if [ "$target" == "$goal" ] ; then
 if [ ! -f bin/$goal ] ; then
  source ./sbin/compilation/stamp_remove.sh "exe"
 fi
fi
#
# IO(avoid)path
#
if [ "$IO_dir" == "io_serial"   ] ; then IO_no_dir="io_parallel"; fi
if [ "$IO_dir" == "io_parallel" ] ; then IO_no_dir="io_serial"; fi
#
# Check what has to be done
if [ "$setup_action" == "yes" ]  && [[ -f $compdir/config/stamps_and_lists/active_directories.list ]] ; then 
 dirs_to_check=`cat $compdir/config/stamps_and_lists/active_directories.list`
 for dir in $dirs_to_check
 do
  if [[ "$dir" == "./$cdir" ]]; then
   #
   # Global logicals
   #
   DIR_saved=""
   DIR_restored=""
   DIR_is_to_recompile=0
   source ./sbin/compilation/check_updated_sources.sh
   if [ "$DIR_is_to_recompile" == 1 ] ; then
     source ./sbin/compilation/stamp_remove.sh "goal"
     source ./sbin/compilation/stamp_remove.sh "target.a"
     source ./sbin/compilation/stamp_remove.sh "exe"
   fi
  fi
 done
 #
 # remove broken links
 #
 count_lib_files=`ls -1 lib/*.a 2>/dev/null | wc -l`
 if [ $count_lib_files -gt 0 ]; then
  for lib_file in lib/*.a ; do
   if [ ! -e $lib_file ]; then rm $lib_file ; fi
  done
 fi
fi
#
# Dependencies?
if [ "$dep" == "yes" ] ; then
 source ./sbin/compilation/dependencies.sh
 source ./sbin/compilation/configure_generated_files.sh
 exit 0
fi
#
# CHECK
if [ ! -f $cdir/$ofile ]; then 
 exit 0 
fi
#
# Pre-compiler flags
precomp_string=`echo $precomp_flags | sed "s/ /_/g" | sed "s/\-D_//g"`
#
# Libraries
source ./sbin/compilation/libraries.sh
#
#
# Makefile (I): variables
cat <<EOF > $cdir/Makefile
compdir =$compdir
srcdir  =$srcdir
target  =$target
wdir    =$cdir
EOF
#
# Makefile (II): OBJECTS list
cp $cdir/.objects $cdir/objects.c
DTARG=`echo $target | sed "s/\.a//" | sed "s/\-//"`
$cpp $cppflags $precomp_flags -D_$DTARG $cdir/objects.c  >> $cdir/Makefile
rm -f $cdir/objects.c 
#
# Makefile (III): common vars
rm_command="@rm -f \$*\$(f90suffix)"
if [ "$KEEPSRC" == "yes" ]; then rm_command=" "; fi ;
#
# Makefile creation: (IV) special sources 
source ./sbin/compilation/special_sources.sh
#
cat <<EOF >> $cdir/Makefile
STDLOG         =$compdir/log/"compile_"$goal".log"
libs           =$libs
linclude       =$lf90include
lf90libinclude =$lf90libinclude
lf90include    =$lf90include
modinclude     =$INCLUDEDIR
mfiles         =find . -maxdepth 1 -name '*.mod'
precomp_mpi    =$precomp_mpi
precomp_flags  =$precomp_flags -D_\$(os)
rm_command     =$rm_command
F77_NOOPT_SRC  =$F77_NOOPT_SRC
FC_NOOPT_SRC   =$FC_NOOPT_SRC
FC_LOCAL_SRC   =$FC_LOCAL_SRC
EOF
#
# Makefile (V): copy makefile
cat config/mk/local/makefile >> $cdir/Makefile
