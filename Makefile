#
# License-Identifier: GPL
#
# Copyright (C) 2006 The Yambo Team
#
# Authors (see AUTHORS file for details): AM DS
#
ifeq ($(wildcard config/defs),config/defs)
 include config/defs
else ifeq ($(MAKECMDGOALS), download)
else ifeq ($(MAKECMDGOALS), veryclean)
else ifeq ($(MAKECMDGOALS), check-files)
else ifeq ($(MAKECMDGOALS), check-packages)
else
 include config/mk/no_configure_help.mk
endif
#
MAKEFLAGS = --no-print-directory

#
# Targets
#
ifeq ($(do_p2y),yes)
  p2y   = p2y
endif
ifeq ($(do_e2y),yes)
  e2y   = e2y
endif
INTERFCS = a2y $(p2y) $(e2y)
CORE     = yambo ypp $(INTERFCS)
UTILS    = help changelog dependencies ham-libs
CLEANS   = clean distclean clean_all gitclean
PH_PROJ  = yambo_ph ypp_ph 
SC_PROJ  = yambo_sc ypp_sc
RT_PROJ  = yambo_rt ypp_rt
NL_PROJ  = yambo_nl ypp_nl
MAIN     = $(CORE) $(PH_PROJ) $(SC_PROJ) $(RT_PROJ) $(NL_PROJ)
ALL      = $(CORE) $(PH_PROJ) $(SC_PROJ) $(RT_PROJ) $(NL_PROJ)
BROKEN   =
SCRIPTS  = ydb.pl
EXE      = $(CORE) $(PH_PROJ) $(SC_PROJ) $(RT_PROJ) $(NL_PROJ) $(BROKEN) $(SCRIPTS)

#
# Libraries (ordered for compiling & linking)
#
include lib/archive/package.list
#
INT_LIBS      = qe_pseudo slatec math77
ifeq ($(do_intla),yes)
  INT_LIBS += intla
endif
ifeq ($(do_magma_fmodules),yes)
  INT_LIBS += magma_fmodules
endif

#
# Yambo folders 
#===============
#
BASIC_LIBS   = driver tools modules parser memory matrices allocations linear_algebra parallel communicate output common timing Yio io $(IO_MODE) \
               xc_functionals interface stop_and_restart wf_and_fft bz_ops coulomb
BASIC_LIBS_LD= driver tools memory allocations communicate modules matrices linear_algebra parallel Yio io $(IO_MODE) bz_ops parser output common timing \
               xc_functionals interface stop_and_restart wf_and_fft coulomb

MAIN_LIBS    = $(BASIC_LIBS) interpolate qp_control setup tddft dipoles pol_function qp acfdt bse
MAIN_LIBS_LD = $(BASIC_LIBS_LD) interpolate qp_control setup tddft dipoles pol_function qp acfdt bse

PJ_PHLIBS    = el-ph interface_ph qp_ph
PJ_PHLIBS_LD = $(MAIN_LIBS_LD) interface_ph el-ph qp_ph

HAM_LIBS    = hamiltonian common_sc_rt collisions
HAM_LIBS_LD = common_sc_rt hamiltonian common_sc_rt collisions

PJ_SCLIBS    = sc interface_sc
PJ_SCLIBS_LD = $(MAIN_LIBS_LD) $(HAM_LIBS_LD) interface_sc sc

PJ_RTLIBS   = real_time_control real_time_hamiltonian real_time_propagation \
              real_time_initialize interface_rt io_rt
PJ_RTLIBS_LD= $(MAIN_LIBS_LD) $(HAM_LIBS_LD) interface_rt \
                   real_time_control io_rt  \
                   real_time_hamiltonian real_time_propagation \
                   real_time_initialize

PJ_NLLIBS    = nloptics interface_nl collisions_nl
PJ_NLLIBS_LD = $(PJ_RTLIBS_LD) collisions_nl interface_nl nloptics

#
# Yambo folders needed by Interfaces
#=====================================
#
2Y_LIBS_LD    = $(MAIN_LIBS_LD) int_modules stop_and_restart bz_ops

#
# YPP folders 
#===============
#
YPP_BASIC_LIBS     = YPPmodules interface qp plotting k-points symmetries bits electrons dipoles
YPP_BASIC_LIBS_LD  = YPPmodules interface qp plotting k-points symmetries bits electrons dipoles 
YPP_LIBS           = $(YPP_BASIC_LIBS) excitons
YPP_LIBS_LD        = $(YPP_BASIC_LIBS_LD) excitons
YPPSC_LIBS         = sc interface_sc
YPPSC_LIBS_LD      = $(YPP_LIBS_LD) sc interface_sc
YPPPH_LIBS         = el-ph interface_ph
YPPPH_LIBS_LD      = $(YPP_LIBS_LD) el-ph interface_ph
YPPRT_LIBS         = real_time interface_rt
YPPRT_LIBS_LD      = $(YPP_LIBS_LD) real_time interface_rt
YPPNL_LIBS         = nloptics interface_nl
YPPNL_LIBS_LD      = $(YPPRT_LIBS_LD) nloptics interface_nl
#
# YAMBO sources needed by YPP
#
YPP_MAIN_LIBS_LD   = $(MAIN_LIBS_LD)
YPPSC_MAIN_LIBS_LD = $(PJ_SCLIBS_LD)
YPPPH_MAIN_LIBS_LD = $(PJ_PHLIBS_LD)
YPPRT_MAIN_LIBS_LD = $(PJ_RTLIBS_LD)
YPPNL_MAIN_LIBS_LD = $(PJ_NLLIBS_LD)


#.PHONY: interfaces ham-libs ypp_sc
.PHONY: ypp yambo a2y p2y c2y ham-libs

nothing: 
	@$(call yambo_help,"header")
help:           
	@$(call yambo_help,"$(what)")
changelog:
	./sbin/gitchangelog.py > ChangeLog
interfaces:
	@for target in $(INTERFCS) ; do $(MAKE) $(MAKEFLAGS) $$target; if test ! -f "$(bindir)/$$target"; then echo "$$target build failed"; exit 1;fi ; done
core:
	@for target in $(CORE)     ; do $(MAKE) $(MAKEFLAGS) $$target; if test ! -f "$(bindir)/$$target"; then echo "$$target build failed"; exit 1;fi ; done
ph-project:
	@for target in $(PH_PROJ)  ; do $(MAKE) $(MAKEFLAGS) $$target; if test ! -f "$(bindir)/$$target"; then echo "$$target build failed"; exit 1;fi ; done
sc-project:
	@for target in $(SC_PROJ)  ; do $(MAKE) $(MAKEFLAGS) $$target; if test ! -f "$(bindir)/$$target"; then echo "$$target build failed"; exit 1;fi ; done
mag-project: 
	@for target in $(MAG_PROJ) ; do $(MAKE) $(MAKEFLAGS) $$target; if test ! -f "$(bindir)/$$target"; then echo "$$target build failed"; exit 1;fi ; done
