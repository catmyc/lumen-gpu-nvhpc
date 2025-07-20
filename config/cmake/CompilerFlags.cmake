# Compiler-specific include directories and flags
#if (CMAKE_Fortran_COMPILER_ID STREQUAL "GNU")
#  set(DEVXLIB_INCLUDE_DIR "/usr/lib/x86_64-linux-gnu/gfortran/gfortran/no_gpu/include" CACHE PATH "Path to Devxlib include directory")
#elseif (CMAKE_Fortran_COMPILER_ID STREQUAL "Intel")
#  set(DEVXLIB_INCLUDE_DIR "/usr/lib/x86_64-linux-gnu/intel/ifx/no_gpu/include/" CACHE PATH "Path to Devxlib include directory")
#endif()
