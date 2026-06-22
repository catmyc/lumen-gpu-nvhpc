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
 $(info ***  Lumen Makefile ***)
 $(info )
 $(info After the configure step, some libraries were not detected,)
 $(info and marked as "to be compiled" via the internal compilation system.)
 $(info )
 $(info To see the list of libraries run:)
 $(info $  :$$ cat config/report | grep -- '\[C\]' | grep -v 'lib to be compiled')
 $(info )
 $(info Please either start the automatic compilation of these libraries, with the command:)
 $(info $  :$$ make ext-libs)
 $(info )
 $(info or change your configure script to link exterally available libraries.)
 $(info )
 $(info After that re-run the configure and finally run :)
 $(info $  :$$ make yambo)
 $(info )
 $(info If you keep getting this message, check for errors in log/compile_$$libname.log)
 $(info )
 $(info Tip: we suggest to specify a path for ext-libs installation: )
 $(info $  :$$ ./configure --with-extlibs-path="$YOUR_FULL_PATH_FOR_LIBS" )
 $(info )
 $(error Lumen Makefile interrupted ***)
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
