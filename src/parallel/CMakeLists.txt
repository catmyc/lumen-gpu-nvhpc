# CMakeLists.txt.in - Template for module folder

set(MODULE_NAME parallel)

set(OBJS_MODULE
check_for_a_redundant_IO.F
PARALLEL_live_message.F
PARALLEL_set_the_active_structures.F
PARALLEL_check_phase_space.F
PARALLEL_Transitions_grouping.F
#$(COLL_objs)
PARALLEL_add_Q_to_K_list.F
PARALLEL_minimal_index_from_overlaping.F
PARALLEL_get_ENVIRONMENT_structure.F
PARALLEL_get_user_structure.F
PARALLEL_assign_chains_and_COMMs.F
SLK_communicators.F
PARALLEL_scheme_initialize.F
PARALLEL_SETUP_K_scheme.F
PARALLEL_PAR_to_PAR_comms_init.F
PARALLEL_assign_LA_COMMs.F
PARALLEL_WF_index.F
PARALLEL_SND_RCV_plan.F
PARALLEL_structure.F
PARALLEL_build_up_child_INTER_chains.F
PARALLEL_distribute_BZk_using_IBZk.F
PARALLEL_MATRIX_distribute.F
PARALLEL_global_BZINDX.F
PARALLEL_global_defaults.F
PARALLEL_global_reset.F
PARALLEL_global_dimensions.F
PARALLEL_global_ScaLapacK.F
PARALLEL_global_Response_G.F
PARALLEL_global_Self_Energy.F
PARALLEL_global_Response_T.F
PARALLEL_global_Response_T_transitions.F
PARALLEL_global_Response_IO.F
PARALLEL_global_DIPOLES.F
PARALLEL_global_Oscillators.F
PARALLEL_global_indexes.F
PARALLEL_index.F
PARALLEL_WF_distribute.F
PARALLEL_Haydock_VEC_COMMs.F
PARALLEL_FREQS_setup.F
)

file(GLOB MODULE_SOURCES
  CONFIGURE_DEPENDS
  ${CMAKE_CURRENT_SOURCE_DIR}/*.F
)

preprocess_fortran(PROCESSED_SOURCES ${OBJS_MODULE})

add_library(${MODULE_NAME}_src OBJECT ${PROCESSED_SOURCES})
set(GLOBAL_SRC_OBJECT_LIBS ${GLOBAL_SRC_OBJECT_LIBS} ${MODULE_NAME}_src CACHE INTERNAL "")

target_include_directories(${MODULE_NAME}_src PRIVATE ${CMAKE_CURRENT_SOURCE_DIR})
target_compile_definitions(${MODULE_NAME}_src PRIVATE ${EXECUTABLE_NAMES} _FORTRAN_US _C_US)
target_link_libraries(${MODULE_NAME}_src PRIVATE modules_src driver_src)
target_include_directories(${MODULE_NAME}_src PRIVATE ${CMAKE_CURRENT_SOURCE_DIR} ${CMAKE_BINARY_DIR}/src/modules/ ${CMAKE_BINARY_DIR}/src/driver/)