rt-project:
	@for target in $(RT_PROJ)  ; do $(MAKE) $(MAKEFLAGS) $$target; if test ! -f "$(bindir)/$$target"; then echo "$$target build failed"; exit 1;fi ; done
nl-project: 
	@for target in $(NL_PROJ)  ; do $(MAKE) $(MAKEFLAGS) $$target; if test ! -f "$(bindir)/$$target"; then echo "$$target build failed"; exit 1;fi ; done
main:
	@for target in $(MAIN)     ; do $(MAKE) $(MAKEFLAGS) $$target; if test ! -f "$(bindir)/$$target"; then echo "$$target build failed"; exit 1;fi ; done
all:
	@for target in $(ALL)      ; do $(MAKE) $(MAKEFLAGS) $$target; if test ! -f "$(bindir)/$$target"; then echo "$$target build failed"; exit 1;fi ; done
ext-libs:
	@for target in $(EXT_LIBS) ; do $(MAKE) $(MAKEFLAGS) $$target; done
int-libs:
	@for target in $(INT_LIBS) ; do $(MAKE) $(MAKEFLAGS) $$target; \
	if test ! -f "lib/lib$$target."*; then echo "$$target build failed"; exit 1; fi done
yambo-int-libs: 
	@for target in $(YAMBO_INT_LIBS) ; do $(MAKE) $(MAKEFLAGS) $$target; done
check-packages:
	@$(global_check)
#
#=====================
# DOUBLE PRECISION?
#=====================
#
# int-libs are compiled via an internal make call where MAKECMDGOALS is the lib itself.
#
STAMP_DBLE=
ifneq (,$(wildcard $(compdir)/config/stamps_and_lists/compilation_objects_in_DOUBLE_precision.stamp))
 STAMP_DBLE=-D_DOUBLE
endif
#
#==============
# COMPILATIONS
#==============
#
# External libraries download
#
download:  
	@LIB2DO="all"; $(get_external_libraries)
libxc-dl: 
	@LIB2DO="libxc"; $(get_external_libraries)
devxlib-dl: 
	@LIB2DO="devxlib"; $(get_external_libraries)
lapack-dl: 
	@LIB2DO="lapack"; $(get_external_libraries)
fftw-dl: 
	@LIB2DO="fftw"; $(get_external_libraries)
fftqe-dl: 
	@LIB2DO="fftqe"; $(get_external_libraries)
yaml-dl: 
	@LIB2DO="fftqe"; $(get_external_libraries)
futile-dl: 
	@LIB2DO="futile"; $(get_external_libraries)
iotk-dl: 
	@LIB2DO="iotk"; $(get_external_libraries)
hdf5-dl: 
	@LIB2DO="hdf5"; $(get_external_libraries)
netcdf-dl: 
	@LIB2DO="netcdf"; $(get_external_libraries)
netcdff-dl: 
	@LIB2DO="netcdff"; $(get_external_libraries)
etsf_io-dl: 
	@LIB2DO="etsf_io"; $(get_external_libraries)
blacs-dl: 
	@LIB2DO="blacs"; $(get_external_libraries)
scalapack-dl: 
	@LIB2DO="scalapack"; $(get_external_libraries)
elpa-dl: 
	@LIB2DO="elpa"; $(get_external_libraries)
magma-dl: 
	@LIB2DO="magma"; $(get_external_libraries)
petsc-dl: 
	@LIB2DO="petsc"; $(get_external_libraries)
slepc-dl: 
	@LIB2DO="slepc"; $(get_external_libraries)
ldiago-dl:
	@LIB2DO="ldiago"; $(get_external_libraries)

#
# External libraries compilation
#
# BLACS& SLK : Parallel compilation of blacs and scalapack fails
# DEVXLIB: Parallel compilation fails
# SLEPC&PETSC: The internal build system of petsc and slepc already compiles the two libraries in parallel.
#
# Thus for these libraries the instruction to build in parallel (@+if) is not used
#
libxc: 
	@+if test "$(do_libxc)" = yes ; then LIBS="libxc" ; BASE="lib" ; $(MAKE) $(MAKEFLAGS) libxc-dl; $(mk_external_lib); fi
lapack: 
	@+if test "$(do_lapack)" = yes ; then LIBS="lapack" ; BASE="lib" ; $(MAKE) $(MAKEFLAGS) lapack-dl; $(mk_external_lib); fi
devxlib: 
	@if test "$(do_devxlib)" = yes ; then LIBS="devxlib" ; BASE="lib" ; $(MAKE) $(MAKEFLAGS) devxlib-dl; $(mk_external_lib); fi
fftw: 
	@+if test "$(do_fftw)" = yes ; then LIBS="fftw" ; BASE="lib" ; $(MAKE) $(MAKEFLAGS) fftw-dl; $(mk_external_lib); fi
fftqe: 
	@+if test "$(do_fftqe)" = yes ; then LIBS="fftqe" ; BASE="lib"; $(MAKE) $(MAKEFLAGS) fftqe-dl; $(mk_external_lib); $(mk_lib); fi
yaml: 
	@+if test "$(do_yaml)" = yes ; then LIBS="yaml" ; BASE="lib"; $(MAKE) $(MAKEFLAGS) yaml-dl; $(mk_external_lib); fi
futile: 
	@+if test "$(do_futile)" = yes ; then LIBS="futile" ; BASE="lib"; $(MAKE) $(MAKEFLAGS) futile-dl ; $(mk_external_lib); fi
iotk: 
	@+if test "$(do_iotk)" = yes ; then LIBS="iotk" ; BASE="lib"; $(MAKE) $(MAKEFLAGS) iotk-dl; $(mk_external_lib); fi
hdf5: 
	@+if test "$(do_hdf5)" = yes ; then LIBS="hdf5" ; BASE="lib"; $(MAKE) $(MAKEFLAGS) hdf5-dl; $(mk_external_lib); fi
netcdf: hdf5
	@+if test "$(do_netcdf)" = yes ; then LIBS="netcdf"; BASE="lib"; $(MAKE) $(MAKEFLAGS) netcdf-dl ; $(mk_external_lib); fi
netcdff: netcdf
	@+if test "$(do_netcdf)" = yes ; then LIBS="netcdff" ; BASE="lib"; $(MAKE) $(MAKEFLAGS) netcdff-dl ; $(mk_external_lib); fi
etsf_io: 
	@+if test "$(do_etsf)" = yes ; then LIBS="etsf_io" ; BASE="lib"; $(MAKE) $(MAKEFLAGS) etsf_io-dl ; $(mk_external_lib); fi
blacs: scalapack
	@if test "$(do_blacs)" = yes ; then LIBS="blacs" ; BASE="lib"; $(MAKE) $(MAKEFLAGS) blacs-dl; $(mk_external_lib); fi
