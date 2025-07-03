# CMakeLists.txt.in - Template for module folder

set(MODULE_NAME nloptics)

set(OBJS_MODULE
NL_driver.F
NL_initialize.F
NL_start_and_restart.F
el_density_vbands.F
NL_Integrator.F
NL_damping.F
NL_test_collisions.F
DIPOLE_symmetrize.F
NL_Hamiltonian.F
NL_output.F
DIP_polarization.F
NL_average_operator.F
EXC_macroscopic_JGM.F
NL_databases_IO.F
NL_build_dG_lesser.F
NL_build_valence_bands.F
EXP_step.F
NL_average_operator.F
NL_current.F
NL_Berry_current.F
EXP_op.F
INVINT_step.F
RK_basestep.F
)

file(GLOB MODULE_SOURCES
  CONFIGURE_DEPENDS
  ${CMAKE_CURRENT_SOURCE_DIR}/*.F
)

preprocess_fortran(PROCESSED_SOURCES ${OBJS_MODULE})

add_library(${MODULE_NAME}_src OBJECT ${PROCESSED_SOURCES})
set(GLOBAL_SRC_OBJECT_LIBS ${GLOBAL_SRC_OBJECT_LIBS} ${MODULE_NAME}_src CACHE INTERNAL "")

target_include_directories(${MODULE_NAME}_src PRIVATE ${CMAKE_CURRENT_SOURCE_DIR})