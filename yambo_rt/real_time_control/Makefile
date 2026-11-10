#
# Warning: this makefile is generated via the script sbin/developer_tools/generate_makefiles.sh
# Any dire change in the file will be lost.
# Please edit the generation script or the reference file config/makefileref
#
target  =lib_Y_real_time_control.a
wdir    =yambo_rt/real_time_control

include ../../config/defs
include ../../config/setup

STDLOG         =../../log/compile_yambo_rt.log

objs = \
mod_RT_lifetimes.o \
mod_RT_occupations.o \
mod_real_time.o \
mod_RT_control.o \
mod_RT_iterative.o \
mod_RT_operations.o \
mod_RT_output.o \
io_RT_components.o \
io_RT_components_G_lesser.o \
io_RT_components_header.o \
io_RT_components_OBS.o \
io_RT_components_Reference.o \
io_RT_components_TIME_points.o \
io_RT_components_V_bands.o \
variables_RT_static.o \
variables_RT_dynamic.o \
External_corrections_rt.o \
       RT_alloc.o RT_free.o RT_Dynamics_is_over.o RT_RESTART_database_copy.o $(debug_objs) RT_do_it.o RT_current_AND_polarization.o \
       RT_Lifetimes_merge_intra_k.o RT_Lifetimes_merge_inter_k.o RT_Lifetimes_merge_driver.o \
       RT_output_INIT.o RT_output.o RT_databases_IO.o COLLISIONS_compose_rt.o \
       RT_Observables.o RT_mean_lifetimes_and_temperatures.o RT_average_operator.o RT_occupations_FIT.o \
       RT_carriers_object.o RT_k_grid.o RT_apply.o RT_small_a.o INTERPOLATION_driver_seed_rt.o \
       RT_interpolation_driver.o RT_interpolation_doit_and_transfer.o \
       RT_update_TIME_CONF_descriptions.o Fermi_fnc_fit.o \
       RT_entropy.o RT_carriers_number.o RT_carriers_temperature.o RT_energy_components.o  RT_output_and_IO_driver.o \
       RT_Fluence_and_PI_kind.o RT_Rabi_frequency.o RT_Rabi_frequency_ALL_and_print.o RT_field_from_file.o K_set_bands_ranges_rt.o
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
yambo_lib_files=$(patsubst -l%,$(libdir)/lib%.a,$(filter -l_Y_% -l_YPP_%,$(yambo_libs)))
$(target): $(objs) $(yambo_lib_files)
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
 $(PREFIX)(echo "$(fc) $(fcflags) $(lf90include) $(lf90libinclude) -o $(target) $(objs) $(yambo_libs) $(ext_libs)" >> $(STDLOG); \
  eval $(fc) $(fcflags) $(lf90include) $(lf90libinclude) -o $(target) $(objs) $(yambo_libs) $(ext_libs) || exit 1; \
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


