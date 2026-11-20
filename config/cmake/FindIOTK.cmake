# FindIOTK.cmake - Find the IOTK library and module

find_path(IOTK_INCLUDE_DIR
  NAMES iotk_module.mod iotk.h
  HINTS ENV IOTK_DIR ${CMAKE_PREFIX_PATH}
  /usr/lib/x86_64-linux-gnu/gfortran/gfortran/include/
  PATH_SUFFIXES include
)

find_library(IOTK_LIBRARY
  NAMES iotk libiotk
  HINTS ENV IOTK_DIR ${CMAKE_PREFIX_PATH}
  /usr/lib/x86_64-linux-gnu/gfortran/gfortran/lib/
  PATH_SUFFIXES lib
)

include(FindPackageHandleStandardArgs)
find_package_handle_standard_args(IOTK
  REQUIRED_VARS IOTK_INCLUDE_DIR IOTK_LIBRARY
)

if(IOTK_FOUND)
  set(IOTK_INCLUDE_DIRS ${IOTK_INCLUDE_DIR})
  set(IOTK_LIBRARIES ${IOTK_LIBRARY})
endif()
