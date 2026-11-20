# CMakeLists.txt.in - Template for module folder

set(MODULE_NAME qp_control)

set(OBJS_MODULE
  QP_apply.F90
  QP_load_DB.F90
  QP_apply_QP.F90
  QP_apply_interpolate_QP.F90
  QP_apply_the_ACTION.F90
  QP_fit_energies.F90
  QP_fit_widths.F90
  QP_fit_report.F90
  QP_eval_the_FIT.F90
  QP_apply_dump_user_CTLs.F90
  QP_DBs_add_me.F90
  QP_DBs_merge.F90
  QP_DB_message.F90
  QP_load_GFs.F90
)
# CMakeLists.txt.in - Template for module folder

set(MODULE_NAME qp_control)

# CMakeLists.txt.in - Template for module folder

set(MODULE_NAME qp_control)

# CMakeLists.txt.in - Template for module folder

set(MODULE_NAME qp_control)

# CMakeLists.txt.in - Template for module folder

set(MODULE_NAME qp_control)

preprocess_fortran(PROCESSED_SOURCES ${OBJS_MODULE})

add_library(${MODULE_NAME}_src OBJECT ${PROCESSED_SOURCES})
set(GLOBAL_SRC_OBJECT_LIBS ${GLOBAL_SRC_OBJECT_LIBS} ${MODULE_NAME}_src CACHE INTERNAL "")

target_include_directories(${MODULE_NAME}_src PRIVATE ${CMAKE_CURRENT_SOURCE_DIR})

target_link_libraries(${MODULE_NAME}_src PRIVATE modules_src parser_src interpolate_src qe_pseudo driver_src)
target_include_directories(${MODULE_NAME}_src PRIVATE ${CMAKE_CURRENT_SOURCE_DIR} ${CMAKE_BINARY_DIR}/src/modules/ ${CMAKE_BINARY_DIR}/src/parser/  ${CMAKE_BINARY_DIR}/src/interpolate/ ${CMAKE_BINARY_DIR}/src/driver/)
