# CMakeLists.txt.in - Template for module folder

set(MODULE_NAME interface)

set(OBJS_MODULE
  INIT_C_driver_runlevels.F90
  LEVELS_respect_degenerations.F90
  LEVELS_mirror.F90
  INIT_load.F90
  INIT.F90
  INIT_read_command_line.F90
  INIT_check_databases.F90
  INIT_activate.F90
  INIT_read_command_line_corr_scatt.F90
  INIT_QP.F90
  INIT_report_and_log_files.F90
  INIT_input_file.F90
  INIT_q_points.F90
  INIT_barriers.F90
  INIT_QP_ctl_load.F90
  INIT_QP_ctl_switch.F90
)

file(GLOB MODULE_SOURCES
  CONFIGURE_DEPENDS
  ${CMAKE_CURRENT_SOURCE_DIR}/*.F90
)

preprocess_fortran(PROCESSED_SOURCES ${OBJS_MODULE})

add_library(${MODULE_NAME}_src OBJECT ${PROCESSED_SOURCES})
set(GLOBAL_SRC_OBJECT_LIBS ${GLOBAL_SRC_OBJECT_LIBS} ${MODULE_NAME}_src CACHE INTERNAL "")

target_include_directories(${MODULE_NAME}_src PRIVATE ${CMAKE_CURRENT_SOURCE_DIR})
target_link_libraries(${MODULE_NAME}_src PRIVATE driver_src modules_src parser_src)
target_include_directories(${MODULE_NAME}_src PRIVATE ${CMAKE_CURRENT_SOURCE_DIR} ${CMAKE_BINARY_DIR}/src/driver ${CMAKE_BINARY_DIR}/src/modules/ ${CMAKE_BINARY_DIR}/src/parser/)
