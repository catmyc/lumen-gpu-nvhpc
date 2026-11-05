#
# License-Identifier: GPL
#
# Copyright (C) 2006 The Yambo Team
#
# Authors (see AUTHORS file for details): AM DS
#
ifeq ($(MAKECMDGOALS), download)
else ifeq ($(wildcard config/defs),config/defs)
 include config/defs
 ifeq ($(MAKECMDGOALS), clean)
 else ifeq ($(MAKECMDGOALS), distclean)
 else ifeq ($(MAKECMDGOALS), veryclean)
 else ifeq ($(findstring no,$(do_any_intlib)),)
   include config/mk/missing_library_help.mk
 endif
else
 include config/mk/no_configure_help.mk
endif
#
# Check if source is clean
#
ifneq ($(srcdir),$(compdir))
 ifneq ($(srcdir),.)
  ifeq ($(wildcard $(srcdir)/config/report),$(srcdir)/config/report)
   $(error $(srcdir) is not clean. Please run make distclean in source.)
  endif
 endif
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
UTILS    = help ham-libs int_modules download
CLEANS   = clean distclean
PH_PROJ  = yambo_ph ypp_ph 
SC_PROJ  = yambo_sc ypp_sc
RT_PROJ  = yambo_rt ypp_rt
NL_PROJ  = yambo_nl ypp_nl
FL_PROJ  = yambo_fl ypp_fl
MAIN     = $(CORE) $(PH_PROJ) $(SC_PROJ) $(RT_PROJ) $(NL_PROJ) $(FL_PROJ)
ALL      = $(CORE) $(PH_PROJ) $(SC_PROJ) $(RT_PROJ) $(NL_PROJ) $(FL_PROJ)
BROKEN   =
SCRIPTS  = ydb.pl
EXE      = $(CORE) $(PH_PROJ) $(SC_PROJ) $(RT_PROJ) $(NL_PROJ) $(FL_PROJ) $(BROKEN) $(SCRIPTS)

#folders_list = yambo yambo_ph yambo_sc yambo_rt yambo_nl ypp ypp_ph ypp_sc ypp_rt ypp_nl a2y p2y e2y c2y int_modules ham-libs include
folders_list = src yambo_ph yambo_sc yambo_rt yambo_nl yambo_fl ypp ypp_ph ypp_sc ypp_rt ypp_nl ypp_fl a2y p2y e2y int_modules ham-libs include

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
BASIC_LIBS_LD= driver tools memory allocations communicate modules matrices linear_algebra parallel Yio io $(IO_MODE) common bz_ops parser output timing \
               xc_functionals interface stop_and_restart wf_and_fft coulomb

MAIN_LIBS    = $(BASIC_LIBS) interpolate qp_control setup tddft dipoles pol_function qp acfdt bse
MAIN_LIBS_LD = $(BASIC_LIBS_LD) interpolate qp_control setup tddft dipoles pol_function qp acfdt bse

PJ_PHLIBS    = el-ph exc-ph interface_ph qp_ph
PJ_PHLIBS_LD = $(MAIN_LIBS_LD) interface_ph el-ph exc-ph qp_ph

HAM_LIBS    = hamiltonian common_sc_rt collisions
HAM_LIBS_LD = common_sc_rt hamiltonian common_sc_rt collisions

PJ_SCLIBS    = sc interface_sc
PJ_SCLIBS_LD = $(MAIN_LIBS_LD) $(HAM_LIBS_LD) interface_sc sc

PJ_RTLIBS   = real_time_control real_time_hamiltonian real_time_propagation \
              real_time_initialize interface_rt 
PJ_RTLIBS_LD= $(MAIN_LIBS_LD) $(HAM_LIBS_LD) \
                   real_time_control interface_rt  \
                   real_time_hamiltonian real_time_propagation \
                   real_time_initialize

PJ_NLLIBS    = nloptics interface_nl collisions_nl
PJ_NLLIBS_LD = $(PJ_RTLIBS_LD) collisions_nl interface_nl nloptics

