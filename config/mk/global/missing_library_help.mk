#
# License-Identifier: GPL
#
# Copyright (C) 2021 The Yambo Team
#
# Authors (see AUTHORS file for details): DS
#
ifeq ($(findstring ext-libs,$(MAKECMDGOALS)),)
ifeq ($(findstring slk,$(MAKECMDGOALS)),)
ifeq ($(findstring elpa,$(MAKECMDGOALS)),)
ifeq ($(findstring lapack,$(MAKECMDGOALS)),)
ifeq ($(findstring fftw,$(MAKECMDGOALS)),)
ifeq ($(findstring fftqe,$(MAKECMDGOALS)),)
ifeq ($(findstring iotk,$(MAKECMDGOALS)),)
ifeq ($(findstring etsf,$(MAKECMDGOALS)),)
ifeq ($(findstring futile,$(MAKECMDGOALS)),)
ifeq ($(findstring yaml,$(MAKECMDGOALS)),)
ifeq ($(findstring hdf5,$(MAKECMDGOALS)),)
ifeq ($(findstring netcdf,$(MAKECMDGOALS)),)
ifeq ($(findstring libxc,$(MAKECMDGOALS)),)
ifeq ($(findstring devxlib,$(MAKECMDGOALS)),)
ifeq ($(findstring petsc,$(MAKECMDGOALS)),)
ifeq ($(findstring slepc,$(MAKECMDGOALS)),)
ifeq ($(findstring chase,$(MAKECMDGOALS)),)
ifeq ($(findstring magma,$(MAKECMDGOALS)),)
ifeq ($(findstring ldiago,$(MAKECMDGOALS)),)
ifeq ($(findstring clean,$(MAKECMDGOALS)),)
 $(info )
 $(info * * *  Lumen Makefile * * *)
 $(info )
 $(info After the configure step, some libraries were not detected,)
 $(info and marked as "to be compiled" via the internal compilation system.)
 $(info )
 $(info run "cat config/report | grep -- '\[C\]' | grep -v 'lib to be compiled'" to see the list.)
 $(info )
 $(info Please either start the automatic compilation of these libraries,)
 $(info or change your configure script to link exterally available libraries.)
 $(info )
 $(info Tip: if you opt for the automatic compilation,)
 $(info we suggest to specify a path for ext-libs installation: )
 $(info ./configure --with-extlibs-path="$YOUR_FULL_PATH_FOR_LIBS" )
 $(info make ext-libs )
 $(info )
 $(info After that re-run the configure and finally run "make yambo".)
 $(info )
 $(info If you keep getting this message, also after the "make ext-libs" step, )
 $(info check again for libraries with [C] inside config/report.)
 $(info The automatic compilation of such libraries likely failed.)
 $(info Check the files inside the log/ folder.)
 $(info )
 $(error Stopping here)
endif
endif
endif
endif
endif
endif
endif
endif
endif
endif
endif
endif
endif
endif
endif
endif
endif
endif
endif
endif
