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
# Compilation logs: each internal log (log/compile_<name>.log, the STDLOG of the
# folder Makefiles) must contain only the last compilation, not the whole history
# since configure. In each top level make invocation the first folder using a log
# moves it to log/.<name>.started/prev and starts a new one. If nothing is written
# (nothing to recompile) the previous log is restored, so that it is replaced only
# when something is actually compiled. The log/.<name>.started folders (mkdir is
# atomic, safe with make -j) are removed when the top level make starts.
# The external libraries reset their own logs when (and only when) they are built.
#
ifeq ($(MAKELEVEL),0)
 ifneq ($(compdir),)
  $(shell rm -rf $(compdir)/log/.*.started)
 endif
endif
define log_start
 log=`sed -n 's|^STDLOG *= *.*log/compile_\(.*\)\.log *$$|\1|p' Makefile 2>/dev/null`; \
 lf=$(compdir)/log/compile_$$log.log; ld=$(compdir)/log/.$$log.started; \
 if test -n "$$log" && mkdir $$ld 2>/dev/null; then \
  if test -f $$lf; then mv $$lf $$ld/prev; fi; touch $$ld/pending; fi; \
 if test -n "$$log" && test -f $$ld/pending; then : > $$lf; fi
endef
define log_end
 if test -n "$$log" && test -f $$ld/pending; then \
  if test -s $$lf; then rm -f $$ld/pending $$ld/prev; elif test -f $$ld/prev; then cp $$ld/prev $$lf; fi; fi
endef

#
# Targets
#
ifeq ($(do_p2y),yes)
  p2y   = pw2lumen.x
endif
ifeq ($(do_e2y),yes)
  e2y   = e2y
endif
INTERFCS = abinit2lumen.x $(p2y) $(e2y)
CORE     = lumen.x lumen_pp.x $(INTERFCS)
UTILS    = help hamiltonian_libs int_modules download
CLEANS   = clean distclean
PH_PROJ  = elph.x elph_pp.x
SC_PROJ  = scf.x scf_pp.x
RT_PROJ  = tdrho.x tdrho_pp.x
NL_PROJ  = tdberry.x tdberry_pp.x
FL_PROJ  = floquet.x floquet_pp.x
# nl and fl need double precision: they are skipped by main/all in single precision
ifeq ($(strip $(double)),)
  DP_PROJ =
else
  DP_PROJ = $(NL_PROJ) $(FL_PROJ)
endif
MAIN     = $(CORE) $(PH_PROJ) $(SC_PROJ) $(RT_PROJ) $(DP_PROJ)
ALL      = $(CORE) $(PH_PROJ) $(SC_PROJ) $(RT_PROJ) $(DP_PROJ)
BROKEN   =
SCRIPTS  = ydb.pl
EXE      = $(CORE) $(PH_PROJ) $(SC_PROJ) $(RT_PROJ) $(NL_PROJ) $(FL_PROJ) $(BROKEN) $(SCRIPTS)


folders_list = src elph scf tdrho tdberry floquet lumen_pp elph_pp scf_pp tdrho_pp tdberry_pp floquet_pp abinit2lumen pw2lumen e2y int_modules hamiltonian_libs include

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
# Project folders
#===============
#
BASIC_LIBS   = driver tools modules parser memory matrices allocations linear_algebra parallel communicate output common timing Yio io $(IO_MODE) \
               xc_functionals interface stop_and_restart wf_and_fft bz_ops coulomb
# Link order (reverse of the list below): static archives are scanned once, so circular dependencies
# are handled by repeating libraries. The first four entries are linked last (after xc_functionals,
# parallel, ...) so that wf_and_fft, Yio, io, linear_algebra resolve the symbols those libraries need.
# Alternative (GNU ld/LLVM lld only, not macOS): in mk_exe_nohelper use
#   lumen_libs="-L$(libdir) -Wl,--start-group $$LLIBS -Wl,--end-group"
# and drop the repeated entries.
BASIC_LIBS_LD= io Yio linear_algebra wf_and_fft driver tools memory allocations communicate modules matrices linear_algebra parallel Yio io $(IO_MODE) io common bz_ops parser output timing \
               xc_functionals interface stop_and_restart wf_and_fft coulomb

