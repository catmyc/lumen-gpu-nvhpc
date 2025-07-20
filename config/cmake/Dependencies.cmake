# Find modules

find_package(FFTW)
if(WITH_MKL)
  find_package(MKL REQUIRED)
endif()
find_package(ETSF_IO)
find_package(PETSC)
find_package(SLEPC)
find_package(NetCDF)
find_package(IOTK)
find_package(HDF5)
find_package(Libxc)
find_package(DevXlib)
find_package(MPI)
find_package(OpenMP)
if(WITH_DEVXLIB)
  find_package(DevXlib)
endif()

set(OPTIONAL_DEPENDENCIES
ETSF_IO
PETSC
SLEPC
#NetCDF
IOTK
#HDF5
#Libxc
#DevXlib
MPI
OpenMP
)
