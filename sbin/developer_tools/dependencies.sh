#!/bin/bash
#
# License-Identifier: GPL
#
# Copyright (C) 2016 The Yambo Team
#
# Authors (see AUTHORS file for details): AM DS
#
# dependencies.sh -- script that computes dependencies on Fortran 90 modules/projects
# modified from the moduledep.sh distributed with Quantum ESPRESSO and added the project part
#
# Directories to process
#========================
N=`grep -c ^processor /proc/cpuinfo`

BASE=$PWD
#echo $BASE
#exit 0

directories=" "

dot_files=`find . -name '.objects'`
for file in $dot_files
do
 if [[ "$file" == *"archive"* ]]; then continue ; fi
 dirname=`dirname $file`
 dirname=${dirname/.\//}
 #echo $dirname
 directories+=" $dirname"
done
#exit 0
#
Nd=`echo $directories | wc -w`
Nd=$((Nd-1))
#
idir=0
for CDIR in $directories
do
 echo -en "\t[SETUP] Modules detection [ "
 for ((i = 0 ; i <= $idir; i++)); do echo -n "#"; done
 for ((j = i ; j <= $Nd  ; j++)); do echo -n " "; done
 echo -n " ] $idir/$Nd " $'\r'
 ((i=i%N)); ((i++==0)) && wait
 idir=$((idir+1))
 source ./sbin/developer_tools/dependencies_element.sh  &
done
wait
echo
#
idir=0
for CDIR in $directories
do
 cd $CDIR
 echo -en "\t[SETUP] Modules dependencies [ "
 for ((i = 0 ; i <= $idir; i++)); do echo -n "#"; done
 for ((j = i ; j <= $Nd  ; j++)); do echo -n " "; done
 echo -n " ] $idir/$Nd " $'\r'
 idir=$((idir+1))
 if [ ! -e modulesdep.list ]; then
  cd $BASE
  continue 
 fi
 rm -f local_modules.dep   # start from scratch (not to append to a previous run)
 # Modules. Step II: create a local list of modules dependencies 
 #===============================================================
 # replace module names with file names
 # by applying the file of substitution patterns just created
 sed -f $BASE/config/stamps_and_lists/modules.rules modulesdep.list |
 awk '{if ($1 != $3) print}' |         # remove self dependencies
 sort  | uniq |                        # remove duplicates
 sed 's/@.*@//' >> $BASE/config/stamps_and_lists/global_modules_dep.list
 if test `cat modules.rules | wc -l` -gt 0; then
  sed -f modules.rules modulesdep.list |
  sed -f modules.rules modulesdep.list |
  awk '{if ($1 != $3) print}' |         # remove self dependencies
  sort  | uniq |                        # remove duplicates
  sed 's/@.*@//' |                      # replace moldule name
  awk '{if (length($3) != 0) print}'  > local_modules.dep   # remove empty lines
 fi
 #
 # Modules. Step III: dependencies on the modules defined in other folders
 #=========================================================================
 # The objects depend on the .mod files (found in $(includedir) once the folder defining
 # the module has been compiled): a change of the interface of a module recompiles the
 # objects using it, whatever the folder. The .mod is considered only if it exists (realpath: a dangling link is ignored too)
 # (first compilation: the order of the folders guarantees it is created before)
 sed -n 's/^s\/@\(.*\)@\/.*$/\1/p' $BASE/config/stamps_and_lists/modules.rules | sort -u > modules.global
 touch modules.list
 awk '
  FILENAME=="modules.global" {g[$1]=1; next}
  FILENAME=="modules.list"   {l[$1]=1; next}
  { m=$3; gsub(/@/,"",m); if ((m in g) && !(m in l)) print $1 " : $(realpath $(includedir)/" m ".mod)" }
 ' modules.global modules.list modulesdep.list | sort | uniq > modules.external
 if [ -s modules.external ]; then cat modules.external >> local_modules.dep ; fi
 rm -f modules.global modules.external
 #
 # Here I remove files which are produced by the script, but are not to be used during the compilation
 rm modulesdep.list
 rm modules.rules
 rm modules.list
 #
 cd $BASE
done
echo

#
# Here I remove files which are produced by the script, but are not to be used during the compilation
#rm config/stamps_and_lists/global_modules_dep.list
#rm config/stamps_and_lists/modules.rules

