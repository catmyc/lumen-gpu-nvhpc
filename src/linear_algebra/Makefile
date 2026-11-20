#
# Warning: this makefile is generated via the script sbin/developer_tools/generate_makefiles.sh
# Any dire change in the file will be lost.
# Please edit the generation script or the reference file config/makefileref
#
target  =lib_L_linear_algebra.a
wdir    =src/linear_algebra

include ../../config/defs
include ../../config/setup

STDLOG         =../../log/compile_lumen.log

ifeq ($(scalapack),-D_SCALAPACK)
  SLK_objs = \
  SLK_ORTHO_group.o \
  SLK_ORTHO_init.o \
  SLK_setup.o \
  PARALLEL_inversion.o \
  PARALLEL_HERMITIAN_diago.o \
  PARALLEL_HERMITIAN_diagd.o \
  PARALLEL_HERMITIAN_diagx.o \
  PARALLEL_HERMITIAN_diagr.o \
  PARALLEL_lin_system.o \
  PARALLEL_M_by_M.o \
  PARALLEL_M_by_V.o \
  SLK_tools.o 
endif

ifeq ($(slepc),-D_SLEPC)
  SLEPC_objs = MATRIX_slepc.o 
endif

ifeq ($(chase),-D_CHASE)
  CHASE_objs = \
  SERIAL_HERMITIAN_chase.o \
  SERIAL_PSEUDOHERM_chase.o
  ifeq ($(scalapack),-D_SCALAPACK)
    CHASE_objs += PARALLEL_HERMITIAN_chase.o PARALLEL_PSEUDOHERM_chase.o
  endif
endif

ifeq ($(findstring _GPU,$(gpu)),_GPU)
ifeq ($(findstring _PGI,$(compiler)),_PGI)
  GPU_objs = SERIAL_lin_system_gpu.o
endif
endif

objs = \
mod_wrapper.o \
mod_wrapper_omp.o \
mod_linear_algebra.o \
LINEAR_ALGEBRA_driver.o \
SERIAL_SVD.o \
SERIAL_inversion.o \
SERIAL_diago.o \
SERIAL_HERMITIAN_diago.o \
SERIAL_HERMITIAN_diagx.o \
SERIAL_lin_system.o \
$(SLK_objs) \
$(CHASE_objs) \
$(SLEPC_objs) \
$(GPU_objs)
F77_NOOPT_SRC="xerbla.o slamch.o"
FC_LOCAL_SRC="sgfft.o"
FC_NOOPT_SRC="mod_parser_m.o mod_logo.o"
ifeq ($(findstring _PGI,$(compiler)),_PGI)
   FC_NOOPT_SRC=" bz_samp_indexes.o"
endif

precomp_flags  =$(xcpp) -D_$(os)
#
# Module dependencies
#
-include local_modules.dep
#
# VARIABLES
#
idriver=$(IFLAG)$(includedir)/driver $(IFLAG)$(includedir)/version
lf90include=$(IFLAG)$(includedir) $(IFLAG)$(includedir)/headers/common $(IFLAG)$(includedir)/headers/parser $(idriver)
lf90libinclude=$(iiotk) $(inetcdff) $(inetcdf) $(ipetsc) $(islepc) $(imagma) $(ichase) $(ielpa) $(ildiago) $(ihdf5) $(ilibxc) $(idevxlib) $(icudalib) $(ifft) $(ifutile) $(iyaml) $(idriver)

#
# OPERATIONS
#
ifeq ($(suffix $(target)),.a)
# library folder: the archive is the file target, rebuilt only if some object is newer
$(target): $(objs)
	$(mk_lib)
else
# executable folder: relinked only if an object or one of the yambo libraries is newer
lumen_lib_files=$(patsubst -l%,$(libdir)/lib%.a,$(filter -l_L_% -l_LPP_%,$(lumen_libs)))
$(target): $(objs) $(lumen_lib_files)
	$(mk_exe)
endif
#
exe: $(target)
#
lib: $(target)
	$(mk_lib_links)
	$(modmove)

#
# Sources that do not want optimization
#
$(F77_NOOPT_SRC):
	$(f77_no_opt_elemental_compilation)
$(FC_NOOPT_SRC):
	$(F90_no_opt_elemental_compilation)

#
# Special sources
#
$(FC_LOCAL_SRC):
	$(F90_local_elemental_compilation)

#
# Suffixes
#
.SUFFIXES: .F90 .f90 .c .f .o .a

#
# Rules
#
.F90.o:
	$(F90_elemental_compilation)
.f.o:
	$(f77_elemental_compilation)
.c.o:
	$(c_elemental_compilation)

#
# Linking
#---------
define mk_exe
 $(PREFIX)(echo "$(fc) $(fcflags) $(lf90include) $(lf90libinclude) -o $(target) $(objs) $(lumen_libs) $(ext_libs)" >> $(STDLOG); \
  eval $(fc) $(fcflags) $(lf90include) $(lf90libinclude) -o $(target) $(objs) $(lumen_libs) $(ext_libs) || exit 1; \
  if test ! -d $(exec_prefix); then mkdir $(exec_prefix); fi; \
  if test ! -L $(exec_prefix)/$(target); then ln -s $$(pwd)/$(target) $(exec_prefix); fi; \
  $(ECHO) "\t[$(wdir)] $(target) (link)" )
