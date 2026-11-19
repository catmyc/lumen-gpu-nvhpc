# CMakeLists.txt.in - Template for module folder

set(MODULE_NAME parallel)

set(OBJS_MODULE
  check_for_a_redundant_IO.F90
  PARALLEL_live_message.F90
  PARALLEL_set_the_active_structures.F90
  PARALLEL_check_phase_space.F90
  PARALLEL_Transitions_grouping.F90
  PARALLEL_add_Q_to_K_list.F90
  PARALLEL_minimal_index_from_overlaping.F90
  PARALLEL_get_ENVIRONMENT_structure.F90
  PARALLEL_get_user_structure.F90
  PARALLEL_assign_chains_and_COMMs.F90
  SLK_communicators.F90
  PARALLEL_SETUP_K_scheme.F90
  PARALLEL_PAR_to_PAR_comms_init.F90
  PARALLEL_assign_LA_COMMs.F90
  PARALLEL_WF_index.F90
  PARALLEL_SND_RCV_plan.F90
  PARALLEL_structure.F90
  PARALLEL_build_up_child_INTER_chains.F90
  PARALLEL_distribute_BZk_using_IBZk.F90
  PARALLEL_global_BZINDX.F90
  PARALLEL_global_defaults.F90
  PARALLEL_global_reset.F90
  PARALLEL_global_dimensions.F90
  PARALLEL_global_Response_G.F90
  PARALLEL_global_Self_Energy.F90
  PARALLEL_global_Response_T.F90
  PARALLEL_global_Response_T_transitions.F90
  PARALLEL_global_Response_IO.F90
  PARALLEL_global_DIPOLES.F90
  PARALLEL_global_indexes.F90
  PARALLEL_global_NL_Response.F90
  PARALLEL_index.F90
  PARALLEL_WF_distribute.F90
  PARALLEL_Haydock_VEC_COMMs.F90
  PARALLEL_FREQS_setup.F90
)

file(GLOB MODULE_SOURCES
  CONFIGURE_DEPENDS
  ${CMAKE_CURRENT_SOURCE_DIR}/*.F90
)

preprocess_fortran(PROCESSED_SOURCES ${OBJS_MODULE})

add_library(${MODULE_NAME}_src OBJECT ${PROCESSED_SOURCES})
set(GLOBAL_SRC_OBJECT_LIBS ${GLOBAL_SRC_OBJECT_LIBS} ${MODULE_NAME}_src CACHE INTERNAL "")

target_include_directories(${MODULE_NAME}_src PRIVATE ${CMAKE_CURRENT_SOURCE_DIR})
target_compile_definitions(${MODULE_NAME}_src PRIVATE ${EXECUTABLE_NAMES} _FORTRAN_US _C_US ${PRECISION_DEFINITION})
target_link_libraries(${MODULE_NAME}_src PRIVATE modules_src driver_src)
target_include_directories(${MODULE_NAME}_src PRIVATE ${CMAKE_CURRENT_SOURCE_DIR} ${CMAKE_BINARY_DIR}/src/modules/ ${CMAKE_BINARY_DIR}/src/driver/  ${CMAKE_BINARY_DIR}/src/linear_algebra/)

# MPI support
if(ENABLE_MPI)
  target_link_libraries(${MODULE_NAME}_src PRIVATE MPI::MPI_Fortran)
endif()
