# CMakeLists.txt.in - Template for module folder

set(MODULE_NAME el-ph)

set(OBJS_MODULE
)

set(ELPH_MODULE
ELPH_Sigma_c.F
ELPH_Hamiltonian.F
ELPH_simmetrize_and_distribute_gsqF.F
Eval_Efermi_DbGd.F
ELPH_gsqF_to_Sigma.F
ELPH_Sigma_c_engine.F
En_k_plus_q_interpolate.F
get_ph_E_DbGd.F
ELPH_databases_load.F
ELPH_databases_check.F
ELPH_databases_grids_map.F
ELPH_databases_symmetrize.F
ELPH_acoustic_phonon_properties.F
)

file(GLOB MODULE_SOURCES
  CONFIGURE_DEPENDS
  ${CMAKE_CURRENT_SOURCE_DIR}/*.F
)

preprocess_fortran(PROCESSED_SOURCES ${OBJS_MODULE})

add_library(${MODULE_NAME}_src OBJECT ${PROCESSED_SOURCES})
set(GLOBAL_SRC_OBJECT_LIBS ${GLOBAL_SRC_OBJECT_LIBS} ${MODULE_NAME}_src CACHE INTERNAL "")

target_include_directories(${MODULE_NAME}_src PRIVATE ${CMAKE_CURRENT_SOURCE_DIR})
