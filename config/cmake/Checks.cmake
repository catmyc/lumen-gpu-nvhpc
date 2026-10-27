include(CheckFunctionExists)

# Headers generated at configure time (replacing what ./configure writes into the source tree)
set(YAMBO_GENERATED_DIR ${CMAKE_BINARY_DIR}/generated)
file(MAKE_DIRECTORY ${YAMBO_GENERATED_DIR})
list(PREPEND YAMBO_INCLUDE_DIRS ${YAMBO_GENERATED_DIR})

check_function_exists(mallinfo HAVE_MALLINFO)

configure_file(
  ${CMAKE_SOURCE_DIR}/include/headers/common/have_malloc.h.in
  ${YAMBO_GENERATED_DIR}/have_malloc.h
)

# version.h, from include/version/version.m4 and AC_INIT in configure.ac
file(STRINGS ${CMAKE_SOURCE_DIR}/include/version/version.m4 _version_m4)
foreach(_line IN LISTS _version_m4)
  if(_line MATCHES "^S([A-Z]+)=\"([^\"]*)\"")
    set(YAMBO_S${CMAKE_MATCH_1} "${CMAKE_MATCH_2}")
  endif()
endforeach()
file(STRINGS ${CMAKE_SOURCE_DIR}/configure.ac _ac_init REGEX "^AC_INIT")
if(_ac_init MATCHES "AC_INIT\\(\\[([^]]*)\\], *\\[([^]]*)\\]")
  set(LUMEN_PACKAGE_STRING "${CMAKE_MATCH_1} ${CMAKE_MATCH_2}")
endif()
file(CONFIGURE OUTPUT ${YAMBO_GENERATED_DIR}/version.h CONTENT
"#pragma once
#define LUMEN_VERSION \"${LUMEN_PACKAGE_STRING}\"
#define YAMBO_VERSION ${YAMBO_SVERSION}
#define YAMBO_SUBVERSION ${YAMBO_SSUBVERSION}
#define YAMBO_PATCHLEVEL ${YAMBO_SPATCHLEVEL}
#define YAMBO_REVISION ${YAMBO_SREVISION}
#define YAMBO_HASH \"${YAMBO_SHASH}\"
")

# editor.h, from include/driver/editor.h.in
find_program(YAMBO_EDITOR NAMES vim vi pico)
if(YAMBO_EDITOR)
  get_filename_component(editor "${YAMBO_EDITOR}" NAME)
else()
  set(editor "none")
endif()
configure_file(
  ${CMAKE_SOURCE_DIR}/include/driver/editor.h.in
  ${YAMBO_GENERATED_DIR}/editor.h
  @ONLY
)

# branch.inc, from include/branch.inc.in
set(Y_BRANCH "unknown")
find_package(Git QUIET)
if(GIT_FOUND AND EXISTS ${CMAKE_SOURCE_DIR}/.gitignore)
  execute_process(
    COMMAND ${GIT_EXECUTABLE} branch --show-current
    WORKING_DIRECTORY ${CMAKE_SOURCE_DIR}
    OUTPUT_VARIABLE _git_branch
    OUTPUT_STRIP_TRAILING_WHITESPACE
    ERROR_QUIET
  )
  if(_git_branch)
    set(Y_BRANCH "${_git_branch}")
  endif()
endif()
configure_file(
  ${CMAKE_SOURCE_DIR}/include/branch.inc.in
  ${YAMBO_GENERATED_DIR}/branch.inc
  @ONLY
)

# Libxc headers (xc_version.h) are needed by the Fortran preprocessing step of any folder
if(WITH_LIBXC AND LIBXC_INCLUDE_DIR)
  list(APPEND YAMBO_INCLUDE_DIRS ${LIBXC_INCLUDE_DIR})
endif()
