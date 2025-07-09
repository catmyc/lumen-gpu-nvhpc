# Steps to tests and compile with cmake the lumen executable

The following commands need to be run to compile the yambo, p2y, a2y, c2y executables
0) run `.configure` to setup header files in a clean source
1) `mkdir -p build && cd build`
2) `cmake -DCMAKE_Fortran_COMPILER=mpif90 -DCMAKE_C_COMPILER=mpicc  -DQE_FFTW_VENDOR=Internal ../ `
3) `make -j 8 VERBOSE=1`

# CMake options for libraries and more (step 2)
Examples
`-DCMAKE_Fortran_COMPILER=mpif90 -DCMAKE_C_COMPILER=mpicc \
`-DNETCDF_ROOT=/opt/netcdf`
`-DHDF5_ROOT=/opt/hdf5`
`-DIOTK_ROOT=/opt/iotk`
`-DBLAS_blas_LIBRARY=/usr/lib/libblas.a`
`-DLAPACK_lapack_LIBRARY=/usr/lib/liblapack.a`
`-DFFTW_ROOT=/opt/fftw`
`-DNETCDF_ROOT=/opt/netcdf`
`-DLIBXC_ROOT=/opt/libxc`
`-DDEVXLIB_ROOT=$YAMBO_LIBS/no_gpu`

An example of the command is provided in `config/cmake/compile_cmake.sh_example`


# CMake structure
- The main CMake file is `CMakeLists.txt` in the main folder.
- The main CMake file defines some variables and also calls a set of CMake files inside `config/cmake/\*.cmake`. Helper files for the cmake compilation
- For each executable there is a dedicated folder, with a second CMake file, i.e. `yambo/CMakeLists.txt` which defines the subroutines to be compiled
- Inside each subdirectory to be compiled there is another CMake file, i.e. `src/bse/CMakeLists.txt` with the list of files plus extra rules


# Warnings
- camke must be used starting from a clean sorce folder (If you compile yambo with the standard approach and then try to recompile with `cmake` you have to either ensure consistency between compilations options or it will crash as `cmake` will find different versions of the same `\*.mod` and libraries files.)
- every time you restart the procedure, create a new `build` folder
- to fix handling of pre-processor flags to define different lists for

# More
- There are few non-stadard libraries which cannot be easily found and are provided directly inside the source:
  `math77 qe_pseudo slatec` plus ` intla` (optional, prevously called local, now needed only in specific cases)
- The ldiago library is configured as external, and can be linked.
  However, in practice it often needs to be re-compiled by yambo. This is not, at present, avaialble with cmake.
  It needs to be compiled with auto-tools and then provided for linking, via $YAMBO_LIBS/no_gpu/lib/libydiago.a.
  This requires ScaLapack and Blacs (plus ELPA optional)

# Compilation options

`-DWITH_DOUBLE_PRECISION=ON`