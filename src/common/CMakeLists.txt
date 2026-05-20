# CMakeLists.txt.in - Template for module folder

set(MODULE_NAME common)

set(OBJS_MODULE
  eval_G_minus_G.F90
  G_rot_grid.F90
  G_index.F90
  G_index_energy_factor.F90
  eval_Gradient.F90
  FREQUENCIES_damping.F90
  FREQUENCIES_setup.F90
  FREQUENCIES_coarse_grid.F90
  FREQUENCIES_Green_Function.F90
  FREQUENCIES_reset.F90
  FREQUENCIES_set_reference_point.F90
  FREQUENCIES_merge.F90
  FREQUENCIES_mpa_sampling.F90
  Kramers_Kronig.F90
  Convolve.F90
  RIntegrate.F90
  Laplace_transform.F90
  CIntegrate.F90
  QPartilize.F90
  Lorentzian_FT.F90
  OCCUPATIONS_Fermi.F90
  OCCUPATIONS_Extend.F90
  OCCUPATIONS_Gaps.F90
  OCCUPATIONS_Extend_Double_Grid.F90
  OCCUPATIONS_Merge.F90
  OCCUPATIONS_Quasi_Fermi.F90
  f_build_ext.F90
  crystal_lattice.F90
  QP_state_print.F90
  QP_state_group.F90
  #spline_fit.F90
  OBS_rotate.F90
  HyperbolicSecant_FT.F90
)

file(GLOB MODULE_SOURCES
  CONFIGURE_DEPENDS
  ${CMAKE_CURRENT_SOURCE_DIR}/*.F90
)

# Add C files (manually or via globbing)
file(GLOB C_SOURCES
  CONFIGURE_DEPENDS
  ${CMAKE_CURRENT_SOURCE_DIR}/*.c
)

set(C_OBJS
#${CMAKE_CURRENT_SOURCE_DIR}/c_printing.c
)

preprocess_fortran(PROCESSED_SOURCES ${OBJS_MODULE})

add_library(${MODULE_NAME}_src OBJECT ${C_OBJS} ${PROCESSED_SOURCES})
set(GLOBAL_SRC_OBJECT_LIBS ${GLOBAL_SRC_OBJECT_LIBS} ${MODULE_NAME}_src CACHE INTERNAL "")

target_include_directories(${MODULE_NAME}_src PRIVATE ${CMAKE_CURRENT_SOURCE_DIR})
# === Wrapper flags ===
target_compile_definitions(${MODULE_NAME}_src PRIVATE _FORTRAN_US _C_US ${PRECISION_DEFINITION})
target_link_libraries(${MODULE_NAME}_src PRIVATE modules_src driver_src parser_src)
target_include_directories(${MODULE_NAME}_src PRIVATE ${CMAKE_CURRENT_SOURCE_DIR} ${CMAKE_BINARY_DIR}/src/modules/ ${CMAKE_CURRENT_SOURCE_DIR} ${CMAKE_BINARY_DIR}/src/parser/ ${CMAKE_BINARY_DIR}/src/linear_algebra/)