PJ_FLLIBS    = floptics interface_fl
PJ_FLLIBS_LD = $(PJ_NLLIBS_LD) sc interface_fl floptics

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
YPP_LIBS           = $(YPP_BASIC_LIBS) excitons post_bse
YPP_LIBS_LD        = $(YPP_BASIC_LIBS_LD) excitons post_bse
YPPSC_LIBS         = sc interface_sc
YPPSC_LIBS_LD      = $(YPP_LIBS_LD) sc interface_sc
YPPPH_LIBS         = el-ph interface_ph
YPPPH_LIBS_LD      = $(YPP_LIBS_LD) el-ph interface_ph
YPPRT_LIBS         = real_time interface_rt
YPPRT_LIBS_LD      = $(YPP_LIBS_LD) real_time interface_rt
YPPNL_LIBS         = nloptics interface_nl
YPPNL_LIBS_LD      = $(YPPRT_LIBS_LD) nloptics interface_nl
YPPFL_LIBS         = floptics interface_fl
YPPFL_LIBS_LD      = $(YPPNL_LIBS_LD) floptics interface_fl
#
# YAMBO sources needed by YPP
#
YPP_MAIN_LIBS_LD   = $(MAIN_LIBS_LD)
YPPSC_MAIN_LIBS_LD = $(PJ_SCLIBS_LD)
YPPPH_MAIN_LIBS_LD = $(PJ_PHLIBS_LD)
YPPRT_MAIN_LIBS_LD = $(PJ_RTLIBS_LD)
YPPNL_MAIN_LIBS_LD = $(PJ_NLLIBS_LD)
YPPFL_MAIN_LIBS_LD = $(PJ_FLLIBS_LD)


#.PHONY: interfaces ham-libs ypp_sc
.PHONY: ypp yambo yambo-libs a2y p2y e2y c2y ham-libs int_modules \
        yambo_ph yambo_sc yambo_rt yambo_nl yambo_fl ypp_ph ypp_sc ypp_rt ypp_nl ypp_fl

nothing: 
	@$(call yambo_help)
help:           
	@$(call yambo_help)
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
fl-project: 
	@for target in $(FL_PROJ)  ; do $(MAKE) $(MAKEFLAGS) $$target; if test ! -f "$(bindir)/$$target"; then echo "$$target build failed"; exit 1;fi ; done
main:
	@for target in $(MAIN)     ; do $(MAKE) $(MAKEFLAGS) $$target; if test ! -f "$(bindir)/$$target"; then echo "$$target build failed"; exit 1;fi ; done
all:
	@for target in $(ALL)      ; do $(MAKE) $(MAKEFLAGS) $$target; if test ! -f "$(bindir)/$$target"; then echo "$$target build failed"; exit 1;fi ; done
ext-libs:
	@for target in $(EXT_LIBS) ; do $(MAKE) $(MAKEFLAGS) $$target; done
int-libs:
	@for target in $(INT_LIBS) ; do $(MAKE) $(MAKEFLAGS) $$target; \
	if test ! -f "lib/lib$$target."*; then echo "$$target build failed"; exit 1; fi done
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
chase-dl: 
	@LIB2DO="chase"; $(get_external_libraries)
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
# SLK : Parallel compilation of scalapack fails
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
	@+if test "$(do_fftqe)" = yes ; then LIBS="fftqe" ; BASE="lib"; $(MAKE) $(MAKEFLAGS) fftqe-dl; $(mk_external_lib); $(mk_lib_nohelper); fi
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
chase: scalapack
	@if test "$(do_chase)" = yes ; then LIBS="chase" ; BASE="lib"; $(MAKE) $(MAKEFLAGS) chase-dl; $(mk_external_lib); fi
scalapack: lapack
	@if test "$(do_slk)" = yes ; then LIBS="scalapack" ; BASE="lib"; $(MAKE) $(MAKEFLAGS) scalapack-dl ; $(mk_external_lib); fi
elpa: scalapack
	@if test "$(do_elpa)" = yes ; then LIBS="elpa" ; BASE="lib"; $(MAKE) $(MAKEFLAGS) elpa-dl ; $(mk_external_lib); fi
magma: lapack
	@if test "$(do_magma)" = yes ; then LIBS="magma" ; BASE="lib"; $(MAKE) $(MAKEFLAGS) magma-dl ; $(mk_external_lib); fi
petsc:
	@if test "$(do_petsc)" = yes ; then LIBS="petsc" ; BASE="lib"; $(MAKE) $(MAKEFLAGS) petsc-dl; $(mk_external_lib); fi
slepc: petsc
	@if test "$(do_slepc)" = yes ; then LIBS="slepc" ; BASE="lib"; $(MAKE) $(MAKEFLAGS) slepc-dl; $(mk_external_lib); fi
ldiago: scalapack elpa
	@if test "$(do_ldiago)" = yes ; then LIBS="ldiago" ; BASE="lib"; $(MAKE) $(MAKEFLAGS) ldiago-dl; $(mk_external_lib); fi

