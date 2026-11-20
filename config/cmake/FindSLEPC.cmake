# FindSLEPC.cmake - Find the SLEPc library

find_path(SLEPC_INCLUDE_DIR
  NAMES slepc.h
  HINTS ENV SLEPC_DIR ${CMAKE_PREFIX_PATH}
  PATH_SUFFIXES include
)

find_library(SLEPC_LIBRARY
  NAMES slepc
  HINTS ENV SLEPC_DIR ${CMAKE_PREFIX_PATH}
  PATH_SUFFIXES lib
)

include(FindPackageHandleStandardArgs)
find_package_handle_standard_args(SLEPC
  REQUIRED_VARS SLEPC_INCLUDE_DIR SLEPC_LIBRARY
)

if(SLEPC_FOUND)
  set(SLEPC_INCLUDE_DIRS ${SLEPC_INCLUDE_DIR})
  set(SLEPC_LIBRARIES ${SLEPC_LIBRARY})
endif()
