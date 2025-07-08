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

find_library(LIBXCF90_LIBRARY
  NAMES xcf90 xcf90_static libxcf90 libxcf90.a
  PATH_SUFFIXES lib
  PATHS ${_libxc_paths}
)

find_library(LIBXCF03_LIBRARY
  NAMES xcf03 xcf03_static libxcf03 libxcf03.a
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
  set(LIBXC_LIBRARIES ${LIBXCF03_LIBRARY} ${LIBXCF90_LIBRARY} ${LIBXC_LIBRARY})

  # Provide an imported target
  if(NOT TARGET Libxc::Libxc)
    add_library(Libxc::Libxc UNKNOWN IMPORTED)
    set_target_properties(Libxc::Libxc PROPERTIES
      IMPORTED_LOCATION "${LIBXC_LIBRARY}"
      INTERFACE_INCLUDE_DIRECTORIES "${LIBXC_INCLUDE_DIR}"
    )
  endif()

  message(STATUS "Found Libxc: ${LIBXC_LIBRARY}")
  message(STATUS "Found LibxcF90: ${LIBXCF90_LIBRARY}")
  message(STATUS "Found LibxcF03: ${LIBXCF03_LIBRARY}")
  message(STATUS "Libxc include dir: ${LIBXC_INCLUDE_DIR}")
else()
  message(WARNING "Libxc not found. Set LIBXC_ROOT to help CMake locate it.")
endif()