MAIN_LIBS    = $(BASIC_LIBS) interpolate qp_control setup tddft dipoles pol_function qp acfdt bse nl_response
MAIN_LIBS_LD = $(BASIC_LIBS_LD) interpolate qp_control setup tddft dipoles pol_function qp acfdt bse nl_response

PJ_PHLIBS    = el-ph exc-ph raman interface_ph
PJ_PHLIBS_LD = $(MAIN_LIBS_LD) interface_ph el-ph exc-ph raman

HAM_LIBS    = hamiltonian common_scf_td collisions
HAM_LIBS_LD = common_scf_td hamiltonian common_scf_td collisions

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
# Project folders needed by Interfaces
#=====================================
#
2Y_LIBS_LD    = $(MAIN_LIBS_LD) int_modules stop_and_restart bz_ops

#
# LPP folders 
#===============
#
LPP_BASIC_LIBS     = LPP_modules interface qp plotting k-points symmetries bits electrons dipoles
LPP_BASIC_LIBS_LD  = LPP_modules interface qp plotting k-points symmetries bits electrons dipoles 
LPP_LIBS           = $(LPP_BASIC_LIBS) excitons post_bse
LPP_LIBS_LD        = $(LPP_BASIC_LIBS_LD) excitons post_bse
LPPSC_LIBS         = sc interface_sc
LPPSC_LIBS_LD      = $(LPP_LIBS_LD) sc interface_sc
LPPPH_LIBS         = el-ph interface_ph
LPPPH_LIBS_LD      = $(LPP_LIBS_LD) el-ph interface_ph
LPPRT_LIBS         = real_time interface_rt
LPPRT_LIBS_LD      = $(LPP_LIBS_LD) real_time interface_rt
LPPNL_LIBS         = nloptics interface_nl
LPPNL_LIBS_LD      = $(LPPRT_LIBS_LD) nloptics interface_nl
LPPFL_LIBS         = floptics interface_fl
LPPFL_LIBS_LD      = $(LPPNL_LIBS_LD) floptics interface_fl
#
# Sources needed by lumen_pp.x
#
LPP_MAIN_LIBS_LD   = $(MAIN_LIBS_LD)
LPPSC_MAIN_LIBS_LD = $(PJ_SCLIBS_LD)
LPPPH_MAIN_LIBS_LD = $(PJ_PHLIBS_LD)
LPPRT_MAIN_LIBS_LD = $(PJ_RTLIBS_LD)
LPPNL_MAIN_LIBS_LD = $(PJ_NLLIBS_LD)
LPPFL_MAIN_LIBS_LD = $(PJ_FLLIBS_LD)


.PHONY: lumen.x lumen_pp.x lumen-libs abinit2lumen.x pw2lumen.x e2y c2y hamiltonian_libs int_modules \
        elph.x scf.x tdrho.x tdberry.x floquet.x elph_pp.x scf_pp.x tdrho_pp.x tdberry_pp.x floquet_pp.x

nothing: 
	@$(call lumen_help)
help:           
	@$(call lumen_help)
interfaces:
	@for target in $(INTERFCS) ; do $(MAKE) $$target; if test ! -f "$(bindir)/$$target"; then echo "$$target build failed"; exit 1;fi ; done
core:
	@for target in $(CORE)     ; do $(MAKE) $$target; if test ! -f "$(bindir)/$$target"; then echo "$$target build failed"; exit 1;fi ; done
ph-project:
	@for target in $(PH_PROJ)  ; do $(MAKE) $$target; if test ! -f "$(bindir)/$$target"; then echo "$$target build failed"; exit 1;fi ; done