#
# Internal libraries
#
qe_pseudo: 
	@+LIBS="qe_pseudo"; BASE="lib" ; $(mk_lib_nohelper)
slatec: 
	@+LIBS="slatec";    BASE="lib" ; $(mk_lib_nohelper)
math77: 
	@+LIBS="math77";    BASE="lib" ; $(mk_lib_nohelper)
intla: 
	@+LIBS="intla" ;    BASE="lib" ; $(mk_lib_nohelper)
magma_fmodules: 
	@+LIBS="magma_fmodules"; BASE="lib" ; $(mk_lib_nohelper)

# All libs 
libs: ext-libs int-libs

#
# Yambo 
#
# yambo-libs: external and internal libraries needed by yambo and by all the other executables
# (no linking of the yambo executable, which is done only for the yambo target)
yambo-libs:
	@$(MAKE) $(MAKEFLAGS) ext-libs
	@$(MAKE) $(MAKEFLAGS) int-libs
	@+LIBS="$(MAIN_LIBS)";BASE="src";$(mk_lib_nohelper)

yambo: yambo-libs
	@+X2DO="yambo";BASE=src;XLIBS="$(MAIN_LIBS_LD)";$(mk_exe_nohelper)


#yambo_nofunc:
#	@$(MAKE) $(MAKEFLAGS) ext-libs
#	@$(MAKE) $(MAKEFLAGS) int-libs
#	@+for target in $(MAIN_LIBS) ; do \
#		cd yambo/$$target; \
#		$(MAKE) $(MAKEFLAGS) lib; \
#		cd ../../; \
#		if test ! -f "lib/lib_Y_$$target.a"; then echo "$$target build failed"; exit 1;fi ; \
#	done
#	@+X2DO="yambo";BASE=yambo;$(mk_driver_nohelper)
#	@cd yambo/; \
#	$(MAKE) $(MAKEFLAGS) VPATH=$(srcdir)/yambo yambo_libs="-L$(libdir) $(MAIN_LIBS_LD)" exe ; \
#	cd ../

yambo_ph: yambo-libs
	@+LIBS="$(PJ_PHLIBS)";BASE="yambo_ph";$(mk_lib_nohelper)
	@+X2DO="yambo_ph";BASE=yambo_ph;XLIBS="$(PJ_PHLIBS_LD)";$(mk_exe_nohelper)

ham-libs: yambo-libs
	@+LIBS="$(HAM_LIBS)";BASE="ham-libs";$(mk_lib_nohelper)

yambo_sc: ham-libs
	@+LIBS="$(PJ_SCLIBS)";BASE="yambo_sc";$(mk_lib_nohelper)
	@+X2DO="yambo_sc";BASE=yambo_sc;XLIBS="$(PJ_SCLIBS_LD)";$(mk_exe_nohelper)

yambo_rt: ham-libs
	@+LIBS="$(PJ_RTLIBS)";BASE="yambo_rt";$(mk_lib_nohelper)
	@+X2DO="yambo_rt";BASE=yambo_rt;XLIBS="$(PJ_RTLIBS_LD)";$(mk_exe_nohelper)

yambo_nl: yambo_rt
	@+LIBS="$(PJ_NLLIBS)";BASE="yambo_nl";$(mk_lib_nohelper)
	@+X2DO="yambo_nl";BASE=yambo_nl;XLIBS="$(PJ_NLLIBS_LD)";$(mk_exe_nohelper)

yambo_fl: yambo_nl yambo_sc
	@+LIBS="$(PJ_FLLIBS)";BASE="yambo_fl";$(mk_lib_nohelper)
	@+X2DO="yambo_fl";BASE=yambo_fl;XLIBS="$(PJ_FLLIBS_LD)";$(mk_exe_nohelper)


#
# Interfaces 
#
int_modules:
	@+LIBS="int_modules";BASE="./";$(mk_lib_nohelper)

a2y_deps=yambo-libs int_modules
ifeq ($(do_a2y_gkkp),yes)
a2y_deps=yambo-libs int_modules yambo_ph
endif
ifeq ($(do_a2y),yes)
a2y: $(a2y_deps)
	@+X2DO="a2y";BASE="a2y";XLIBS="$(2Y_LIBS_LD)";$(mk_exe_nohelper)
endif

ifeq ($(do_p2y),yes)
p2y: yambo-libs int_modules
	@+X2DO="p2y";BASE="p2y";XLIBS="$(2Y_LIBS_LD)";$(mk_exe_nohelper)
