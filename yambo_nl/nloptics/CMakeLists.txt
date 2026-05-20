# CMakeLists.txt.in - Template for module folder

set(MODULE_NAME nloptics)

set(OBJS_MODULE
  mod_nl_optics.F90
  mod_NL_interfaces.F90
  NL_driver.F90
  NL_initialize.F90
  NL_start_and_restart.F90
  el_density_vbands.F90
  NL_Integrator.F90
  NL_damping.F90
  NL_test_collisions.F90
  NL_Hamiltonian.F90
  NL_output.F90
  DIP_polarization.F90
  NL_average_operator.F90
  EXC_macroscopic_JGM.F90
  NL_databases_IO.F90
  NL_build_dG_lesser.F90
  NL_build_valence_bands.F90
  EXP_step.F90
  NL_average_operator.F90
  NL_current.F90
  NL_Berry_current.F90
  EXP_op.F90
  INVINT_step.F90
  RK_basestep.F90
  variables_NL.F90
  io_NL.F90
  SET_defaults_nl.F90
  NL_carriers_number.F90
)
# CMakeLists.txt.in - Template for module folder

set(MODULE_NAME nloptics)

# CMakeLists.txt.in - Template for module folder

set(MODULE_NAME nloptics)

# CMakeLists.txt.in - Template for module folder

set(MODULE_NAME nloptics)

# CMakeLists.txt.in - Template for module folder

set(MODULE_NAME nloptics)

preprocess_fortran(PROCESSED_SOURCES ${OBJS_MODULE})

add_library(${MODULE_NAME}_src OBJECT ${PROCESSED_SOURCES})
set(GLOBAL_SRC_OBJECT_LIBS ${GLOBAL_SRC_OBJECT_LIBS} ${MODULE_NAME}_src CACHE INTERNAL "")

target_include_directories(${MODULE_NAME}_src PRIVATE ${CMAKE_CURRENT_SOURCE_DIR})