endef

#
# Compilation
#-------------
define c_elemental_compilation
 $(PREFIX)(echo "$(cc) $(cflags) $(precomp_flags) $(lf90include) -c $(srcdir)/$(wdir)/$*.c" >> $(STDLOG) )
 $(PREFIX)(eval $(cc) $(cflags) $(precomp_flags) $(lf90include) -c $(srcdir)/$(wdir)/$*.c  >> $(STDLOG) 2>&1 )
 $(msg)
endef

define f77_elemental_compilation
 $(PREFIX)(echo "$(f77) -c $(fflags) $(srcdir)/$(wdir)/$*.f"   >> $(STDLOG) )
 $(PREFIX)(eval $(f77) -c $(fflags) $(srcdir)/$(wdir)/$*.f   >> $(STDLOG) 2>&1 )
 $(msg)
endef

define f77_no_opt_elemental_compilation
 $(PREFIX)(echo "$(f77) -c $(fuflags) $(srcdir)/$(wdir)/$*.f"  >> $(STDLOG) )
 $(PREFIX)(eval $(f77) -c $(fuflags) $(srcdir)/$(wdir)/$*.f  >> $(STDLOG) 2>&1 )
 $(msg)
endef

define F90_no_opt_elemental_compilation
 $(PREFIX)(echo "$(fpp) $(precomp_flags) $(lf90include) $(lf90libinclude) $(srcdir)/$(wdir)/$*.F90 >> $*.tmp_source" >> $(STDLOG) )
 $(PREFIX)(eval $(fpp) $(precomp_flags) $(lf90include) $(lf90libinclude) $(srcdir)/$(wdir)/$*.F90 >> $*.tmp_source)
 $(PREFIX)($(compdir)/sbin/replacer.sh $*.tmp_source)
 $(PREFIX)(mv $*.tmp_source_space $*$(f90suffix))
 $(PREFIX)(echo "$(fc) -c $(fcuflags) $(lf90include) $(lf90libinclude) $*$(f90suffix)"  >> $(STDLOG) )
 $(PREFIX)(eval $(fc) -c $(fcuflags) $(lf90include) $(lf90libinclude) $*$(f90suffix)  >> $(STDLOG) 2>&1 )
 $(msg)
endef

define F90_local_elemental_compilation
 $(PREFIX)(echo "$(fpp) $(precomp_flags) $*.F90 > $*$(f90suffix)" >> $(STDLOG) )
 $(PREFIX)(eval $(fpp) $(precomp_flags) $*.F90 > $*$(f90suffix) >>& $(STDLOG) 2>&1 )
 $(PREFIX)($(fc) -c $(fcflags) $(lf90include) $(lf90libinclude) $*$(f90suffix) >>& $(STDLOG) 2>&1 )
 $(msg)
endef

define F90_elemental_compilation
 $(PREFIX)(echo "$(fpp) $(precomp_flags) $(lf90include) $(lf90libinclude) $(srcdir)/$(wdir)/$*.F90 >> $*.tmp_source" >> $(STDLOG) )
 $(PREFIX)(eval $(fpp) $(precomp_flags) $(lf90include) $(lf90libinclude) $(srcdir)/$(wdir)/$*.F90 > $*.tmp_source)
 $(PREFIX)($(compdir)/sbin/replacer.sh $*.tmp_source)
 $(PREFIX)(mv $*.tmp_source_space $*$(f90suffix))
 $(PREFIX)(echo "$(fc) -c $(fcflags) $(lf90include) $(lf90libinclude) $*$(f90suffix)"  >> $(STDLOG))
 $(PREFIX)(eval $(fc) -c $(fcflags) $(lf90include) $(lf90libinclude) $*$(f90suffix)  >> $(STDLOG) 2>&1)
 $(msg)
endef

define modmove
 $(PREFIX)(MODS=`find $(compdir)/$(wdir) -name '*.mod'`;\
 for modfile in $$MODS ; do \
  modfname=`basename $$modfile` ;\
  if test ! -L $(compdir)/include/$$modfname; then \
  ln -s $$modfile $(compdir)/include/ ;\
  fi; \
 done)
endef

define mk_lib
 $(PREFIX)(rm -f $(target); for object in $(objs); do if test -f $$object; then \
   echo "$(ar) -c $(arflags) $(target) $$object" >> $(STDLOG); \
   eval $(ar) -c $(arflags) $(target) $$object; \
  fi; done; \
  $(ECHO) "\t[$(wdir)] $(target) (lib)" )
endef

define mk_lib_links
 $(PREFIX)(if test -f $(target) && test ! -L $(libdir)/$(target); then \
   echo "ln -s $$(pwd)/$(target) $(libdir)" >> $(STDLOG); \
   ln -s $$(pwd)/$(target) $(libdir); \
   chmod u+x $(target); \
  fi )
endef

#
# Utils
#-------
define msg
 $(PREFIX)($(ECHO) "\t[$(wdir)] $*" )
endef