endif

ifeq ($(do_e2y),yes)
e2y: yambo-libs int_modules
	@+X2DO="e2y";BASE="e2y";XLIBS="$(2Y_LIBS_LD)";$(mk_exe_nohelper)
endif


#
# YPP 
#
ypp: yambo-libs
	@+LIBS="$(YPP_LIBS)";BASE="ypp";$(mk_lib_nohelper)
	@+X2DO="ypp";BASE=ypp;XLIBS="$(YPP_MAIN_LIBS_LD)";X_ypp_LIBS="$(YPP_LIBS_LD)";$(mk_exe_nohelper)

ypp_ph: ypp yambo_ph
	@+LIBS="$(YPPPH_LIBS)";BASE="ypp_ph";$(mk_lib_nohelper)
	@+X2DO="ypp_ph";BASE=ypp_ph;XLIBS="$(YPPPH_MAIN_LIBS_LD)";X_ypp_LIBS="$(YPPPH_LIBS_LD)";$(mk_exe_nohelper)

ypp_sc: ypp yambo_sc
	@+LIBS="$(YPPSC_LIBS)";BASE="ypp_sc";$(mk_lib_nohelper)
	@+X2DO="ypp_sc";BASE=ypp_sc;XLIBS="$(YPPSC_MAIN_LIBS_LD)";X_ypp_LIBS="$(YPPSC_LIBS_LD)";$(mk_exe_nohelper)

ypp_rt: ypp yambo_rt
	@+LIBS="$(YPPRT_LIBS)";BASE="ypp_rt";$(mk_lib_nohelper)
	@+X2DO="ypp_rt";BASE=ypp_rt;XLIBS="$(YPPRT_MAIN_LIBS_LD)";X_ypp_LIBS="$(YPPRT_LIBS_LD)";$(mk_exe_nohelper)

ypp_nl: ypp_rt yambo_nl
	@+LIBS="$(YPPNL_LIBS)";BASE="ypp_nl";$(mk_lib_nohelper)
	@+X2DO="ypp_nl";BASE=ypp_nl;XLIBS="$(YPPNL_MAIN_LIBS_LD)";X_ypp_LIBS="$(YPPNL_LIBS_LD)";$(mk_exe_nohelper)

ypp_fl: ypp_nl yambo_fl
	@+LIBS="$(YPPFL_LIBS)";BASE="ypp_fl";$(mk_lib_nohelper)
	@+X2DO="ypp_fl";BASE=ypp_fl;XLIBS="$(YPPFL_MAIN_LIBS_LD)";X_ypp_LIBS="$(YPPFL_LIBS_LD)";$(mk_exe_nohelper)

#
# Cleans
#
distclean:
	@$(call clean_driver,all)
clean: 
	@$(call clean_driver,$(what))

#
#===========
# Functions
#===========

#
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
# Messages
#
define yambo_help
  $(ECHO) "\n This is the lumen project\n";
  $(ECHO) "\n Available compilation options\n";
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
   $(ECHO) -n " [fl-project]    "; for target in $(FL_PROJ); do $(ECHO) -n " $$target" ; done;$(ECHO) ;\
   $(ECHO) "\n *** Libraries ***"; \
   $(ECHO) -n " [libs]           int-libs ext-libs download";$(ECHO) ;\
   $(ECHO) -n " [int-libs]      "; for target in $(INT_LIBS); do $(ECHO) -n " $$target" ; done;$(ECHO) ;\
   $(ECHO) -n " [ext-libs]      "; for target in $(EXT_LIBS); do $(ECHO) -n " $$target" ; done;$(ECHO) ;\
   $(ECHO) "\n *** Utils ***";\
   $(ECHO) -n " [utils]         "; for target in $(UTILS); do $(ECHO) -n " $$target" ; done;$(ECHO) ;\
   $(ECHO) -n " [donwload]      "; for target in $(EXT_LIBS); do $(ECHO) -n " $$target-dl" ; done;$(ECHO) ;\
   $(ECHO)  "\n *** Cleaning ***" ;\
   $(ECHO)  " make clean               =  remove all modules except int-libs, ext-libs, and configure files.";\
   $(ECHO)  " make distclean           =  remove all modules. Complete cleaning.";\
   $(ECHO);\
  $(ECHO) "\n Brief description of the executables\n";
   $(ECHO)  "\n *** Interfaces ***\n " ; \
   $(ECHO)  " a2y =  ABINIT to Yambo interface ";\
   $(ECHO)  " p2y =  QuantumEspresso to Yambo interface ";\
   $(ECHO)  "        http://www.yambo-code.eu/wiki/index.php?title=Bulk_material:_h-BN ";\
   $(ECHO)  "\n *** Main Components***\n" ;\
   $(ECHO)  " yambo =  main Yambo code ";\
   $(ECHO)  " ypp   =  Yambo Post Processing utility ";\
   $(ECHO)  "\n *** Other projects ***\n" ;\
   $(ECHO)  " yambo_sc =  Self-consistent (COHSEX, HF, DFT) project";\
   $(ECHO)  " yambo_rt =  Real-time dynamics project";\
   $(ECHO)  "             http://www.yambo-code.eu/wiki/index.php?title=Linear_response_from_real_time_simulations";\
   $(ECHO)  " yambo_nl =  Non-linear optics project ";\
   $(ECHO)  "             http://www.yambo-code.eu/wiki/index.php?title=Tutorials#Non_linear_response";\
   $(ECHO)  " yambo_fl =  Floquet approach to non-linear optics project "
   $(ECHO)  "                                                          "
   $(ECHO)  " yambo_ph =  Electron-phonon coupling project ";\
   $(ECHO)  "             http://www.yambo-code.eu/wiki/index.php?title=Tutorials#Electron_phonon_coupling\n"