scalapack: lapack
	@if test "$(do_slk)" = yes ; then LIBS="scalapack" ; BASE="lib"; $(MAKE) $(MAKEFLAGS) scalapack-dl ; $(mk_external_lib); fi
elpa: scalapack blacs
	@if test "$(do_elpa)" = yes ; then LIBS="elpa" ; BASE="lib"; $(MAKE) $(MAKEFLAGS) elpa-dl ; $(mk_external_lib); fi
magma: lapack
	@if test "$(do_magma)" = yes ; then LIBS="magma" ; BASE="lib"; $(MAKE) $(MAKEFLAGS) magma-dl ; $(mk_external_lib); fi
petsc:
	@if test "$(do_petsc)" = yes ; then LIBS="petsc" ; BASE="lib"; $(MAKE) $(MAKEFLAGS) petsc-dl; $(mk_external_lib); fi
slepc: petsc
	@if test "$(do_slepc)" = yes ; then LIBS="slepc" ; BASE="lib"; $(MAKE) $(MAKEFLAGS) slepc-dl; $(mk_external_lib); fi
ldiago: scalapack blacs elpa
	@if test "$(do_ldiago)" = yes ; then LIBS="ldiago" ; BASE="lib"; $(MAKE) $(MAKEFLAGS) ldiago-dl; $(mk_external_lib); fi

#
# Internal libraries
#
qe_pseudo: 
	@+LIBS="qe_pseudo"; BASE="lib" ; ADF="$(STAMP_DBLE)"; LAB=""; $(todo_lib); $(mk_lib)
slatec: 
	@+LIBS="slatec";    BASE="lib" ; ADF="$(STAMP_DBLE)"; LAB=""; $(todo_lib); $(mk_lib)
math77: 
	@+LIBS="math77";    BASE="lib" ; ADF="$(STAMP_DBLE)"; LAB=""; $(todo_lib); $(mk_lib)
intla: 
	@+LIBS="intla" ;    BASE="lib" ; ADF="$(STAMP_DBLE)"; LAB=""; $(todo_lib); $(mk_lib)
magma_fmodules: 
	@+LIBS="magma_fmodules"; BASE="lib" ; ADF="$(STAMP_DBLE)"; LAB=""; $(todo_lib); $(mk_lib)

#
# Yambo libs 
#
Yio: ext-libs int-libs
	@+LIBS="$(YLIBIO)"; BASE="src"; ADF="-D_io_lib"; $(todo_lib); $(mk_lib)

#
# All libs 
libs: ext-libs int-libs

#
# Yambo 
#
yambo:
	@rm -f ${compdir}/log/compile_yambo.log
	@rm -f ${compdir}/config/stamps_and_lists/compilation_stop_yambo.stamp
	@touch ${compdir}/config/stamps_and_lists/compiling_yambo.stamp
	@$(MAKE) $(MAKEFLAGS) dependencies
	@$(MAKE) $(MAKEFLAGS) ext-libs
	@$(MAKE) $(MAKEFLAGS) int-libs
	@+LIBS="$(MAIN_LIBS)";LAB="_Y_";BASE="src";ADF="-D_yambo";$(todo_lib);$(mk_lib)
	@+X2DO="yambo";BASE=src;XLIBS="$(MAIN_LIBS_LD)";ADF="";$(todo_driver)
	@+X2DO="yambo";BASE=src;XLIBS="$(MAIN_LIBS_LD)";ADF="";$(mk_exe)

yambo_ph: yambo
	@rm -f ${compdir}/log/compile_yambo_ph.log
	@rm -f ${compdir}/config/stamps_and_lists/compilation_stop_yambo_ph.stamp
	@touch ${compdir}/config/stamps_and_lists/compiling_yambo_ph.stamp
	@+LIBS="$(PJ_PHLIBS)";LAB="_Y_";BASE="yambo_ph";ADF="-D_yambo";$(todo_lib);$(mk_lib)
	@+X2DO="yambo_ph";BASE=yambo_ph;XLIBS="$(PJ_PHLIBS_LD)";ADF="";$(todo_driver)
	@+X2DO="yambo_ph";BASE=yambo_ph;XLIBS="$(PJ_PHLIBS_LD)";ADF="";$(mk_exe)

ham-libs: yambo
	@rm -f ${compdir}/log/compile_ham-libs.log
	@rm -f ${compdir}/config/stamps_and_lists/compilation_stop_ham-libs.stamp
	@touch ${compdir}/config/stamps_and_lists/compiling_ham-libs.stamp
	@+LIBS="$(HAM_LIBS)";LAB="_Y_";BASE="ham-libs";ADF="-D_yambo";$(todo_lib);$(mk_lib)

yambo_sc: ham-libs
	@rm -f ${compdir}/log/compile_yambo_sc.log
	@rm -f ${compdir}/config/stamps_and_lists/compilation_stop_yambo_sc.stamp
	@touch ${compdir}/config/stamps_and_lists/compiling_yambo_sc.stamp
	@+LIBS="$(PJ_SCLIBS)";LAB="_Y_";BASE="yambo_sc";ADF="-D_yambo";$(todo_lib);$(mk_lib)
	@+X2DO="yambo_sc";BASE=yambo_sc;XLIBS="$(PJ_SCLIBS_LD)";ADF="";$(todo_driver)
	@+X2DO="yambo_sc";BASE=yambo_sc;XLIBS="$(PJ_SCLIBS_LD)";ADF="";$(mk_exe)

yambo_rt: ham-libs
	@rm -f ${compdir}/log/compile_yambo_rt.log
	@rm -f ${compdir}/config/stamps_and_lists/compilation_stop_yambo_rt.stamp
	@touch ${compdir}/config/stamps_and_lists/compiling_yambo_rt.stamp
	@+LIBS="$(PJ_RTLIBS)";LAB="_Y_";BASE="yambo_rt";ADF="-D_yambo";$(todo_lib);$(mk_lib)
	@+X2DO="yambo_rt";BASE=yambo_rt;XLIBS="$(PJ_RTLIBS_LD)";ADF="";$(todo_driver)
	@+X2DO="yambo_rt";BASE=yambo_rt;XLIBS="$(PJ_RTLIBS_LD)";ADF="";$(mk_exe)

yambo_nl: yambo_rt
	@rm -f ${compdir}/log/compile_yambo_nl.log
	@rm -f ${compdir}/config/stamps_and_lists/compilation_stop_yambo_nl.stamp
	@touch ${compdir}/config/stamps_and_lists/compiling_yambo_nl.stamp
	@+LIBS="$(PJ_NLLIBS)";LAB="_Y_";BASE="yambo_nl";ADF="-D_yambo";$(todo_lib);$(mk_lib)
	@+X2DO="yambo_nl";BASE=yambo_nl;XLIBS="$(PJ_NLLIBS_LD)";ADF="";$(todo_driver)
	@+X2DO="yambo_nl";BASE=yambo_nl;XLIBS="$(PJ_NLLIBS_LD)";ADF="";$(mk_exe)


