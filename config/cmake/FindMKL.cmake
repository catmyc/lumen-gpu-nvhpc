find_library(MKL_SCALAPACK_LIBRARY mkl_scalapack_lp64)
find_library(MKL_BLACS_LIBRARY mkl_blacs_openmpi_lp64)
find_library(MKL_CORE_LIBRARY mkl_core)
find_library(MKL_SEQUENTIAL_LIBRARY mkl_sequential)
find_library(MKL_GF_LIBRARY mkl_gf_lp64)

find_package(BLAS)
find_package(LAPACK)
#find_package(FFTW)

if(MKL_FOUND)
 #
include(FindPackageHandleStandardArgs)
find_package_handle_standard_args(MKL REQUIRED_VARS
  MKL_SCALAPACK_LIBRARY
  MKL_BLACS_LIBRARY
  MKL_CORE_LIBRARY
  MKL_SEQUENTIAL_LIBRARY
  MKL_GF_LIBRARY
)

  set(MKL_LIBRARIES
    ${MKL_SCALAPACK_LIBRARY}
    ${MKL_BLACS_LIBRARY}
    ${MKL_GF_LIBRARY}
    ${MKL_SEQUENTIAL_LIBRARY}
    ${MKL_CORE_LIBRARY}
  )
  set(LA_LIBRARIES ${MKL_LIBRARIES})
  #
elseif(LAPACK_FOUND AND FFTW_FOUND)
  #message(STATUS "Using blas libs: ${BLAS_LIBRARIES}")
  #message(STATUS "Using lapack libs: ${LAPACK_LIBRARIES}")
  set(LA_LIBRARIES ${BLAS_LIBRARIES} ${LAPACK_LIBRARIES} ${FFTW_LIBRARIES})
endif()

message(STATUS "Using linear algebra libs: ${LA_LIBRARIES}")
