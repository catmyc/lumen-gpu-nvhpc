#
# Warning: this makefile is generated via the script sbin/developer_tools/generate_makefiles.sh
# Any dire change in the file will be lost.
# Please edit the generation script or the reference file config/makefileref
#
target  =lib_L_parallel.a
wdir    =src/parallel

include ../../config/defs
include ../../config/setup

STDLOG         =../../log/compile_lumen.log

objs =  check_for_a_redundant_IO.o \
        PARALLEL_live_message.o PARALLEL_set_the_active_structures.o PARALLEL_check_phase_space.o \
        PARALLEL_Transitions_grouping.o PARALLEL_add_Q_to_K_list.o PARALLEL_minimal_index_from_overlaping.o \
        PARALLEL_get_ENVIRONMENT_structure.o PARALLEL_get_user_structure.o PARALLEL_assign_chains_and_COMMs.o \
        SLK_communicators.o \
        PARALLEL_SETUP_K_scheme.o \
        PARALLEL_PAR_to_PAR_comms_init.o PARALLEL_assign_LA_COMMs.o PARALLEL_WF_index.o PARALLEL_SND_RCV_plan.o \
        PARALLEL_structure.o PARALLEL_build_up_child_INTER_chains.o \
        PARALLEL_distribute_BZk_using_IBZk.o \
        PARALLEL_global_BZINDX.o \
        PARALLEL_global_defaults.o PARALLEL_global_reset.o PARALLEL_global_dimensions.o \
        PARALLEL_global_Response_G.o PARALLEL_global_Self_Energy.o PARALLEL_global_Response_T.o PARALLEL_global_Response_T_transitions.o \
        PARALLEL_global_Response_IO.o PARALLEL_global_DIPOLES.o \
        PARALLEL_global_indexes.o PARALLEL_global_NL_Response.o \
        PARALLEL_index.o PARALLEL_WF_distribute.o \
        PARALLEL_Haydock_VEC_COMMs.o PARALLEL_FREQS_setup.o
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