sc-project:
	@for target in $(SC_PROJ)  ; do $(MAKE) $$target; if test ! -f "$(bindir)/$$target"; then echo "$$target build failed"; exit 1;fi ; done
mag-project: 
	@for target in $(MAG_PROJ) ; do $(MAKE) $$target; if test ! -f "$(bindir)/$$target"; then echo "$$target build failed"; exit 1;fi ; done
rt-project:
	@for target in $(RT_PROJ)  ; do $(MAKE) $$target; if test ! -f "$(bindir)/$$target"; then echo "$$target build failed"; exit 1;fi ; done
nl-project: 
	@for target in $(NL_PROJ)  ; do $(MAKE) $$target; if test ! -f "$(bindir)/$$target"; then echo "$$target build failed"; exit 1;fi ; done
fl-project: 
	@for target in $(FL_PROJ)  ; do $(MAKE) $$target; if test ! -f "$(bindir)/$$target"; then echo "$$target build failed"; exit 1;fi ; done
main:
	@for target in $(MAIN)     ; do $(MAKE) $$target; if test ! -f "$(bindir)/$$target"; then echo "$$target build failed"; exit 1;fi ; done
all:
	@for target in $(ALL)      ; do $(MAKE) $$target; if test ! -f "$(bindir)/$$target"; then echo "$$target build failed"; exit 1;fi ; done
ext-libs:
	@for target in $(EXT_LIBS) ; do $(MAKE) $$target; done
int-libs:
	@for target in $(INT_LIBS) ; do $(MAKE) $$target; \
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
	@+if test "$(do_libxc)" = yes ; then LIBS="libxc" ; BASE="lib" ; $(MAKE) libxc-dl; $(mk_external_lib); fi
lapack: 
	@+if test "$(do_lapack)" = yes ; then LIBS="lapack" ; BASE="lib" ; $(MAKE) lapack-dl; $(mk_external_lib); fi
devxlib: 
	@if test "$(do_devxlib)" = yes ; then LIBS="devxlib" ; BASE="lib" ; $(MAKE) devxlib-dl; $(mk_external_lib); fi
fftw: 
	@+if test "$(do_fftw)" = yes ; then LIBS="fftw" ; BASE="lib" ; $(MAKE) fftw-dl; $(mk_external_lib); fi
fftqe: 
	@+if test "$(do_fftqe)" = yes ; then LIBS="fftqe" ; BASE="lib"; $(MAKE) fftqe-dl; $(mk_external_lib); $(mk_lib_nohelper); fi
yaml: 
	@+if test "$(do_yaml)" = yes ; then LIBS="yaml" ; BASE="lib"; $(MAKE) yaml-dl; $(mk_external_lib); fi
futile: 
	@+if test "$(do_futile)" = yes ; then LIBS="futile" ; BASE="lib"; $(MAKE) futile-dl ; $(mk_external_lib); fi
iotk: 
	@+if test "$(do_iotk)" = yes ; then LIBS="iotk" ; BASE="lib"; $(MAKE) iotk-dl; $(mk_external_lib); fi
hdf5: 
	@+if test "$(do_hdf5)" = yes ; then LIBS="hdf5" ; BASE="lib"; $(MAKE) hdf5-dl; $(mk_external_lib); fi
netcdf: hdf5
	@+if test "$(do_netcdf)" = yes ; then LIBS="netcdf"; BASE="lib"; $(MAKE) netcdf-dl ; $(mk_external_lib); fi
netcdff: netcdf
	@+if test "$(do_netcdf)" = yes ; then LIBS="netcdff" ; BASE="lib"; $(MAKE) netcdff-dl ; $(mk_external_lib); fi
etsf_io: 
	@+if test "$(do_etsf)" = yes ; then LIBS="etsf_io" ; BASE="lib"; $(MAKE) etsf_io-dl ; $(mk_external_lib); fi
