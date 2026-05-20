# CMakeLists.txt.in - Template for module folder

set(MODULE_NAME sc)

set(OBJS_MODULE
  mod_SC.F90
  SC_driver.F90
  SC_start_and_restart.F90
  SC_Energy.F90
  SET_defaults_sc.F90
  MAG_initial_check.F90
  MAG_Hamiltonian.F90
  MAG_common_build_A.F90
  MAG_A_phase.F90
  OEP_exact_inversion.F90
  V_Mean_Potential.F90
  DIPOLE_SC_rotate.F90
  QP_load_SC_xc.F90
  SC_add_XC.F90
  XC_additional_SC_potentials.F90
  SC_precondition.F90
  SC_History.F90
  OEP_driver.F90
  OEP_Hole.F90
  COLLISIONS_compose_sc.F90
  OEP_iterative.F90
  OEP_app_inversion.F90
  OEP_Weighted_Density.F90
  OEP_ApplySigmaX.F90
  OEP_ApplySigmaCSX.F90
  ELECTR_initial_check.F90
  SC_add_efield.F90
  load_SC_components.F90
  io_SC_components.F90
  variables_SC.F90
  WF_rotate.F90
)
# CMakeLists.txt.in - Template for module folder

set(MODULE_NAME sc)

# CMakeLists.txt.in - Template for module folder

set(MODULE_NAME sc)

# CMakeLists.txt.in - Template for module folder

set(MODULE_NAME sc)

# CMakeLists.txt.in - Template for module folder

set(MODULE_NAME sc)

preprocess_fortran(PROCESSED_SOURCES ${OBJS_MODULE})

add_library(${MODULE_NAME}_src OBJECT ${PROCESSED_SOURCES})
set(GLOBAL_SRC_OBJECT_LIBS ${GLOBAL_SRC_OBJECT_LIBS} ${MODULE_NAME}_src CACHE INTERNAL "")

target_include_directories(${MODULE_NAME}_src PRIVATE ${CMAKE_CURRENT_SOURCE_DIR})
