target  =lib_Y_nloptics.a
wdir    =yambo_nl/nloptics

include ../../config/defs
include ../../config/setup

STDLOG         =../../log/compile_yambo_nl.log

objs = mod_nl_optics.o mod_NL_interfaces.o \
       NL_driver.o NL_initialize.o NL_start_and_restart.o el_density_vbands.o NL_Integrator.o \
       NL_damping.o NL_test_collisions.o \
       NL_damping.o NL_test_collisions.o DIPOLE_symmetrize.o \
       NL_Hamiltonian.o NL_output.o DIP_polarization.o NL_average_operator.o EXC_macroscopic_JGM.o \
       NL_databases_IO.o NL_build_dG_lesser.o NL_build_valence_bands.o EXP_step.o \
       NL_average_operator.o NL_current.o NL_Berry_current.o EXP_op.o INVINT_step.o RK_basestep.o \
       variables_NL.o io_NL.o  io_RT_components_V_bands.o \
       SET_defaults_nl.o \
       NL_carriers_number.o
F77_NOOPT_SRC="xerbla.o slamch.o"
FC_LOCAL_SRC="sgfft.o"
FC_NOOPT_SRC="mod_parser_m.o mod_logo.o"
ifeq ($(findstring _PGI,$(compiler)),_PGI)
   FC_NOOPT_SRC=" bz_samp_indexes.o"
endif

precomp_flags  =$(xcpp) -D_$(os)
ifeq ($(KEEPSRC),yes)
  rm_command     =
else
  rm_command     =@rm -f $*$(f90suffix)
endif
#
# Module dependencies
#
-include local_modules.dep
#
# VARIABLES
#
idriver=$(IFLAG)$(includedir)/driver $(IFLAG)$(includedir)/version
lf90include=$(IFLAG)$(includedir) $(IFLAG)$(includedir)/headers/common $(IFLAG)$(includedir)/headers/parser $(idriver)
lf90libinclude=$(iiotk) $(inetcdff) $(inetcdf) $(ipetsc) $(islepc) $(imagma) $(ielpa) $(ildiago) $(ihdf5) $(ilibxc) $(idevxlib) $(icudalib) $(ifft) $(ifutile) $(iyaml) $(idriver)
mfiles=find . -maxdepth 1 -name '*.mod'

#
# OPERATIONS
#
exe: $(objs)
	$(driver)
	$(link)
	$(modmove)
	$(bindir)
	$(PREFIX)(if test -f $(target); then mv $(target) $(exec_prefix);fi)
#
lib: $(objs) 
	$(mk_lib) 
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
define link
 $(PREFIX)(echo "$(fc) $(fcflags) $(lf90include) $(lf90libinclude) -o $(target) $(objs) $(yambo_libs) $(ext_libs)" >> $(STDLOG)  ;\
 eval $(fc) $(fcflags) $(lf90include) $(lf90libinclude) -o $(target) $(objs) $(yambo_libs) $(ext_libs) >> $(STDLOG) 2>&1;\
 $(ECHO) "\t[$(wdir)] $(target) (link)";\
 )
endef

#
# Compilation
#-------------
define c_elemental_compilation
 $(rm_command)
 $(PREFIX)(echo "$(cc) $(cflags) $(precomp_flags) $(lf90include) -c $(srcdir)/$(wdir)/$*.c" >> $(STDLOG) )
 $(PREFIX)(eval $(cc) $(cflags) $(precomp_flags) $(lf90include) -c $(srcdir)/$(wdir)/$*.c  >> $(STDLOG) 2>&1 )
 $(msg)
endef

define f77_elemental_compilation
 $(rm_command)
 $(PREFIX)(echo "$(f77) -c $(fflags) $(srcdir)/$(wdir)/$*.f"   >> $(STDLOG) )
 $(PREFIX)(eval $(f77) -c $(fflags) $(srcdir)/$(wdir)/$*.f   >> $(STDLOG) 2>&1 )
 $(msg)
endef

define f77_no_opt_elemental_compilation
 $(rm_command)
 $(PREFIX)(echo "$(f77) -c $(fuflags) $(srcdir)/$(wdir)/$*.f"  >> $(STDLOG) )
 $(PREFIX)(eval $(f77) -c $(fuflags) $(srcdir)/$(wdir)/$*.f  >> $(STDLOG) 2>&1 )
 $(msg)
endef

define F90_no_opt_elemental_compilation
 $(rm_command)
 $(PREFIX)(echo "$(fpp) $(precomp_flags) $(lf90include) $(lf90libinclude) $(srcdir)/$(wdir)/$*.F90 >> $*.tmp_source" >> $(STDLOG) )
 $(PREFIX)(eval $(fpp) $(precomp_flags) $(lf90include) $(lf90libinclude) $(srcdir)/$(wdir)/$*.F90 >> $*.tmp_source)
 $(PREFIX)($(compdir)/sbin/replacer.sh $*.tmp_source)
 $(PREFIX)(mv $*.tmp_source_space $*$(f90suffix))
 $(PREFIX)(echo "$(fc) -c $(fcuflags) $(lf90include) $(lf90libinclude) $*$(f90suffix)"  >> $(STDLOG) )
 $(PREFIX)(eval $(fc) -c $(fcuflags) $(lf90include) $(lf90libinclude) $*$(f90suffix)  >> $(STDLOG) 2>&1 )
 $(msg)
endef

define F90_local_elemental_compilation
 $(rm_command)
 $(PREFIX)(echo "$(fpp) $(precomp_flags) $*.F90 > $*$(f90suffix)" >> $(STDLOG) )
 $(PREFIX)(eval $(fpp) $(precomp_flags) $*.F90 > $*$(f90suffix) >>& $(STDLOG) 2>&1 )
 $(PREFIX)($(fc) -c $(fcflags) $(lf90include) $(lf90libinclude) $*$(f90suffix) >>& $(STDLOG) 2>&1 )
 $(msg)
endef

define F90_elemental_compilation
 $(rm_command)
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
  rm -f $(compdir)/include/$$modfname ;\
  cp $$modfile $(compdir)/include/ ;\
 done)
endef

define mk_lib
 $(PREFIX)(for object in $(objs); do if test -f $$object; then \
  echo "$(ar) $(arflags) $(target) $$object" >> $(STDLOG); \
  eval $(ar) $(arflags) $(target) $$object  >> $(STDLOG) 2>&1 ; \
 fi; done)
 $(PREFIX)(if test -f $(target); then \
  echo "mv $(target) $(libdir)" >> $(STDLOG); \
  mv $(target) $(libdir); \
  chmod u+x $(libdir)/$(target); \
  $(ECHO) "\t[$(wdir)] $(target) (lib)"; \
 fi)
endef

#
# Utils
#-------
define bindir
 $(PREFIX)if test ! -d $(exec_prefix); then mkdir $(exec_prefix);fi
endef
define msg
 $(PREFIX)($(ECHO) "\t[$(wdir)] $*" )
endef