chase: scalapack
	@if test "$(do_chase)" = yes ; then LIBS="chase" ; BASE="lib"; $(MAKE) chase-dl; $(mk_external_lib); fi
scalapack: lapack
	@if test "$(do_slk)" = yes ; then LIBS="scalapack" ; BASE="lib"; $(MAKE) scalapack-dl ; $(mk_external_lib); fi
elpa: scalapack
	@if test "$(do_elpa)" = yes ; then LIBS="elpa" ; BASE="lib"; $(MAKE) elpa-dl ; $(mk_external_lib); fi
magma: lapack
	@if test "$(do_magma)" = yes ; then LIBS="magma" ; BASE="lib"; $(MAKE) magma-dl ; $(mk_external_lib); fi
petsc:
	@if test "$(do_petsc)" = yes ; then LIBS="petsc" ; BASE="lib"; $(MAKE) petsc-dl; $(mk_external_lib); fi
slepc: petsc
	@if test "$(do_slepc)" = yes ; then LIBS="slepc" ; BASE="lib"; $(MAKE) slepc-dl; $(mk_external_lib); fi
ldiago: scalapack elpa
	@if test "$(do_ldiago)" = yes ; then LIBS="ldiago" ; BASE="lib"; $(MAKE) ldiago-dl; $(mk_external_lib); fi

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
# Lumen
#
# lumen-libs: external and internal libraries needed by lumen.x and by all the other executables
# (no linking of the lumen.x executable, which is done only for the lumen.x target)
lumen-libs:
	@$(MAKE) ext-libs
	@$(MAKE) int-libs
	@+LIBS="$(MAIN_LIBS)";BASE="src";$(mk_lib_nohelper)

lumen.x: lumen-libs
	@+X2DO="lumen.x";BASE=src;XLIBS="$(MAIN_LIBS_LD)";$(mk_exe_nohelper)

elph.x: lumen-libs
	@+LIBS="$(PJ_PHLIBS)";BASE="elph";$(mk_lib_nohelper)
	@+X2DO="elph.x";BASE=elph;XLIBS="$(PJ_PHLIBS_LD)";$(mk_exe_nohelper)

hamiltonian_libs: lumen-libs
	@+LIBS="$(HAM_LIBS)";BASE="hamiltonian_libs";$(mk_lib_nohelper)

scf.x: hamiltonian_libs
	@+LIBS="$(PJ_SCLIBS)";BASE="scf";$(mk_lib_nohelper)
	@+X2DO="scf.x";BASE=scf;XLIBS="$(PJ_SCLIBS_LD)";$(mk_exe_nohelper)

tdrho.x: hamiltonian_libs
	@+LIBS="$(PJ_RTLIBS)";BASE="tdrho";$(mk_lib_nohelper)
	@+X2DO="tdrho.x";BASE=tdrho;XLIBS="$(PJ_RTLIBS_LD)";$(mk_exe_nohelper)

ifeq ($(strip $(double)),)
tdberry.x floquet.x tdberry_pp.x floquet_pp.x:
	@echo "$@ needs a double-precision build: reconfigure with --enable-dp"; exit 1
else
tdberry.x: tdrho.x
	@+LIBS="$(PJ_NLLIBS)";BASE="tdberry";$(mk_lib_nohelper)
	@+X2DO="tdberry.x";BASE=tdberry;XLIBS="$(PJ_NLLIBS_LD)";$(mk_exe_nohelper)

floquet.x: tdberry.x scf.x
	@+LIBS="$(PJ_FLLIBS)";BASE="floquet";$(mk_lib_nohelper)
	@+X2DO="floquet.x";BASE=floquet;XLIBS="$(PJ_FLLIBS_LD)";$(mk_exe_nohelper)
endif


#
# Interfaces 
#
int_modules:
	@+LIBS="int_modules";BASE="./";$(mk_lib_nohelper)

