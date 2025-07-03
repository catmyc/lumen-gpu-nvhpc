# CMakeLists.txt.in - Template for module folder

set(MODULE_NAME xc_functionals)

set(OBJS_MODULE
xc_rpa_kp.F90
XC_nlcc_setup.F90
el_magnetization.F90
el_density_and_current.F90
el_density_of_states.F90
XC_potential_driver.F90
XC_libxc_driver.F90
XC_eval_lda_kernel.F90
XC_eval_gga_potential.F90
XC_eval_gga_kernel.F90
XC_eval_pbe-gaux.F90
Build_V_xc_mat.F90
Build_F_xc_mat.F90
)

file(GLOB MODULE_SOURCES
  CONFIGURE_DEPENDS
  ${CMAKE_CURRENT_SOURCE_DIR}/*.F90
)

preprocess_fortran(PROCESSED_SOURCES ${OBJS_MODULE})

add_library(${MODULE_NAME}_src OBJECT ${PROCESSED_SOURCES})
set(GLOBAL_SRC_OBJECT_LIBS ${GLOBAL_SRC_OBJECT_LIBS} ${MODULE_NAME}_src CACHE INTERNAL "")

target_include_directories(${MODULE_NAME}_src PRIVATE ${CMAKE_CURRENT_SOURCE_DIR})

# === Try to use find_package (not likely to succeed on most distros) ===
list(APPEND CMAKE_PREFIX_PATH "/usr/lib/x86_64-linux-gnu")
find_package(libxc QUIET)

if(TARGET libxc::libxc)
  message(STATUS "Found Libxc via CMake package config")
  set(LIBXC_FOUND TRUE)
else()
  message(WARNING "Libxc not found via find_package. Falling back to manual config.")

  # === Manual Config for Libxc ===
  # Default values, can be overridden with -D at CMake invocation
  set(LIBXC_INCLUDE_DIR "/usr/include" CACHE PATH "Path to libxc include directory")
  set(LIBXC_LIBRARY_PATH "/usr/lib/x86_64-linux-gnu/libxc.so" CACHE FILEPATH "Path to libxc library")

  if(EXISTS "${LIBXC_INCLUDE_DIR}/xc_f03_lib_m.mod")
    message(STATUS "Found Libxc Fortran module in ${LIBXC_INCLUDE_DIR}")
  else()
    message(FATAL_ERROR "Libxc Fortran module (xc_f03_lib_m.mod) not found in ${LIBXC_INCLUDE_DIR}")
  endif()

  if(EXISTS "${LIBXC_LIBRARY_PATH}")
    message(STATUS "Found Libxc library at ${LIBXC_LIBRARY_PATH}")
  else()
    message(FATAL_ERROR "Libxc library not found at ${LIBXC_LIBRARY_PATH}")
  endif()

  # Manually add include and link info
  target_include_directories(${MODULE_NAME}_src PRIVATE ${LIBXC_INCLUDE_DIR})
  target_link_libraries(${MODULE_NAME}_src PRIVATE ${LIBXC_LIBRARY_PATH})
endif()

#devxlib
if (CMAKE_Fortran_COMPILER_ID STREQUAL "GNU")
    set(DEVXLIB_INCLUDE_DIR "/usr/lib/x86_64-linux-gnu/gfortran/gfortran/no_gpu/include" CACHE PATH "Path to libxc include directory")
elseif (CMAKE_Fortran_COMPILER_ID STREQUAL "Intel")
  set(DEVXLIB_INCLUDE_DIR "/usr/lib/x86_64-linux-gnu/intel/ifx/no_gpu/include/" CACHE PATH "Path to libxc include directory")
endif()
target_include_directories(${MODULE_NAME}_src PRIVATE ${DEVXLIB_INCLUDE_DIR})
target_link_libraries(${MODULE_NAME}_src PRIVATE modules_src parser_src qe_pseudo)
target_include_directories(${MODULE_NAME}_src PRIVATE ${CMAKE_CURRENT_SOURCE_DIR} ${CMAKE_BINARY_DIR}/src/modules/ ${CMAKE_BINARY_DIR}/src/parser/)