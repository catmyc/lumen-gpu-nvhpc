# CMakeLists.txt.in - Template for module folder

set(MODULE_NAME setup)

set(OBJS_MODULE
  mod_debug.F90
  setup.F90
  SET_defaults.F90
  SET_logicals.F90
  PARALLEL_and_IO_Setup.F90
  check_periodic_directions.F90
  G_shells_finder.F90
  eval_minus_G.F90
  QP_state_table_setup.F90
  External_corrections.F90
  build_symmetries.F90
  build_spin_sop.F90
  build_xc_spin_map.F90
  SET_job_strings_and_dirs.F90
  eval_Mtot.F90
  find_group.F90
  divide_class.F90
)
# CMakeLists.txt.in - Template for module folder

set(MODULE_NAME setup)

# CMakeLists.txt.in - Template for module folder

set(MODULE_NAME setup)

# CMakeLists.txt.in - Template for module folder

set(MODULE_NAME setup)

# CMakeLists.txt.in - Template for module folder

set(MODULE_NAME setup)

preprocess_fortran(PROCESSED_SOURCES ${OBJS_MODULE})

add_library(${MODULE_NAME}_src OBJECT ${PROCESSED_SOURCES})
set(GLOBAL_SRC_OBJECT_LIBS ${GLOBAL_SRC_OBJECT_LIBS} ${MODULE_NAME}_src CACHE INTERNAL "")

target_include_directories(${MODULE_NAME}_src PRIVATE ${CMAKE_CURRENT_SOURCE_DIR})
target_link_libraries(${MODULE_NAME}_src PRIVATE modules_src parser_src driver_src qe_pseudo)
target_include_directories(${MODULE_NAME}_src PRIVATE ${CMAKE_CURRENT_SOURCE_DIR} ${CMAKE_BINARY_DIR}/src/modules/ ${CMAKE_BINARY_DIR}/src/parser/ ${CMAKE_BINARY_DIR}/src/communicate/)