#
# Interfaces 
#
a2y: yambo
	@rm -f ${compdir}/log/compile_a2y.log
	@rm -f ${compdir}/config/stamps_and_lists/compilation_stop_a2y.stamp
	@touch ${compdir}/config/stamps_and_lists/compiling_a2y.stamp
	@+LIBS="int_modules";BASE=".";ADF="$(I_PRECMP)";$(todo_lib);$(mk_lib)
	@+X2DO="a2y";BASE="a2y";XLIBS="$(2Y_LIBS_LD)";ADF="";$(todo_driver)
	@+X2DO="a2y";BASE="a2y";XLIBS="$(2Y_LIBS_LD)";ADF="";$(mk_exe)

ifeq ($(do_p2y),yes)
p2y: yambo
	@rm -f ${compdir}/log/compile_p2y.log
	@rm -f ${compdir}/config/stamps_and_lists/compilation_stop_p2y.stamp
	@touch ${compdir}/config/stamps_and_lists/compiling_p2y.stamp
	@+LIBS="int_modules";BASE=".";ADF="$(p2ycpp)";$(todo_lib);$(mk_lib)
	@+X2DO="p2y";BASE="p2y";XLIBS="$(2Y_LIBS_LD)";ADF="$(p2ycpp)";$(todo_driver)
	@+X2DO="p2y";BASE="p2y";XLIBS="$(2Y_LIBS_LD)";ADF="$(p2ycpp)";$(mk_exe)
endif

ifeq ($(do_e2y),yes)
e2y: yambo
	@rm -f ${compdir}/log/compile_e2y.log
	@rm -f ${compdir}/config/stamps_and_lists/compilation_stop_e2y.stamp
	@touch ${compdir}/config/stamps_and_lists/compiling_e2y.stamp
	@+LIBS="int_modules";BASE=".";ADF="";$(todo_lib);$(mk_lib)
	@+X2DO="e2y";BASE="e2y";XLIBS="$(2Y_LIBS_LD)";ADF="";$(todo_driver)
	@+X2DO="e2y";BASE="e2y";XLIBS="$(2Y_LIBS_LD)";ADF="";$(mk_exe)
endif


#
# YPP 
#
ypp: yambo
	@rm -f ${compdir}/log/compile_ypp.log
	@rm -f ${compdir}/config/stamps_and_lists/compilation_stop_ypp.stamp
	@touch ${compdir}/config/stamps_and_lists/compiling_ypp.stamp
	@+LIBS="$(YPP_LIBS)";LAB="_YPP_";BASE="ypp";ADF="-D_ypp";$(todo_lib);$(mk_lib)
	@+X2DO="ypp";BASE="ypp";XLIBS="$(YPP_MAIN_LIBS_LD)";X_ypp_LIBS="$(YPP_LIBS_LD)";ADF="";$(todo_driver)
	@+X2DO="ypp";BASE="ypp";XLIBS="$(YPP_MAIN_LIBS_LD)";X_ypp_LIBS="$(YPP_LIBS_LD)";ADF="";$(mk_exe)

ypp_ph: ypp yambo_ph
	@rm -f ${compdir}/log/compile_ypp_ph.log
	@rm -f ${compdir}/config/stamps_and_lists/compilation_stop_ypp_ph.stamp
	@touch ${compdir}/config/stamps_and_lists/compiling_ypp_ph.stamp
	@+LIBS="$(YPPPH_LIBS)";LAB="_YPP_";BASE="ypp_ph";ADF="-D_ypp";$(todo_lib);$(mk_lib)
	@+X2DO="ypp_ph";BASE="ypp_ph";XLIBS="$(YPPPH_MAIN_LIBS_LD)";X_ypp_LIBS="$(YPPPH_LIBS_LD)";ADF="";$(todo_driver)
	@+X2DO="ypp_ph";BASE="ypp_ph";XLIBS="$(YPPPH_MAIN_LIBS_LD)";X_ypp_LIBS="$(YPPPH_LIBS_LD)";ADF="";$(mk_exe)

ypp_sc: ypp yambo_sc
	@rm -f ${compdir}/log/"compile_"$@".log"
	@rm -f ${compdir}/config/stamps_and_lists/compilation_stop_$@.stamp
	@touch ${compdir}/config/stamps_and_lists/compiling_$@.stamp
	@+LIBS="$(YPPSC_LIBS)";LAB="_YPP_";BASE="ypp_sc";ADF="-D_ypp";$(todo_lib);$(mk_lib)
	@+X2DO="$@";BASE="ypp_sc";XLIBS="$(YPPSC_MAIN_LIBS_LD)";X_ypp_LIBS="$(YPPSC_LIBS_LD)";ADF="";$(todo_driver)
	@+X2DO="$@";BASE="ypp_sc";XLIBS="$(YPPSC_MAIN_LIBS_LD)";X_ypp_LIBS="$(YPPSC_LIBS_LD)";ADF="";$(mk_exe)

ypp_rt: ypp yambo_rt
	@rm -f ${compdir}/log/"compile_"$@".log"
	@rm -f ${compdir}/config/stamps_and_lists/compilation_stop_$@.stamp
	@touch ${compdir}/config/stamps_and_lists/compiling_$@.stamp
	@+LIBS="$(YPPRT_LIBS)";LAB="_YPP_";BASE="ypp_rt";ADF="-D_ypp";$(todo_lib);$(mk_lib)
	@+X2DO="$@";BASE="ypp_rt";XLIBS="$(YPPRT_MAIN_LIBS_LD)";X_ypp_LIBS="$(YPPRT_LIBS_LD)";ADF="";$(todo_driver)
	@+X2DO="$@";BASE="ypp_rt";XLIBS="$(YPPRT_MAIN_LIBS_LD)";X_ypp_LIBS="$(YPPRT_LIBS_LD)";ADF="";$(mk_exe)

ypp_nl: ypp_rt yambo_nl
	@rm -f ${compdir}/log/"compile_"$@".log"
	@rm -f ${compdir}/config/stamps_and_lists/compilation_stop_$@.stamp
	@touch ${compdir}/config/stamps_and_lists/compiling_$@.stamp
	@+LIBS="$(YPPNL_LIBS)";LAB="_YPP_";BASE="ypp_nl";ADF="-D_ypp";$(todo_lib);$(mk_lib)
	@+X2DO="$@";BASE="ypp_nl";XLIBS="$(YPPNL_MAIN_LIBS_LD)";X_ypp_LIBS="$(YPPNL_LIBS_LD)";ADF="";$(todo_driver)
	@+X2DO="$@";BASE="ypp_nl";XLIBS="$(YPPNL_MAIN_LIBS_LD)";X_ypp_LIBS="$(YPPNL_LIBS_LD)";ADF="";$(mk_exe)

#
# Cleans
#
veryclean: 
	@FILES=`git ls-files --others|grep -v .tar.gz|grep -v .swp`; for target in $$FILES ; do rm -fr $$target; done
	@find . -empty -type d| xargs rm -fr
