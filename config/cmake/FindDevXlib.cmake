# config/cmake/FindDevXlib.cmake
# Custom module to locate DevXlib headers and library

if(DEFINED DEVXLIB_ROOT)
  set(_devxlib_root ${DEVXLIB_ROOT})
elseif(CMAKE_Fortran_COMPILER_ID STREQUAL "GNU")
  set(_devxlib_root ${CMAKE_SOURCE_DIR}/lib/external/gfortran)
elseif(CMAKE_Fortran_COMPILER_ID STREQUAL "Intel")
  set(_devxlib_root ${CMAKE_SOURCE_DIR}/lib/external/intel)
else()
  message(FATAL_ERROR "Unsupported compiler for DevXlib.")
endif()

# Header/Module path
find_path(DEVXLIB_INCLUDE_DIR
  NAMES devxlib.mod
  PATHS
    ${_devxlib_root}/include
    ${_devxlib_root}/mpifort/no_gpu/include
    ${_devxlib_root}/gfortran/no_gpu/include
  HINTS
  /usr/lib/x86_64-linux-gnu/gfortran/gfortran/no_gpu/include/  
)

# Static or shared lib
find_library(DEVXLIB_LIBRARY
  NAMES devXlib
  PATHS
    ${_devxlib_root}/lib
    ${_devxlib_root}/mpifort/no_gpu/lib
    ${_devxlib_root}/gfortran/no_gpu/lib
  HINTS
  /usr/lib/x86_64-linux-gnu/gfortran/gfortran/no_gpu/lib/  
)

include(FindPackageHandleStandardArgs)
find_package_handle_standard_args(DevXlib
  REQUIRED_VARS DEVXLIB_INCLUDE_DIR DEVXLIB_LIBRARY
)

if(DevXlib_FOUND)
  set(DEVXLIB_INCLUDE_DIRS ${DEVXLIB_INCLUDE_DIR})
  set(DEVXLIB_LIBRARIES ${DEVXLIB_LIBRARY})
  message(STATUS "Found DevXlib: ${DEVXLIB_LIBRARY}")
  message(STATUS "DevXlib include dir: ${DEVXLIB_INCLUDE_DIR}")
else()
  message(WARNING "DevXlib not found.")
endif()

if(DevXlib_FOUND)
  if(NOT TARGET DevXlib::DevXlib)
    add_library(DevXlib::DevXlib INTERFACE IMPORTED)
    set_target_properties(DevXlib::DevXlib PROPERTIES
    INTERFACE_INCLUDE_DIRECTORIES "${DEVXLIB_INCLUDE_DIR}"
    INTERFACE_LINK_LIBRARIES "${DEVXLIB_LIBRARY}"
  )
  endif()
endif()
