# Steps to tests and compile with cmake the yambo executable

The following commands need to be run to compile the yambo, p2y, a2y, c2y executables
0) run `.configure` to setup header files.
1) `mkdir -p build && cd build`
2) `cmake -DCMAKE_Fortran_COMPILER=mpif90 -DCMAKE_C_COMPILER=mpicc  -DQE_FFTW_VENDOR=Internal ../ `
3) `make -j 8 VERBOSE=1`


# CMake structure
CMake files are in all the folders that needs to be compiled

`config/cmake/*cmake` contain helper files for the cmake compilation

# Specify from CLI NETCDF and similar libraries
cmake -DNETCDF_ROOT=/opt/netcdf -DHDF5_ROOT=/opt/hdf5 -DIOTK_ROOT=/opt/iotk ...


# Questions
- Is math77 a non-standard library that cannot be automatically found?
- Need local liblocal.a
- libslatec can be compiled as qe_pseudo
- Need slatec object
- Need copy /codes/lumen/lib/external/gfortran/mpifort/no_gpu/lib/libydiago.a.
/root/codes/lumen/lib/lib_Y_io_parallel.a 
/root/codes/lumen/lib/lib_Y_bse.a