clean_all: distclean 
	@$(call clean_driver,"projects-stamp")
distclean:
	@$(call clean_driver,all)
clean: 
	@$(call clean_driver,$(what))
	@$(call clean_driver,"stamps")
reset:
	@$(call clean_driver,"")
	@$(call clean_driver,"int-libs")
check-files: 
	@FILES=`git ls-files --others|grep -v .tar.gz|grep -v .swp`; for target in $$FILES ; do echo $$target; done
	@find . -empty -type d

#
#===========
# Functions
#===========
#
# Global Configuration Check 
define global_check
 ./sbin/check_packages.sh
endef

#
# Libraries download/clone/checkout
define get_external_libraries
 mkdir -p lib/archive; \
 cd lib/archive; \
 if [ "$$LIB2DO" = "all" ] ; then \
  $(MAKE) -f Makefile.loc all $(MAKEFLAGS) ; \
 else \
  $(MAKE) -f Makefile.loc $$LIB2DO $(MAKEFLAGS) ; \
 fi
endef

#
# Internal code dependencies
dependencies: 
	@$(call clean_project_dependencies_stamp,$(what))
	@if ! test -e $(compdir)/config/stamps_and_lists/dependencies.stamp; then ./sbin/compilation/helper.sh -D -N $(MAKEFLAGS);\
	touch $(compdir)/config/stamps_and_lists/dependencies.stamp; fi

#
# New sources to be compiled
#
define todo_lib
 for lib in $$LIBS; do \
  $(ECHO) "\t[$$BASE/$$lib] $$lib (setup)"; \
  ./sbin/compilation/helper.sh -s -t lib$$LAB$$lib -d $$BASE/$$lib -N $(MAKEFLAGS) -m $(fast) -g $@  -- $(xcpp) $$ADF;\
 done
endef
define todo_driver
 $(ECHO) "\t[$$BASE] $$X2DO (setup)";\
 ./sbin/compilation/helper.sh -s -t $$X2DO -d $$BASE -N $(MAKEFLAGS) -g $@  -- $(xcpp) $$ADF
endef

#
# Messages
#
define yambo_help
  $(ECHO) "\n This is $(y_version)\n";
  if [ "$(1)" = "header" ] || [ -z "$(1)" ] ; then \
    $(ECHO) "\n Use the following commands to get specific help:\n" ;\
    $(ECHO) "  to get general info on the Yambo projects included in this source use:\n   >make help what=intro" ;\
    $(ECHO) "  to get info on the compilation targets use:\n   >make help what=compilation\n" ;\
  fi;\
  if [ "$(1)" = "compilation" ] ; then \
   $(ECHO) "\n *** Collective components *** ";\
   $(ECHO) " [all]            all";\
   $(ECHO) "\n *** Main components *** ";\
   $(ECHO) -n " [core]          "; for target in $(CORE); do $(ECHO) -n " $$target" ; done;$(ECHO) ;\
   $(ECHO) -n " [main]          "; for target in $(MAIN); do $(ECHO) -n " $$target" ; done;$(ECHO) ;\
   $(ECHO) "\n *** Projects ***";\
   $(ECHO) -n " [sc-project]    "; for target in $(SC_PROJ); do $(ECHO) -n " $$target" ; done;$(ECHO) ;\
   $(ECHO) -n " [ph-project]    "; for target in $(PH_PROJ); do $(ECHO) -n " $$target" ; done;$(ECHO) ;\
   $(ECHO) -n " [rt-project]    "; for target in $(RT_PROJ); do $(ECHO) -n " $$target" ; done;$(ECHO) ;\
   $(ECHO) -n " [nl-project]    "; for target in $(NL_PROJ); do $(ECHO) -n " $$target" ; done;$(ECHO) ;\
   $(ECHO) "\n *** Libraries ***"; \
   $(ECHO) -n " [libs]           int-libs ext-libs download";$(ECHO) ;\
   $(ECHO) -n " [int-libs]      "; for target in $(INT_LIBS); do $(ECHO) -n " $$target" ; done;$(ECHO) ;\
   $(ECHO) -n " [ext-libs]      "; for target in $(EXT_LIBS); do $(ECHO) -n " $$target" ; done;$(ECHO) ;\
   $(ECHO) -n " [yambo-int-libs]"; for target in $(YAMBO_INT_LIBS); do $(ECHO) -n " $$target" ; done;$(ECHO) ;\
   $(ECHO) "\n *** Utils ***";\
   $(ECHO) -n " [utils]         "; for target in $(UTILS); do $(ECHO) -n " $$target" ; done;$(ECHO) ;\
   $(ECHO)  "\n *** Files & Packages ***" ;\
   $(ECHO)  " make check-packages            =  check the packages required (and optional) for Yambo to compile correctly";\
   $(ECHO)  " make check-files               =  list all git untracked files and empty directories.";\
   $(ECHO)  " make dependencies what=update  =  clean and update the .mod dependencies files.";\
   $(ECHO)  "\n *** Cleaning ***" ;\
   $(ECHO)  " The cleaning procedure of yambo is divided in several modules: bin int-libs driver src ypp a2y p2y e2y c2y int_modules conf dep";\
   $(ECHO)  " Each of these module can be called by using";\
   $(ECHO)  " make clean what=<MODULE> \n";\
   $(ECHO)  " make clean               =  remove all modules except int-libs, ext-libs, dependencies and configure files.";\
   $(ECHO)  " make clean_all           =  remove all modules. Complete cleaning.";\
   $(ECHO)  " make reset               =  clean + int-libs.";\
   $(ECHO)  " make gitclean            =  clean all git untracked files.";\
   $(ECHO);\
  fi
  if [ "$(1)" = "intro" ] ; then \
   $(ECHO)  "\n *** Interfaces ***\n " ; \
   $(ECHO)  " a2y =  ABINIT to Yambo interface ";\
   $(ECHO)  " p2y =  QuantumEspresso to Yambo interface ";\
   $(ECHO)  "        http://www.yambo-code.eu/wiki/index.php?title=Bulk_material:_h-BN ";\
   $(ECHO)  " c2y =  CPMD to Yambo interface";\
   $(ECHO)  "\n *** Main Components***\n" ;\
   $(ECHO)  " yambo =  main Yambo code ";\
   $(ECHO)  " ypp   =  Yambo Post Processing utility ";\
   $(ECHO)  "\n *** Other projects ***\n" ;\
   $(ECHO)  " yambo_sc =  Self-consistent (COHSEX, HF, DFT) project";\
   $(ECHO)  " yambo_rt =  Real-time dynamics project";\
   $(ECHO)  "             http://www.yambo-code.eu/wiki/index.php?title=Linear_response_from_real_time_simulations";\
   $(ECHO)  " yambo_nl =  Non-linear optics project ";\
   $(ECHO)  "             http://www.yambo-code.eu/wiki/index.php?title=Tutorials#Non_linear_response";\
   $(ECHO)  " yambo_ph =  Electron-phonon coupling project ";\
   $(ECHO)  "             http://www.yambo-code.eu/wiki/index.php?title=Tutorials#Electron_phonon_coupling\n";\
  fi
