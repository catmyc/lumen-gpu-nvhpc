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
 $(info Either you change your configure command to link exterally available libraries,)
 $(info or you follow instructions below to let lumen install the needed libraries)
 $(info )
 $(info To proceed with automatic compilation, you need an internet connection)
 $(info )
 $(info 1] you must have specified a path for ext-libs installation: )
 $(info $  :$$ ./configure --with-extlibs-path="$$YOUR_FULL_PATH_FOR_LIBS" )
 $(info )
 $(info 2] to see the list of libraries run, after the configure step,)
 $(info $  :$$ cat config/report | grep -- '\[C\]' | grep -v 'lib to be compiled')
 $(info )
 $(info 3] To start the automatic compilation of these libraries, run the command:)
 $(info $  :$$ make ext-libs)
 $(info )
 $(info 4] After run again the configure to link the compiled libraries:)
 $(info $  :$$ ./configure --with-extlibs-path="$$YOUR_FULL_PATH_FOR_LIBS")
 $(info )
 $(info If, after "make ext-libs", the configure in step 4 fails in linking some libraries,)
 $(info please check the files log/compile_$$libname.log and log/install_$$libname.log )
 $(info to check if the "make ext-libs" step worked properly )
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

ifeq ($(do_any_intlib),extpath_missing)
 $(info )
 $(info 1] you must have specified a path for ext-libs installation: )
 $(info $  :$$ ./configure --with-extlibs-path="$$YOUR_FULL_PATH_FOR_LIBS" )
 $(info )
 $(error Extlibs path not specified.)
endif


ifeq ($(MAKECMDGOALS),elpa)
 ifeq ($(do_elpa),yes)
 $(info )
 $(info Elpa internal compilation not coded.)
 $(info Either disable elpa or link external library.)
 $(info )
 $(error Missing elpa library)
 endif
endif
