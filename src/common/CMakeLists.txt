# CMakeLists.txt.in - Template for module folder

set(MODULE_NAME common)

set(OBJS_MODULE
eval_G_minus_G.F
G_rot_grid.F
G_index.F
G_index_energy_factor.F
eval_Gradient.F
FREQUENCIES_damping.F
FREQUENCIES_setup.F
FREQUENCIES_coarse_grid.F
FREQUENCIES_Green_Function.F
FREQUENCIES_reset.F
FREQUENCIES_set_reference_point.F
FREQUENCIES_merge.F
FREQUENCIES_mpa_sampling.F
Kramers_Kronig.F
Convolve.F
RIntegrate.F
Laplace_transform.F
CIntegrate.F
QPartilize.F
Lorentzian_FT.F
OCCUPATIONS_Fermi.F
OCCUPATIONS_Extend.F
OCCUPATIONS_Gaps.F
OCCUPATIONS_Extend_Double_Grid.F
LEVELS_respect_degenerations.F
LEVELS_mirror.F
f_build_ext.F
crystal_lattice.F
QP_state_print.F
QP_state_group.F
#spline_fit.F
OBS_rotate.F
)

file(GLOB MODULE_SOURCES
  CONFIGURE_DEPENDS
  ${CMAKE_CURRENT_SOURCE_DIR}/*.F
)

# Add C files (manually or via globbing)
file(GLOB C_SOURCES
  CONFIGURE_DEPENDS
  ${CMAKE_CURRENT_SOURCE_DIR}/*.c
)

set(C_OBJS
${CMAKE_CURRENT_SOURCE_DIR}/c_printing.c
)

preprocess_fortran(PROCESSED_SOURCES ${OBJS_MODULE})

add_library(${MODULE_NAME}_src OBJECT ${C_OBJS} ${PROCESSED_SOURCES})
set(GLOBAL_SRC_OBJECT_LIBS ${GLOBAL_SRC_OBJECT_LIBS} ${MODULE_NAME}_src CACHE INTERNAL "")

target_include_directories(${MODULE_NAME}_src PRIVATE ${CMAKE_CURRENT_SOURCE_DIR})
# === Wrapper flags ===
target_compile_definitions(${MODULE_NAME}_src PRIVATE _FORTRAN_US _C_US)
target_link_libraries(${MODULE_NAME}_src PRIVATE modules_src driver_src parser_src)
target_include_directories(${MODULE_NAME}_src PRIVATE ${CMAKE_CURRENT_SOURCE_DIR} ${CMAKE_BINARY_DIR}/src/modules/ ${CMAKE_CURRENT_SOURCE_DIR} ${CMAKE_BINARY_DIR}/src/parser/ ${CMAKE_BINARY_DIR}/src/driver/)