endef

#
# LIBs internal
# 
define mk_lib
 for lib in $$LIBS; do \
  if test ! -f $(compdir)/config/stamps_and_lists/lib$$LAB$$lib.a.stamp; then \
   if test ! -d "$$BASE/$$lib" ; then mkdir -p "$$BASE/$$lib" ; fi ; \
   ./sbin/compilation/helper.sh -t lib$$LAB$$lib.a -d $$BASE/$$lib -o .objects -m l -g $@ -- "$(xcpp) $$ADF" ; \
   cd $$BASE/$$lib ; $(MAKE) $(MAKEFLAGS) VPATH=$(srcdir)/$$BASE/$$lib lib || { grep Error $(compdir)/log/compile_$@.log ; \
   touch $(compdir)/config/stamps_and_lists/compilation_stop_$@.stamp;  exit "$$?"; } ; cd $(compdir); \
  fi;\
 done
endef

#
# LIBs external
define mk_external_lib
 for lib in $$LIBS; do \
  if test ! -f "$(libdir)/lib$$lib.a" ; then \
   cd $$BASE/$$lib ; \
   cp $(srcdir)/$$BASE/$$lib/Makefile.loc Makefile ; \
   $(MAKE) $(MAKEFLAGS) VPATH=$(srcdir)/$$BASE/$$lib || { grep Error $(compdir)/log/compile_$@*.log ; exit "$$?"; } ; \
   cd ../../ ; \
  fi \
 done
endef

#
# Linker
define mk_exe
 LLIBS="";for lib in $$XLIBS; do if test -f $(compdir)/lib/lib_Y_$$lib.a; then LLIBS="$$LLIBS -l_Y_$$lib" ; fi; done ; \
 for lib in $$X_ypp_LIBS; do if test -f $(compdir)/lib/lib_YPP_$$lib.a; then LLIBS="$$LLIBS -l_YPP_$$lib" ; fi ; done ; \
 for exe in $$X2DO; do \
  if test ! -f $(compdir)/config/stamps_and_lists/$$exe.stamp && test ! -f  $(compdir)/config/stamps_and_lists/compilation_stop_$$exe.stamp; then \
   ./sbin/compilation/helper.sh -t $$exe -d $$BASE -o .objects -m x -g $@ -- "$$LLIBS $(xcpp) $$ADF"; \
   cd $$BASE ; $(MAKE) $(MAKEFLAGS) VPATH=$(srcdir)/$$BASE exe || { grep Error $(compdir)/log/compile_$@.log ; exit "$$?"; } ; cd $(compdir); \
  fi;\
  if test ! -f $(compdir)/config/stamps_and_lists/$$exe.stamp; then \
   echo "$$exe linking failed. Check log/compile_$$exe.log";\
   grep Error $(compdir)/log/compile_$$exe.log;\
   exit 1;\
  fi;\
 done
endef

