# Find the NetCDF Fortran and C libraries

# Fortran module file
find_path(NETCDF_FORTRAN_INCLUDE_DIR
  NAMES netcdf.mod
  HINTS
    $ENV{NETCDF_DIR}/include
    ${NETCDF_ROOT}/include
    ${CMAKE_PREFIX_PATH}
    /usr/local/include
    /usr/include
    /opt/local/include
    /usr/lib/x86_64-linux-gnu/
    #/usr/lib/x86_64-linux-gnu/gfortran/gfortran/v4/serial/include
)

# C header file
find_path(NETCDF_C_INCLUDE_DIR
  NAMES netcdf.h
  HINTS
    $ENV{NETCDF_DIR}/include
    ${NETCDF_ROOT}/include
    ${CMAKE_PREFIX_PATH}
    /usr/local/include
    /usr/include
    /opt/local/include
)

# Fortran library
find_library(NETCDF_FORTRAN_LIBRARY
  NAMES netcdff
  HINTS
    $ENV{NETCDF_DIR}/lib
    ${NETCDF_ROOT}/lib
    ${CMAKE_PREFIX_PATH}
    /usr/local/lib
    /usr/lib
    /opt/local/lib
    /usr/lib/x86_64-linux-gnu/
    #/usr/lib/x86_64-linux-gnu/gfortran/gfortran/v4/serial/lib
)

# C library
find_library(NETCDF_C_LIBRARY
  NAMES netcdf
  HINTS
    $ENV{NETCDF_DIR}/lib
    ${NETCDF_ROOT}/lib
    ${CMAKE_PREFIX_PATH}
    /usr/local/lib
    /usr/lib
    /opt/local/lib
    /usr/lib/x86_64-linux-gnu/
    #/usr/lib/x86_64-linux-gnu/gfortran/gfortran/v4/serial/lib/
)

include(FindPackageHandleStandardArgs)
find_package_handle_standard_args(NetCDF
  REQUIRED_VARS
    NETCDF_FORTRAN_INCLUDE_DIR
    NETCDF_C_INCLUDE_DIR
    NETCDF_FORTRAN_LIBRARY
    NETCDF_C_LIBRARY
)

if(NetCDF_FOUND)
  set(NetCDF_INCLUDE_DIRS ${NETCDF_FORTRAN_INCLUDE_DIR} ${NETCDF_C_INCLUDE_DIR})
  set(NetCDF_LIBRARIES ${NETCDF_FORTRAN_LIBRARY} ${NETCDF_C_LIBRARY})

  message(STATUS "Found NetCDF Fortran: ${NETCDF_FORTRAN_LIBRARY}")
  message(STATUS "Found NetCDF C: ${NETCDF_C_LIBRARY}")
  message(STATUS "NetCDF include dirs: ${NetCDF_INCLUDE_DIRS}")
endif()
