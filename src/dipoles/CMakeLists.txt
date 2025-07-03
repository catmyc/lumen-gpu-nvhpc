# CMakeLists.txt.in - Template for module folder

set(MODULE_NAME dipoles)

set(OBJS_MODULE
Build_Overlaps_Det_EQ.F
DIPOLE_setup.F
DIPOLE_IO.F
DIPOLE_orb_magn_forCD.F
DIPOLE_driver.F
DIPOLE_covariant.F
DIPOLE_x_real_space.F
DIPOLE_spin_magnetization.F
DIPOLE_kb_abinit_def_dim.F
DIPOLE_kb_abinit_comp.F
DIPOLE_kb_sum.F
DIPOLE_kb_Ylm.F
DIPOLE_dimensions.F
DIPOLE_kb_pwscf_def_dim.F
DIPOLE_kb_pwscf_comp.F
DIPOLE_kb_init.F
DIPOLE_p_matrix_elements.F
DIPOLE_overlaps.F
DIPOLE_g_space.F
DIPOLE_shifted_grids.F
DIPOLE_check_shifted_grids.F
DIPOLE_rotate.F
)

file(GLOB MODULE_SOURCES
  CONFIGURE_DEPENDS
  ${CMAKE_CURRENT_SOURCE_DIR}/*.F
)

preprocess_fortran(PROCESSED_SOURCES ${OBJS_MODULE})

add_library(${MODULE_NAME}_src OBJECT ${PROCESSED_SOURCES})
set(GLOBAL_SRC_OBJECT_LIBS ${GLOBAL_SRC_OBJECT_LIBS} ${MODULE_NAME}_src CACHE INTERNAL "")

target_include_directories(${MODULE_NAME}_src PRIVATE ${CMAKE_CURRENT_SOURCE_DIR})

#devxlib
if (CMAKE_Fortran_COMPILER_ID STREQUAL "GNU")
    set(DEVXLIB_INCLUDE_DIR "/usr/lib/x86_64-linux-gnu/gfortran/gfortran/no_gpu/include" CACHE PATH "Path to libxc include directory")
elseif (CMAKE_Fortran_COMPILER_ID STREQUAL "Intel")
  set(DEVXLIB_INCLUDE_DIR "/usr/lib/x86_64-linux-gnu/intel/ifx/no_gpu/include/" CACHE PATH "Path to libxc include directory")
endif()

if(NOT DEVXLIB_INCLUDE_DIR STREQUAL "NOTFOUND")
  target_include_directories(${MODULE_NAME}_src PRIVATE ${DEVXLIB_INCLUDE_DIR})
else()
  message(WARNING "DevXlib include directory not found; some features might be disabled.")
endif()
target_link_libraries(${MODULE_NAME}_src PRIVATE modules_src parser_src qe_pseudo)
target_include_directories(${MODULE_NAME}_src PRIVATE ${CMAKE_CURRENT_SOURCE_DIR} ${CMAKE_BINARY_DIR}/src/modules/ ${CMAKE_BINARY_DIR}/src/parser/)