#
# CLEANING
#
define clean_driver
 if [ "$(1)" = "archive"   ] ||                  [ "$(1)" = "all" ] ; then $(clean_archive); fi ;\
 if [ "$(1)" = "bin"       ] || [ -z "$(1)" ] || [ "$(1)" = "all" ] ; then $(clean_bins); fi;\
 if [ "$(1)" = "int-libs"  ] ||                  [ "$(1)" = "all" ] ; then \
   EXTS="\.f90 \.o \.lock \.mk \.mod \.tmp_source to_save";WDIR="$(libdir)";TARG="$(INT_LIBS)";$(clean_dir_driver); \
   WDIR="$(libdir)";TARG="$(INT_LIBS)";$(clean_lib_driver); \
   WDIR="$(libdir)";TARG="$(INT_LIBS)";$(clean_mod_driver); \
 fi;\
 if [ "$(1)" = "ext-libs"  ] || [ -z "$(1)" ]                       ; then \
   ACTION="clean";WDIR="$(libdir)";TARG="$(EXT_LIBS)";$(clean_ext_lib_dir); \
 fi; \
 if [ "$(1)" = "ext-libs"  ] ||                  [ "$(1)" = "all" ] ; then \
   ACTION="clean_all";WDIR="$(libdir)";TARG="$(EXT_LIBS)";$(clean_ext_lib_dir); \
   $(clean_ext_libs_bin_and_include); \
   EXTS="Makefile .stamp";WDIR="$(libdir)";TARG="$(EXT_LIBS)";$(clean_dir_driver); \
 fi; \
 if [ "$(1)" = "stamps"    ] || [ -z "$(1)" ] || [ "$(1)" = "all" ] ; then $(clean_stamps); fi; \
 if [ "$(1)" = "projects-stamp" ] ; then $(clean_projects_stamp); fi; \
 if [ "$(1)" = "src" ] || [ -z "$(1)" ] || [ "$(1)" = "all" ] ; then \
  EXTS="\.f90 \.o \.lock \.mk \.mod \.save \.tmp_source to_save";WDIR="$(compdir)";TARG="src";$(clean_dir_driver);\
 fi
 if [ "$(1)" = "ypp" ] || [ -z "$(1)" ] || [ "$(1)" = "all" ] ; then \
  EXTS="\.f90 \.o \.lock \.mk \.mod \.save \.tmp_source to_save";WDIR="$(compdir)";TARG="ypp";$(clean_dir_driver);\
 fi
 if [ "$(1)" = "yambo" ] || [ -z "$(1)" ] || [ "$(1)" = "all" ] ; then \
  EXTS="\.f90 \.o \.lock \.mk \.mod \.save \.tmp_source to_save";WDIR="$(compdir)";TARG="yambo";$(clean_dir_driver);\
 fi
 if [ "$(1)" = "yambo_ph"  ] || [ -z "$(1)" ] || [ "$(1)" = "all" ] ; then \
  EXTS="\.f90 \.o \.lock \.mk \.mod \.save \.tmp_source to_save";WDIR="$(compdir)";TARG="yambo_ph";$(clean_dir_driver);\
 fi
 if [ "$(1)" = "yambo_sc"  ] || [ -z "$(1)" ] || [ "$(1)" = "all" ] ; then \
  EXTS="\.f90 \.o \.lock \.mk \.mod \.save \.tmp_source to_save";WDIR="$(compdir)";TARG="yambo_sc";$(clean_dir_driver);\
 fi
 if [ "$(1)" = "yambo_rt"  ] || [ -z "$(1)" ] || [ "$(1)" = "all" ] ; then \
  EXTS="\.f90 \.o \.lock \.mk \.mod \.save \.tmp_source to_save";WDIR="$(compdir)";TARG="yambo_rt";$(clean_dir_driver);\
 fi
 if [ "$(1)" = "yambo_nl"  ] || [ -z "$(1)" ] || [ "$(1)" = "all" ] ; then \
  EXTS="\.f90 \.o \.lock \.mk \.mod \.save \.tmp_source to_save";WDIR="$(compdir)";TARG="yambo_nl";$(clean_dir_driver);\
 fi
 if [ "$(1)" = "ypp"       ] || [ -z "$(1)" ] || [ "$(1)" = "all" ] ; then \
  EXTS="\.f90 \.o \.lock \.mk \.mod \.save \.tmp_source to_save";WDIR="$(compdir)";TARG="ypp";$(clean_dir_driver);\
 fi
 if [ "$(1)" = "ypp_ph"  ] || [ -z "$(1)" ] || [ "$(1)" = "all" ] ; then \
  EXTS="\.f90 \.o \.lock \.mk \.mod \.save \.tmp_source to_save";WDIR="$(compdir)";TARG="ypp_ph";$(clean_dir_driver);\
 fi
 if [ "$(1)" = "ypp_sc"  ] || [ -z "$(1)" ] || [ "$(1)" = "all" ] ; then \
  EXTS="\.f90 \.o \.lock \.mk \.mod \.save \.tmp_source to_save";WDIR="$(compdir)";TARG="ypp_sc";$(clean_dir_driver);\
 fi
 if [ "$(1)" = "ypp_rt"  ] || [ -z "$(1)" ] || [ "$(1)" = "all" ] ; then \
  EXTS="\.f90 \.o \.lock \.mk \.mod \.save \.tmp_source to_save";WDIR="$(compdir)";TARG="ypp_rt";$(clean_dir_driver);\
 fi
 if [ "$(1)" = "ypp_nl"  ] || [ -z "$(1)" ] || [ "$(1)" = "all" ] ; then \
  EXTS="\.f90 \.o \.lock \.mk \.mod \.save \.tmp_source to_save";WDIR="$(compdir)";TARG="ypp_nl";$(clean_dir_driver);\
 fi
 if                             [ -z "$(1)" ] || [ "$(1)" = "all" ] ; then \
   $(clean_libs_using_stamps_driver); \
   $(call clean_src_driver,"yambo");\
   $(call clean_src_driver,"ypp");\
   $(call clean_src_driver,"yambo_ph");\
   $(call clean_src_driver,"ypp_ph");\
   $(call clean_src_driver,"yambo_sc");\
   $(call clean_src_driver,"ypp_sc");\
   $(call clean_src_driver,"yambo_rt");\
   $(call clean_src_driver,"ypp_rt");\
   $(call clean_src_driver,"yambo_nl");\
   $(call clean_src_driver,"ypp_nl");\
   $(call clean_src_driver,"a2y");\
   $(call clean_src_driver,"p2y");\
   $(call clean_src_driver,"e2y");\
   $(call clean_src_driver,"c2y");\
   $(call clean_src_driver,"int_modules");\
   $(call clean_src_driver,"ham-libs");\
 fi; \
 if [ "$(1)" = "ypp"        ] ; then $(call clean_src_driver,"ypp"); fi; \
 if [ "$(1)" = "yambo"      ] ; then $(call clean_src_driver,"src"); fi; \
 if [ "$(1)" = "ypp_ph"     ] ; then $(call clean_src_driver,"ypp_ph"); fi; \
 if [ "$(1)" = "yambo_ph"   ] ; then $(call clean_src_driver,"yambo_ph"); fi; \
 if [ "$(1)" = "ypp_sc"     ] ; then $(call clean_src_driver,"ypp_sc"); fi; \
 if [ "$(1)" = "yambo_sc"   ] ; then $(call clean_src_driver,"yambo_sc"); fi; \
 if [ "$(1)" = "ypp_rt"     ] ; then $(call clean_src_driver,"ypp_rt"); fi; \
 if [ "$(1)" = "yambo_rt"   ] ; then $(call clean_src_driver,"yambo_rt"); fi; \
 if [ "$(1)" = "ypp_nl"     ] ; then $(call clean_src_driver,"ypp_nl"); fi; \
 if [ "$(1)" = "yambo_nl"   ] ; then $(call clean_src_driver,"yambo_nl"); fi; \
 if [ "$(1)" = "int_modules"] ; then $(call clean_src_driver,"int_modules"); fi; \
 if [ "$(1)" = "ham-libs"   ] ; then $(call clean_src_driver,"ham-libs"); fi; \
 if [ "$(1)" = "conf"      ] ||                  [ "$(1)" = "all" ] ; then $(clean_config); fi; \
 if [ "$(1)" = "dep"       ] ||                  [ "$(1)" = "all" ] ; then $(clean_dependencies); fi ; \
 if                                              [ "$(1)" = "all" ] ; then $(clean_log_folder); fi 
endef
#
# Drivers (intermediate)
#
define clean_src_driver
 if [ "$(1)" = "src" ]        || [ "$(1)" = "ypp" ]      || \
    [ "$(1)" = "yambo"    ]   || [ "$(1)" = "ypp" ]      || \
    [ "$(1)" = "yambo_ph" ]   || [ "$(1)" = "ypp_ph" ]   || \
    [ "$(1)" = "yambo_sc" ]   || [ "$(1)" = "ypp_sc" ]   || \
    [ "$(1)" = "yambo_rt" ]   || [ "$(1)" = "ypp_rt" ]   || \
    [ "$(1)" = "yambo_nl" ]   || [ "$(1)" = "ypp_nl" ]   || \
    [ "$(1)" = "a2y     " ]   || [ "$(1)" = "p2y" ]   || \
    [ "$(1)" = "e2y     " ]   || [ "$(1)" = "c2y" ]   || \
    [ "$(1)" = "ham-libs" ]   || [ "$(1)" = "int_modules" ] ; then \
  if  test -f config/stamps_and_lists/active_directories.list; then \
   TARG="";MSG="$(1)";EXTS="\.f90 \.o \.lock \.mk \.mod \.save \.tmp_source to_save";WDIR="$(compdir)";\
   for FOLD in `cat config/stamps_and_lists/active_directories.list|grep $(1)`;do TARG="$$TARG $$FOLD";done;\
   $(clean_dir_driver);$(clean_lib_driver);$(clean_mod_driver); \
  fi;\
  rm -f $(compdir)/config/stamps_and_lists/compilation_*.stamp; \
 fi
endef
define clean_dir_driver
 if test -n "$$MSG"; then LMSG="$$MSG"; else LMSG="$$TARG";fi; \
 $(ECHO) "\t[CLEANING $$LMSG] Extension(s): $$EXTS" ; \
 for ext in $$EXTS; do \
  for dirtoclean in $$TARG; do \
   if test -d $$WDIR/$$dirtoclean; then\
    find $$WDIR/$$dirtoclean \( -name '*'$$ext  \) |  xargs rm -fr ; \
   fi;\
  done;\
 done