endef

#
# LIBs internal
# 
define mk_lib_nohelper
 for lib in $$LIBS; do \
   if test ! -d "$$BASE/$$lib" ; then mkdir -p "$$BASE/$$lib" ; fi ; \
   cd $$BASE/$$lib ; $(MAKE) $(MAKEFLAGS) VPATH=$(srcdir)/$$BASE/$$lib lib || { grep Error $(compdir)/log/compile_$@.log ; \
    exit 1; } ; cd $(compdir); \
 done
endef

#
# LIBs external
define mk_external_lib
 for lib in $$LIBS; do \
  if test ! -f "$(libdir)/lib$$lib.a" ; then \
   cd $$BASE/$$lib ; \
   cp $(srcdir)/$$BASE/$$lib/Makefile.loc Makefile ; \
   $(MAKE) $(MAKEFLAGS) VPATH=$(srcdir)/$$BASE/$$lib || { grep Error $(compdir)/log/compile_$@*.log ; exit 1; } ; \
   cd ../../ ; \
  fi \
 done
endef

#
# Linker
define mk_exe_nohelper
 LLIBS=" ";for lib in $$XLIBS; do if test -f $(compdir)/lib/lib_Y_$$lib.a; then LLIBS=" -l_Y_$$lib$$LLIBS" ; fi; done ; \
 for lib in $$X_ypp_LIBS; do if test -f $(compdir)/lib/lib_YPP_$$lib.a; then LLIBS=" -l_YPP_$$lib$$LLIBS" ; fi ; done ; \
 for exe in $$X2DO; do \
   cd $$BASE ; $(MAKE) $(MAKEFLAGS) VPATH=$(srcdir)/$$BASE yambo_libs="-L$(libdir) $$LLIBS" $$exe || exit 1 ; cd $(compdir); \
 done
endef