a2y_deps=lumen-libs int_modules
ifeq ($(do_a2y_gkkp),yes)
a2y_deps=lumen-libs int_modules elph.x
endif
ifeq ($(do_a2y),yes)
abinit2lumen.x: $(a2y_deps)
	@+X2DO="abinit2lumen.x";BASE="abinit2lumen";XLIBS="$(2Y_LIBS_LD)";$(mk_exe_nohelper)
endif

ifeq ($(do_p2y),yes)
pw2lumen.x: lumen-libs int_modules
	@+X2DO="pw2lumen.x";BASE="pw2lumen";XLIBS="$(2Y_LIBS_LD)";$(mk_exe_nohelper)
endif

ifeq ($(do_e2y),yes)
e2y: lumen-libs int_modules
	@+X2DO="e2y";BASE="e2y";XLIBS="$(2Y_LIBS_LD)";$(mk_exe_nohelper)
endif


#
# LPP 
#
lumen_pp.x: lumen-libs
	@+LIBS="$(LPP_LIBS)";BASE="lumen_pp";$(mk_lib_nohelper)
	@+X2DO="lumen_pp.x";BASE=lumen_pp;XLIBS="$(LPP_MAIN_LIBS_LD)";X_pp_LIBS="$(LPP_LIBS_LD)";$(mk_exe_nohelper)

elph_pp.x: lumen_pp.x elph.x
	@+LIBS="$(LPPPH_LIBS)";BASE="elph_pp";$(mk_lib_nohelper)
	@+X2DO="elph_pp.x";BASE=elph_pp;XLIBS="$(LPPPH_MAIN_LIBS_LD)";X_pp_LIBS="$(LPPPH_LIBS_LD)";$(mk_exe_nohelper)

scf_pp.x: lumen_pp.x scf.x
	@+LIBS="$(LPPSC_LIBS)";BASE="scf_pp";$(mk_lib_nohelper)
	@+X2DO="scf_pp.x";BASE=scf_pp;XLIBS="$(LPPSC_MAIN_LIBS_LD)";X_pp_LIBS="$(LPPSC_LIBS_LD)";$(mk_exe_nohelper)

tdrho_pp.x: lumen_pp.x tdrho.x
	@+LIBS="$(LPPRT_LIBS)";BASE="tdrho_pp";$(mk_lib_nohelper)
	@+X2DO="tdrho_pp.x";BASE=tdrho_pp;XLIBS="$(LPPRT_MAIN_LIBS_LD)";X_pp_LIBS="$(LPPRT_LIBS_LD)";$(mk_exe_nohelper)

ifneq ($(strip $(double)),)
tdberry_pp.x: tdrho_pp.x tdberry.x
	@+LIBS="$(LPPNL_LIBS)";BASE="tdberry_pp";$(mk_lib_nohelper)
	@+X2DO="tdberry_pp.x";BASE=tdberry_pp;XLIBS="$(LPPNL_MAIN_LIBS_LD)";X_pp_LIBS="$(LPPNL_LIBS_LD)";$(mk_exe_nohelper)

floquet_pp.x: tdberry_pp.x floquet.x
	@+LIBS="$(LPPFL_LIBS)";BASE="floquet_pp";$(mk_lib_nohelper)
	@+X2DO="floquet_pp.x";BASE=floquet_pp;XLIBS="$(LPPFL_MAIN_LIBS_LD)";X_pp_LIBS="$(LPPFL_LIBS_LD)";$(mk_exe_nohelper)
endif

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
  $(MAKE) -f Makefile.loc all ; \
 else \
  $(MAKE) -f Makefile.loc $$LIB2DO ; \
 fi
endef