endef
define clean_ext_lib_dir
 $(ECHO) -n "\t[CLEANING external-libraries]" ; \
 for dirtoclean in $$TARG; do \
  if test -f $$WDIR/$$dirtoclean/Makefile.loc; then \
   $(ECHO) -n " $$dirtoclean" ; \
   CWD=`pwd`;\
   cd $$WDIR/$$dirtoclean;\
   $(MAKE) -s -f Makefile.loc $$ACTION;\
   cd $$CWD;\
  fi;\
 done; \
 $(ECHO)
endef
define clean_mod_driver
 if test -n "$$MSG"; then LMSG="$$MSG"; else LMSG="$$TARG";fi; \
 $(ECHO) "\t[CLEANING $$LMSG] Modules" ; \
 for dirtoclean in $$TARG; do \
  if test -f $$WDIR/$$dirtoclean/modules.list; then \
   for file in `cat $$WDIR/$$dirtoclean/modules.list`; do rm -fr $(includedir)/$$file".mod"; done; \
  fi; \
 done
endef
define clean_libs_using_stamps_driver
 $(ECHO) "\t[CLEANING] Stamped Libraries" ; \
 for file in $(prefix)/config/stamps_and_lists/lib*stamp; do \
  ldir=`basename $$file | sed 's/.stamp//'`; \
  rm -f $(prefix)/lib/$$ldir; \
  rm -f $$file; \
 done
endef
define clean_lib_driver
 if test -n "$$MSG"; then LMSG="$$MSG"; else LMSG="$$TARG";fi; \
 $(ECHO) "\t[CLEANING $$LMSG] Libraries" ; \
 for dirtoclean in $$TARG; do \
  ldir=`basename $$dirtoclean`;  \
  if test -d $$dirtoclean; then find $$dirtoclean \( -name '*'$$ldir'*.a' \) |  xargs rm -fr ; fi; \
  if test -d $$WDIR/$$dirtoclean; then find $$WDIR \( -name '*'$$ldir'*.a' \) |  xargs rm -fr ; fi; \
  if [ "$$MSG" != "ypp"    ]; then rm -f $(prefix)/config/stamps_and_lists/lib"$$ldir.a.stamp"; fi; \
  if [ "$$MSG"  = "ypp"    ]; then rm -f $(prefix)/config/stamps_and_lists/lib_ypp_"$$ldir.a.stamp"; fi; \
 done
endef
#
# Components
#
define clean_config
 $(ECHO) "\t[CLEANING] Configure, Make-related files and lists"; \
 if test -f $(prefix)/config/stamps_and_lists/autoconf_generated_files.list; then \
  for file in `cat $(prefix)/config/stamps_and_lists/autoconf_generated_files.list` ; do rm -fr $$file; done; fi; \
 if test -f $(prefix)/config/stamps_and_lists/active_directories.list; then \
  for dir in `cat $(prefix)/config/stamps_and_lists/active_directories.list` ; do \
   rm -fr $$dir/Makefile; \
   rm -fr $$dir/*.mk; \
  done;\
 fi;\
 rm -fr $(prefix)/config/stamps_and_lists/*.list;\
 rm -fr $(prefix)/config/msg_ydb;\
 rm -fr $(prefix)/config/setup;\
 rm -fr $(prefix)/config/report;\
 rm -fr $(prefix)/config/defs;   \
 rm -fr $(prefix)/bin;\
 rm -fr $(prefix)/*.log;\
 rm -fr $(prefix)/*.status;\
 rm -fr $(prefix)/autom4te.cache;\
 rm -fr $(prefix)/include/version/version.h;\
 rm -fr $(prefix)/lib/archive/Makefile;\
 rm -fr $(prefix)/yambo/tools/.objects;\
 rm -fr $(prefix)/yambo/wf_and_fft/sgfft.F90;\
 rm -fr $(prefix)/lib/archive/git.list;\
 rm -fr $(prefix)/sbin/compilation/helper.inc.sh
endef
define clean_bins
 $(ECHO) "\t[CLEANING] bin(s)" ;\
 for file in $(prefix)/bin/*; do \
  exe=`basename $$file`;\
  rm -f $(prefix)/bin/$$exe; \
  rm -f $(prefix)/config/stamps_and_lists/"$$exe.stamp"; \
 done
endef
define clean_ext_libs_bin_and_include
 $(ECHO) "\t[CLEANING external-libraries] bin(s) and include(s)" ; \
 rm -fr $(prefix)/lib/bin/*; \
 rm -fr $(prefix)/include/system; \
 rm -fr $(prefix)/include/branch.inc; \
 rm -fr $(prefix)/include/driver/editor.h; \
 rm -fr $(prefix)/include/headers/common/have_malloc.h
endef
define clean_stamps
 $(ECHO) "\t[CLEANING] Stamps" ; \
 rm -fr $(prefix)/config/stamps_and_lists/*keep*.stamp; \
 rm -fr $(prefix)/config/stamps_and_lists/*2y.stamp; \
 rm -fr $(prefix)/config/stamps_and_lists/yambo*.stamp; \
 rm -fr $(prefix)/config/stamps_and_lists/ypp*.stamp; \
 rm -fr $(prefix)/config/stamps_and_lists/ham-libs*.stamp; \
 rm -fr $(prefix)/config/stamps_and_lists/int_modules*.stamp; \
 rm -fr $(prefix)/config/stamps_and_lists/compiling*.stamp; \
 rm -fr $(prefix)/config/stamps_and_lists/mods*.stamp; \
 rm -fr $(prefix)/config/stamps_and_lists/*.lock;\
 rm -fr $(prefix)/include/*.save
endef
define clean_projects_stamp
 $(ECHO) "\t[CLEANING] Project stamps" ; \
 rm -fr $(prefix)/config/stamps_and_lists/project_dependencies.stamp
endef
define clean_dependencies
 $(ECHO) "\t[CLEANING] Dependencies" ; \
 find . \( -name '*.rules' -o -name 'modules.list' -o -name 'modulesdep.list'\
           -o -name 'global_modules_dep.list' -o -name 'local_modules*.dep' \) | xargs rm -f ;\
 rm -fr $(prefix)/config/stamps_and_lists/dependencies.stamp
endef
define clean_project_dependencies_stamp
 if [ "$(1)" = "update"  ]; then $(ECHO) "\t[CLEANING] Project dependencies stamp" ; \
 rm -f $(prefix)/config/stamps_and_lists/dependencies.stamp; \
 rm -f $(prefix)/config/stamps_and_lists/project_dependencies.stamp; \
 fi
endef
define clean_log_folder
 $(ECHO) "\t[CLEANING] log" ; \
 rm -fr $(prefix)/log 
endef
define clean_archive
 $(ECHO) "\t[CLEANING] Libraries archive" ; \
 CWD=`pwd`;\
 cd lib/archive;  $(MAKE) -s -f Makefile.loc  clean; cd $$CWD
endef

