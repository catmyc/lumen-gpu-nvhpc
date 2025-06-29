#
include $(compdir)/config/mk/local/defs.mk
include $(compdir)/config/mk/defs.mk
#
# SETUP
#
include $(compdir)/config/setup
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
include $(compdir)/config/mk/local/operations.mk
#
# RULES
#
include $(compdir)/config/mk/local/rules.mk
#
# FUNCTIONS
#
include $(compdir)/config/mk/local/functions.mk
#