#
# Messages
#
define lumen_help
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
   $(ECHO)  " abinit2lumen.x =  ABINIT to Lumen interface ";\
   $(ECHO)  " pw2lumen.x     =  QuantumEspresso to Lumen interface ";\
   $(ECHO)  "\n *** Main Components***\n" ;\
   $(ECHO)  " lumen.x    =  main Lumen code ";\
   $(ECHO)  " lumen_pp.x =  Lumen Post Processing utility ";\
   $(ECHO)  "\n *** Other projects (xxx_pp.x are the post-processing tools) ***\n" ;\
   $(ECHO)  " scf.x     =  Self-consistent (COHSEX, HF, DFT) project";\
   $(ECHO)  " tdrho.x   =  Real-time dynamics project";\
   $(ECHO)  " tdberry.x =  Non-linear optics project ";\
   $(ECHO)  " floquet.x =  Floquet approach to non-linear optics project "
   $(ECHO)  "                                                          "
   $(ECHO)  " elph.x    =  Electron-phonon coupling project ";
endef

#
# LIBs internal
# 
define mk_lib_nohelper
 for lib in $$LIBS; do \
   if test ! -d "$$BASE/$$lib" ; then mkdir -p "$$BASE/$$lib" ; fi ; \
   cd $$BASE/$$lib ; $(log_start) ; $(MAKE) VPATH=$(srcdir)/$$BASE/$$lib lib || { $(log_end) ; \
    grep -A3 Error $$lf ; exit 1; } ; $(log_end) ; cd $(compdir); \
 done
endef

#
# LIBs external
define mk_external_lib
 for lib in $$LIBS; do \
  if test ! -f "$(libdir)/lib$$lib.a" ; then \
   cd $$BASE/$$lib ; \
   cp $(srcdir)/$$BASE/$$lib/Makefile.loc Makefile ; \
   $(MAKE) VPATH=$(srcdir)/$$BASE/$$lib || { grep Error $(compdir)/log/compile_$@*.log ; exit 1; } ; \
   cd ../../ ; \
  fi \
 done
endef

#
# Linker
define mk_exe_nohelper
 LLIBS=" ";for lib in $$XLIBS; do if test -f $(compdir)/lib/lib_L_$$lib.a; then LLIBS=" -l_L_$$lib$$LLIBS" ; fi; done ; \
 for lib in $$X_pp_LIBS; do if test -f $(compdir)/lib/lib_LPP_$$lib.a; then LLIBS=" -l_LPP_$$lib$$LLIBS" ; fi ; done ; \
 for exe in $$X2DO; do \
   cd $$BASE ; $(log_start) ; $(MAKE) VPATH=$(srcdir)/$$BASE lumen_libs="-L$(libdir) $$LLIBS" $$exe || { $(log_end) ; exit 1; } ; \
   $(log_end) ; cd $(compdir); \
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
 rm -fr $(prefix)/src/lumen.x;\
 rm -fr $(prefix)/lumen_pp/lumen_pp.x;\
 rm -fr $(prefix)/elph/elph.x;\
 rm -fr $(prefix)/scf/scf.x;\
 rm -fr $(prefix)/tdrho/tdrho.x;\
 rm -fr $(prefix)/tdberry/tdberry.x;\
 rm -fr $(prefix)/floquet/floquet.x;\
 rm -fr $(prefix)/elph_pp/elph_pp.x;\
 rm -fr $(prefix)/scf_pp/scf_pp.x;\
 rm -fr $(prefix)/tdrho_pp/tdrho_pp.x;\
 rm -fr $(prefix)/tdberry_pp/tdberry_pp.x;\
 rm -fr $(prefix)/floquet_pp/floquet_pp.x;\
 rm -fr $(prefix)/pw2lumen/pw2lumen.x;\
 rm -fr $(prefix)/abinit2lumen/abinit2lumen.x;\
 rm -fr $(prefix)/*.log;\
 rm -fr $(prefix)/*.status;\
 rm -fr $(prefix)/autom4te.cache;\
 rm -fr $(prefix)/include/version/version.h;\
 rm -fr $(prefix)/lib/archive/Makefile;\
 rm -fr $(prefix)/src/wf_and_fft/sgfft.F90;\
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

