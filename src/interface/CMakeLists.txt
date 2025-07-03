# CMakeLists.txt.in - Template for module folder

set(MODULE_NAME interface)

set(OBJS_MODULE
INIT_C_driver_runlevels.F
INIT_load.F
INIT.F
INIT_read_command_line.F
INIT_check_databases.F
INIT_activate.F
INIT_read_command_line_corr_scatt.F
INIT_QP.F
INIT_report_and_log_files.F
INIT_input_file.F
INIT_q_points.F
INIT_barriers.F
INIT_QP_ctl_load.F
INIT_QP_ctl_switch.F
)

file(GLOB MODULE_SOURCES
  CONFIGURE_DEPENDS
  ${CMAKE_CURRENT_SOURCE_DIR}/*.F
)

preprocess_fortran(PROCESSED_SOURCES ${OBJS_MODULE})

add_library(${MODULE_NAME}_src OBJECT ${PROCESSED_SOURCES})
set(GLOBAL_SRC_OBJECT_LIBS ${GLOBAL_SRC_OBJECT_LIBS} ${MODULE_NAME}_src CACHE INTERNAL "")

target_include_directories(${MODULE_NAME}_src PRIVATE ${CMAKE_CURRENT_SOURCE_DIR})
target_link_libraries(${MODULE_NAME}_src PRIVATE driver_src modules_src parser_src qe_pseudo)
target_include_directories(${MODULE_NAME}_src PRIVATE ${CMAKE_CURRENT_SOURCE_DIR} ${CMAKE_CURRENT_SOURCE_DIR}/src/driver ${CMAKE_BINARY_DIR}/src/modules/ ${CMAKE_BINARY_DIR}/src/parser/)