#
# CLEANING
#
define clean_driver
 $(clean_bins); \
 for folder in $(folders_list) ; do \
  EXTS="\.f90 \.o \.mk \.smod \.mod \.save \.tmp_source";WDIR="$(compdir)";\
  TARG="$$folder";MSG="$$folder";\
  $(clean_dir_driver);$(clean_lib_driver);$(clean_mod_driver); \
  for dir in $$folder/*/ ; do \
   if [ -d "$$dir" ]; then \
    TARG="$$dir";MSG="";\
    $(clean_dir_driver);$(clean_lib_driver);$(clean_mod_driver); \
   fi; \
  done; \
 done; \
 if [ -z "$(1)" ]; then \
   ACTION="clean";WDIR="$(libdir)";TARG="$(EXT_LIBS)"; \
   $(clean_ext_lib_dir); \
 fi; \
 if [ "$(1)" = "all" ] ; then \
   $(clean_archive) ;\
   EXTS="\.f90 \.o \.mk \.mod \.tmp_source";WDIR="$(libdir)";TARG="$(INT_LIBS)"; \
   $(clean_dir_driver); \
   WDIR="$(libdir)";TARG="$(INT_LIBS)"; \
   $(clean_lib_driver); \
   WDIR="$(libdir)";TARG="$(INT_LIBS)"; \
   $(clean_mod_driver); \
   ACTION="clean_all";WDIR="$(libdir)";TARG="$(EXT_LIBS)";\
   $(clean_ext_lib_dir); \
   $(clean_ext_libs_bin_and_include); \
   EXTS=".stamp";WDIR="$(libdir)";TARG="$(EXT_LIBS)";\
   $(clean_dir_driver); \
   $(clean_config); \
   $(clean_log_folder); \
 fi
endef
#
# Drivers (intermediate)
#
define clean_dir_driver
 if test -n "$$MSG"; then \
   $(ECHO) "\t[CLEANING $$MSG] Extension(s): $$EXTS" ; \
 fi; \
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
 if test -n "$$MSG"; then \
   $(ECHO) "\t[CLEANING $$MSG] Modules" ; \
 fi; \
 for dirtoclean in $$TARG; do \
  if test -f $$WDIR/$$dirtoclean/modules.list; then \
   for file in `cat $$WDIR/$$dirtoclean/modules.list`; do rm -fr $(includedir)/$$file".mod"; done; \
  fi; \
 done
endef
define clean_lib_driver
 if test -n "$$MSG"; then \
   $(ECHO) "\t[CLEANING $$MSG] Libraries" ; \
 fi; \
 for dirtoclean in $$TARG; do \
  ldir=`basename $$dirtoclean`;  \
  if test -d $$dirtoclean; then find $$dirtoclean \( -name '*'$$ldir'*.a' \) |  xargs rm -fr ; fi; \
  if test -d $$WDIR/$$dirtoclean; then find $$WDIR \( -name '*'$$ldir'*.a' \) |  xargs rm -fr ; fi; \
 done
endef
#
# Components
#
define clean_config
 $(ECHO) "\t[CLEANING] Configure, Make-related files and lists"; \
 for folder in $(folders_list) ; do \
  for dir in $$folder/*/ ; do \
   if [ -d "$$dir" ]; then \
     rm -fr $$file; \
     rm -fr $$dir/*.mk; \
   fi ; \
  done;\
 done;\
 rm -fr $(prefix)/config/stamps_and_lists/*.list;\
 rm -fr $(prefix)/config/msg_ydb;\
 rm -fr $(prefix)/config/setup;\
 rm -fr $(prefix)/config/report;\
 rm -fr $(prefix)/config/defs;   \
 rm -fr $(prefix)/bin;\
 rm -fr $(prefix)/src/yambo;\
 rm -fr $(prefix)/ypp/ypp;\
 rm -fr $(prefix)/yambo_ph/yambo_ph;\
 rm -fr $(prefix)/yambo_sc/yambo_sc;\
 rm -fr $(prefix)/yambo_rt/yambo_rt;\
 rm -fr $(prefix)/yambo_nl/yambo_nl;\
 rm -fr $(prefix)/ypp_ph/ypp_ph;\
 rm -fr $(prefix)/ypp_sc/ypp_sc;\
 rm -fr $(prefix)/ypp_rt/ypp_rt;\
 rm -fr $(prefix)/ypp_nl/ypp_nl;\
 rm -fr $(prefix)/yambo_fl/yambo_fl;\
 rm -fr $(prefix)/ypp_fl/ypp_fl;\
 rm -fr $(prefix)/p2y/p2y;\
 rm -fr $(prefix)/a2y/a2y;\
 rm -fr $(prefix)/*.log;\
 rm -fr $(prefix)/*.status;\
 rm -fr $(prefix)/autom4te.cache;\
 rm -fr $(prefix)/include/version/version.h;\
 rm -fr $(prefix)/lib/archive/Makefile;\
 rm -fr $(prefix)/yambo/wf_and_fft/sgfft.F90;\
 rm -fr $(prefix)/lib/archive/git.list
endef
define clean_bins
 $(ECHO) "\t[CLEANING] bin(s)" ;\
 for file in $(prefix)/bin/*; do \
  exe=`basename $$file`;\
  rm -f $(prefix)/bin/$$exe; \
 done
endef
define clean_ext_libs_bin_and_include
 $(ECHO) "\t[CLEANING external-libraries] bin(s) and include(s)" ; \
 rm -fr $(prefix)/lib/bin/*; \
 for elib in $(EXT_LIBS); do \
   rm -fr $(prefix)/lib/$$elib/Makefile; \
 done; \
 rm -fr $(prefix)/include/system; \
 rm -fr $(prefix)/include/branch.inc; \
 rm -fr $(prefix)/include/driver/editor.h; \
 rm -fr $(prefix)/include/headers/common/have_malloc.h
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

