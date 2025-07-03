# FindLibxc.cmake - CMake module to locate Libxc library

# Allow override with LIBXC_ROOT
if(DEFINED LIBXC_ROOT)
  set(_libxc_paths ${LIBXC_ROOT})
else()
  set(_libxc_paths
    /usr/local
    /opt/libxc
    ${CMAKE_PREFIX_PATH}
  )
endif()

# Search for headers
find_path(LIBXC_INCLUDE_DIR
  NAMES xc.h
  PATH_SUFFIXES include
  PATHS ${_libxc_paths}
)

# Search for libraries
find_library(LIBXC_LIBRARY
  NAMES xc xc_static libxc libxc.a
  PATH_SUFFIXES lib
  PATHS ${_libxc_paths}
)

include(FindPackageHandleStandardArgs)
find_package_handle_standard_args(Libxc
  REQUIRED_VARS LIBXC_INCLUDE_DIR LIBXC_LIBRARY
  HANDLE_COMPONENTS
)

if(LIBXC_FOUND)
  set(LIBXC_INCLUDE_DIRS ${LIBXC_INCLUDE_DIR})
  set(LIBXC_LIBRARIES ${LIBXC_LIBRARY})

  # Provide an imported target
  if(NOT TARGET Libxc::Libxc)
    add_library(Libxc::Libxc UNKNOWN IMPORTED)
    set_target_properties(Libxc::Libxc PROPERTIES
      IMPORTED_LOCATION "${LIBXC_LIBRARY}"
      INTERFACE_INCLUDE_DIRECTORIES "${LIBXC_INCLUDE_DIR}"
    )
  endif()

  message(STATUS "Found Libxc: ${LIBXC_LIBRARY}")
  message(STATUS "Libxc include dir: ${LIBXC_INCLUDE_DIR}")
else()
  message(WARNING "Libxc not found. Set LIBXC_ROOT to help CMake locate it.")
endif()
