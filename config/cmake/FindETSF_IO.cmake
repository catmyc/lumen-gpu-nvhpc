# config/cmake/FindETSF_IO.cmake

find_path(ETSF_IO_INCLUDE_DIR
  NAMES etsf_io.mod
  HINTS ENV ETSF_IO_DIR
        ${CMAKE_PREFIX_PATH}
  PATH_SUFFIXES include
)

find_library(ETSF_IO_LIBRARY
  NAMES etsf_io
  HINTS ENV ETSF_IO_DIR
        ${CMAKE_PREFIX_PATH}
  PATH_SUFFIXES lib
)

include(FindPackageHandleStandardArgs)
find_package_handle_standard_args(ETSF_IO REQUIRED_VARS ETSF_IO_INCLUDE_DIR ETSF_IO_LIBRARY)

if(ETSF_IO_FOUND)
  set(ETSF_IO_INCLUDE_DIRS ${ETSF_IO_INCLUDE_DIR})
  set(ETSF_IO_LIBRARIES ${ETSF_IO_LIBRARY})

  message(STATUS "Found ETSF_IO Fortran: ${ETSF_IO_LIBRARY}")
  message(STATUS "ETSF_IO include dir: ${ETSF_IO_INCLUDE_DIR}")
endif()