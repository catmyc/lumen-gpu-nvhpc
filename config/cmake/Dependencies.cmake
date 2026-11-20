# Find modules
cmake_policy(SET CMP0144 NEW)

if(ENABLE_MPI)
	find_package(MPI REQUIRED)
endif()

if(ENABLE_OPENMP)
	find_package(OpenMP REQUIRED)
endif()

find_package(FFTW)
if(WITH_MKL)
  find_package(MKL REQUIRED)
else()
  find_package(BLAS REQUIRED)
  find_package(LAPACK REQUIRED)
  set(LA_LIBRARIES ${LAPACK_LIBRARIES} ${BLAS_LIBRARIES})
  message(STATUS "Using linear algebra libs: ${LA_LIBRARIES}")
endif()
find_package(ETSF_IO)
find_package(PETSC)
find_package(SLEPC)
find_package(NetCDF)
find_package(IOTK)
find_package(HDF5)
find_package(Libxc)
find_package(DevXlib)
if(WITH_DEVXLIB)
  find_package(DevXlib)
endif()

include(config/cmake/FindSystemLibs.cmake)

set(OPTIONAL_DEPENDENCIES
ETSF_IO
PETSC
SLEPC
#NetCDF
IOTK
#HDF5
#Libxc
#DevXlib
)
