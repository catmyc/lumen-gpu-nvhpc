#!/bin/bash
#
# License-Identifier: GPL
#
# Copyright (C) 2021 The Yambo Team
#
# Authors (see AUTHORS file for details): AM DS
#
#

define_ext_libs () {

ext_libs=""

llocal="-lqe_pseudo -lmath77 -lslatec"
lPLA="\$(lldiago) \$(lelpa) \$(lscalapack) \$(lblacs) \$(lmagma) \$(llapack) \$(lblas)"
lSL="\$(lslepc) \$(lpetsc)"
lIO="\$(liotk) \$(lnetcdff) \$(lnetcdf) \$(lhdf5)"
lextlibs="\$(llibxc) \$(lfft) \$(lfutile) \$(lyaml)  \$(ldevxlib) \$(llapack) \$(lblas) \$(lcudalib)"
#
case $1 in
  yambo*)
   ext_libs="$llocal $lSL $lPLA $lIO $lextlibs -lm"
    ;;
  a2y|c2y)
   ext_libs="$llocal $lPLA $lIO $lextlibs -lm"
    ;;
  p2y*)
   ext_libs="$llocal $lSL $lPLA $lIO $lextlibs -lm"
    ;;
  e2y)
   ext_libs="$llocal $lPLA $lIO $lextlibs -lm"
    ;;
  ypp*)
   ext_libs="$llocal $lSL $lPLA $lIO $lextlibs -lm"
    ;;
esac

echo "$ext_libs"

}


generate_makefile1a () {
#
# Makefile (I): variables
cat <<EOF > $1/Makefile
target  =$2
wdir    =$1

include ../config/defs
include ../config/setup

STDLOG         =../log/compile_$3.log

ext_libs=$4

EOF
}

generate_makefile1b () {
#
# Makefile (I): variables
cat <<EOF > $1/Makefile
target  =lib_Y_$2.a
wdir    =$1

include ../../config/defs
include ../../config/setup

STDLOG         =../../log/compile_$3.log

EOF
}

generate_makefile1c () {
#
# Makefile (I): variables
cat <<EOF > $1/Makefile
target  =lib_Y_$2.a
wdir    =$1

include ../config/defs
include ../config/setup

STDLOG         =../log/compile_$3.log

EOF
}


generate_makefile2 () {
#
# Makefile (II): OBJECTS list
cat $1/.objects >> $1/Makefile
#
# Makefile (III): common vars
cat <<EOF >> $1/Makefile
F77_NOOPT_SRC="xerbla.o slamch.o"
FC_LOCAL_SRC="sgfft.o"
FC_NOOPT_SRC="mod_parser_m.o mod_logo.o"
ifeq (\$(findstring _PGI,\$(compiler)),_PGI)
   FC_NOOPT_SRC="$FC_NOOPT_SRC bz_samp_indexes.o"
endif

precomp_flags  =\$(xcpp) -D_\$(os)
ifeq (\$(KEEPSRC),yes)
  rm_command     =
else
  rm_command     =@rm -f \$*\$(f90suffix)
endif
EOF
#
# Makefile (V): copy makefile
cat config/makefile/makefileref >> $1/Makefile
}



#folders_list = src yambo_ph yambo_sc yambo_rt yambo_nl ypp ypp_ph ypp_sc ypp_rt ypp_nl a2y p2y e2y c2y int_modules ham-libs include
folders_list="yambo yambo_ph yambo_sc yambo_rt yambo_nl ypp ypp_ph ypp_sc ypp_rt ypp_nl a2y p2y e2y c2y ham-libs"

for folder in $folders_list ; do
  target=$(basename $folder)
  if [ "$folder" != "ham-libs" ]; then
    lib=$(basename $folder)
    ext_libs="$(define_ext_libs $lib)"
    echo "generating makefile for $lib"
    generate_makefile1a $folder $lib $target "$ext_libs"
    generate_makefile2 $folder $lib $target
  fi
  for dir in $folder/*/ ; do
    if test -d $dir; then
      lib=$(basename $dir)
      echo "generating makefile for $lib"
      generate_makefile1b $dir $lib $target
      generate_makefile2  $dir $lib $target
    fi
  done
done

folder=int_modules
lib=$(basename $folder)
echo "generating makefile for $lib"
generate_makefile1c $folder $lib $target
generate_makefile2 $folder $lib $target
