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
lPLA="\$(lldiago) \$(lelpa) \$(lchase) \$(lscalapack) \$(lmagma) \$(llapack) \$(lblas)"
lSL="\$(lslepc) \$(lpetsc)"
lIO="\$(liotk) \$(lnetcdff) \$(lnetcdf) \$(lhdf5)"
lextlibs="\$(llibxc) \$(lfft) \$(lfutile) \$(lyaml)  \$(ldevxlib) \$(llapack) \$(lblas) \$(lcudalib)"
#
case $1 in
  src|elph|scf|tdrho|tdberry|floquet)
   ext_libs="$llocal $lSL $lPLA $lIO $lextlibs -lm"
    ;;
  abinit2lumen|c2y)
   ext_libs="$llocal $lPLA $lIO $lextlibs -lm"
    ;;
  pw2lumen)
   ext_libs="$llocal $lSL $lPLA $lIO $lextlibs -lm"
    ;;
  e2y)
   ext_libs="$llocal $lPLA $lIO $lextlibs -lm"
    ;;
  lumen_pp|*_pp)
   ext_libs="$llocal $lSL $lPLA $lIO $lextlibs -lm"
    ;;
esac

echo "$ext_libs"

}

define_precomp_flags () {

precomp_flags="\$(xcpp) -D_\$(os)"
if [ "$1" == "pw2lumen" ]; then
  precomp_flags="\$(xcpp) \$(p2ycpp) -D_\$(os)"
fi
if [ "$1" == "abinit2lumen" ]; then
  precomp_flags="\$(xcpp) \$(a2ycpp) -D_\$(os)"
fi
echo "$precomp_flags"
}


# executable name of a project folder (elph -> elph.x, src -> lumen.x, ...)
exe_name () {
  case $1 in
    src) echo "lumen.x" ;;
    e2y|c2y) echo "$1" ;;
    *) echo "$1.x" ;;
  esac
}

# name used for the compilation log: executable without .x
log_name () {
  case $1 in
    src) echo "lumen" ;;
    *) echo "$1" ;;
  esac
}

generate_makefile1_exe () {
#
# Makefile (I): variables
cat <<EOF > $1/Makefile
#
# Warning: this makefile is generated via the script sbin/developer_tools/generate_makefiles.sh
# Any dire change in the file will be lost.
# Please edit the generation script or the reference file config/makefileref
#
target  =$2
wdir    =$1

include ../config/defs
include ../config/setup

STDLOG         =../log/compile_$3.log

ext_libs=$4
ifeq (\$(do_intla),yes)
  ext_libs="intla \$(ext_libs)"
endif

EOF
}

generate_makefile1_yambo () {
#
# Makefile (I): variables
cat <<EOF > $1/Makefile
#
# Warning: this makefile is generated via the script sbin/developer_tools/generate_makefiles.sh
# Any dire change in the file will be lost.
# Please edit the generation script or the reference file config/makefileref
#
target  =lib_L_$2.a
wdir    =$1

include ../../config/defs
include ../../config/setup

STDLOG         =../../log/compile_$3.log

EOF
}

generate_makefile1_ypp () {
#
# Makefile (I): variables
cat <<EOF > $1/Makefile
#
# Warning: this makefile is generated via the script sbin/developer_tools/generate_makefiles.sh
# Any dire change in the file will be lost.
# Please edit the generation script or the reference file config/makefileref
#
target  =lib_LPP_$2.a
wdir    =$1

include ../../config/defs
include ../../config/setup

STDLOG         =../../log/compile_$3.log

EOF
}

generate_makefile1_int () {
#
# Makefile (I): variables
cat <<EOF > $1/Makefile
#
# Warning: this makefile is generated via the script sbin/developer_tools/generate_makefiles.sh
# Any dire change in the file will be lost.
# Please edit the generation script or the reference file config/makefileref
#
target  =lib_L_$2.a
wdir    =$1

include ../config/defs
include ../config/setup

STDLOG         =../log/compile_$3.log

EOF
}


generate_makefile1_lib () {
#
# Makefile (I): variables
#
# Warning: this makefile is generated via the script sbin/developer_tools/generate_makefiles.sh
# Any dire change in the file will be lost.
# Please edit the generation script or the reference file config/makefileref
#
cat <<EOF > $1/Makefile
target  =lib$2.a
wdir    =$1

include ../../config/defs
include ../../config/setup

STDLOG         =../../log/compile_$2.log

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

precomp_flags  =$2
EOF
#
# Makefile (V): copy makefile
cat config/makefileref >> $1/Makefile
}


folders_list="src elph scf tdrho tdberry floquet"

for folder in $folders_list ; do
  name=$(basename $folder)
  target=$(log_name $name)
  lib=$name
  ext_libs="$(define_ext_libs $name)"
  precomp_flags="$(define_precomp_flags $name)"
  echo "generating makefile for $name"
  generate_makefile1_exe $folder $(exe_name $name) $target "$ext_libs"
  generate_makefile2 $folder "$precomp_flags"
  for dir in $folder/* ; do
    if test -d $dir; then
      lib=$(basename $dir)
      echo "generating makefile for $lib"
      generate_makefile1_yambo $dir $lib $target
      generate_makefile2  $dir "$precomp_flags"
    fi
  done
done


folders_list="lumen_pp elph_pp scf_pp tdrho_pp tdberry_pp floquet_pp"

for folder in $folders_list ; do
  target=$(basename $folder)
  lib=$(basename $folder)
  ext_libs="$(define_ext_libs $lib)"
  precomp_flags="$(define_precomp_flags $lib)"
  echo "generating makefile for $lib"
  generate_makefile1_exe $folder $(exe_name $lib) $target "$ext_libs"
  generate_makefile2 $folder "$precomp_flags"
  for dir in $folder/* ; do
    if test -d $dir; then
      lib=$(basename $dir)
      echo "generating makefile for $lib"
      generate_makefile1_ypp $dir $lib $target
      generate_makefile2  $dir "$precomp_flags"
    fi
  done
done

folders_list="abinit2lumen pw2lumen e2y c2y"

for folder in $folders_list ; do
  target=$(basename $folder)
  lib=$(basename $folder)
  ext_libs="$(define_ext_libs $lib)"
  precomp_flags="$(define_precomp_flags $lib)"
  echo "generating makefile for $lib"
  generate_makefile1_exe $folder $(exe_name $lib) $target "$ext_libs"
  generate_makefile2 $folder "$precomp_flags"
done


folder=hamiltonian_libs
target=$(basename $folder)
for dir in $folder/* ; do
  if test -d $dir; then
    lib=$(basename $dir)
    precomp_flags="$(define_precomp_flags $lib)"
    echo "generating makefile for $lib"
    generate_makefile1_yambo $dir $lib $target
    generate_makefile2  $dir "$precomp_flags"
  fi
done

folder=int_modules
target=$(basename $folder)
lib=$(basename $folder)
precomp_flags="$(define_precomp_flags $lib)"
echo "generating makefile for $lib"
generate_makefile1_int $folder $lib $target
generate_makefile2 $folder "$precomp_flags"

libs_list="lib/qe_pseudo lib/slatec lib/math77 lib/intla"

for folder in $libs_list ; do
  target=$(basename $folder)
  lib=$(basename $folder)
  ext_libs=""
  precomp_flags="$(define_precomp_flags $lib)"
  echo "generating makefile for $lib"
  generate_makefile1_lib $folder $target
  generate_makefile2 $folder "$precomp_flags"
done
