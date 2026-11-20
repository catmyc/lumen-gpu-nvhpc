# CMakeLists.txt.in - Template for module folder

set(MODULE_NAME dipoles)

set(OBJS_MODULE
  Build_Overlaps_Det_EQ.F90
  DIPOLE_orbital_magnetization_cd.F90
  DIPOLE_orbital_magnetization_rt.F90
  DIPOLE_setup.F90
  OVERLAPS_IO.F90
  DIPOLE_IO.F90
  DIPOLE_driver.F90
  DIPOLE_covariant.F90
  DIPOLE_x_real_space.F90
  DIPOLE_spin_magnetization.F90
  DIPOLE_kb_abinit_def_dim.F90
  DIPOLE_kb_abinit_comp.F90
  DIPOLE_kb_sum.F90
  DIPOLE_kb_Ylm.F90
  DIPOLE_dimensions.F90
  DIPOLE_kb_pwscf_def_dim.F90
  DIPOLE_kb_pwscf_comp.F90
  DIPOLE_kb_init.F90
  DIPOLE_p_matrix_elements.F90
  DIPOLE_overlaps.F90
  DIPOLE_g_space.F90
  DIPOLE_shifted_grids.F90
  DIPOLE_check_shifted_grids.F90
  DIPOLE_build_der_k.F90
  DIPOLE_rotate.F90
  #DIPOLE_symmetrize.F90
  dipoles_bz.F90
  operator_derivative.F90
)

file(GLOB MODULE_SOURCES
  CONFIGURE_DEPENDS
  ${CMAKE_CURRENT_SOURCE_DIR}/*.F90
)

preprocess_fortran(PROCESSED_SOURCES ${OBJS_MODULE})

add_library(${MODULE_NAME}_src OBJECT ${PROCESSED_SOURCES})
set(GLOBAL_SRC_OBJECT_LIBS ${GLOBAL_SRC_OBJECT_LIBS} ${MODULE_NAME}_src CACHE INTERNAL "")

target_include_directories(${MODULE_NAME}_src PRIVATE ${CMAKE_CURRENT_SOURCE_DIR})

#final linking
target_link_libraries(${MODULE_NAME}_src PRIVATE modules_src parser_src allocations_src qe_pseudo)
target_include_directories(${MODULE_NAME}_src PRIVATE ${CMAKE_CURRENT_SOURCE_DIR} ${CMAKE_BINARY_DIR}/src/modules/ ${CMAKE_BINARY_DIR}/src/parser/ ${CMAKE_BINARY_DIR}/src/allocations/ ${CMAKE_BINARY_DIR}/src/linear_algebra/  ${DEVXLIB_INCLUDE_DIR})
