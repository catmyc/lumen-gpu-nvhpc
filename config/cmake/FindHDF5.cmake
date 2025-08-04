# Custom FindHDF5.cmake to locate HDF5 Fortran + HL

find_path(HDF5_INCLUDE_DIR
  NAMES hdf5.mod
  HINTS
    $ENV{HDF5_DIR}/include
    /usr/include/hdf5/openmpi
    /usr/include
    /usr/local/include
)

find_library(HDF5_FORTRAN_LIBRARY
  NAMES hdf5_fortran
  HINTS
    $ENV{HDF5_DIR}/lib
    /usr/lib/x86_64-linux-gnu/hdf5/openmpi
    /usr/lib
    /usr/local/lib
)

find_library(HDF5_LIBRARY
  NAMES hdf5
  HINTS
    $ENV{HDF5_DIR}/lib
    /usr/lib/x86_64-linux-gnu/hdf5/openmpi
    /usr/lib
    /usr/local/lib
)

find_library(HDF5_HL_LIBRARY
  NAMES hdf5_hl
  HINTS
    $ENV{HDF5_DIR}/lib
    /usr/lib/x86_64-linux-gnu/hdf5/openmpi
    /usr/lib
    /usr/local/lib
)

find_library(HDF5_HL_FORTRAN_LIBRARY
  NAMES hdf5hl_fortran
  HINTS
    $ENV{HDF5_DIR}/lib
    /usr/lib/x86_64-linux-gnu/hdf5/openmpi
    /usr/lib
    /usr/local/lib
)

include(FindPackageHandleStandardArgs)
find_package_handle_standard_args(HDF5
  REQUIRED_VARS
    HDF5_INCLUDE_DIR
    HDF5_LIBRARY
    HDF5_FORTRAN_LIBRARY
    HDF5_HL_LIBRARY
    HDF5_HL_FORTRAN_LIBRARY
)

if(HDF5_FOUND)
  set(HDF5_INCLUDE_DIRS ${HDF5_INCLUDE_DIR})
  set(HDF5_LIBRARIES
    ${HDF5_HL_FORTRAN_LIBRARY}
    ${HDF5_HL_LIBRARY}
    ${HDF5_FORTRAN_LIBRARY}
    ${HDF5_LIBRARY}
  )

  message(STATUS "Found HDF5 Fortran: ${HDF5_LIBRARIES}")
  message(STATUS "HDF5 include dir: ${HDF5_INCLUDE_DIR}")
endif()
