# CMakeLists.txt.in - Template for module folder

set(MODULE_NAME el-ph)

set(OBJS_MODULE
  mod_ELPH.F90
  FREQUENCIES_Green_Function_spectral.F90
  mod_ELPH_intfcs.F90
  External_corrections_ph.F90
  PARALLEL_global_indexes_ph.F90
  PARALLEL_global_dimensions_elph.F90
  variables_ELPH.F90
  io_ELPH.F90
  io_gFsq.F90
  io_QP_and_GF_ph.F90
  ELPH_alloc.F90
  ELPH_Sigma_c.F90
  ELPH_Hamiltonian.F90
  ELPH_simmetrize_and_distribute_gsqF.F90
  Eval_Efermi_DbGd.F90
  ELPH_gsqF_to_Sigma.F90
  ELPH_Sigma_c_engine.F90
  En_k_plus_q_interpolate.F90
  get_ph_E_DbGd.F90
  ELPH_databases_grids_map.F90
)
# CMakeLists.txt.in - Template for module folder

set(MODULE_NAME el-ph)

# CMakeLists.txt.in - Template for module folder

set(MODULE_NAME el-ph)

# CMakeLists.txt.in - Template for module folder

set(MODULE_NAME el-ph)

# CMakeLists.txt.in - Template for module folder

set(MODULE_NAME el-ph)

preprocess_fortran(PROCESSED_SOURCES ${OBJS_MODULE})

add_library(${MODULE_NAME}_src OBJECT ${PROCESSED_SOURCES})
set(GLOBAL_SRC_OBJECT_LIBS ${GLOBAL_SRC_OBJECT_LIBS} ${MODULE_NAME}_src CACHE INTERNAL "")

target_include_directories(${MODULE_NAME}_src PRIVATE ${CMAKE_CURRENT_SOURCE_DIR})
