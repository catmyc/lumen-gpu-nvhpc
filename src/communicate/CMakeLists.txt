# CMakeLists.txt.in - Template for module folder

set(MODULE_NAME communicate)

set(OBJS_MODULE
  mod_logo.F90
  acknowledge_yambo.F90
  REPORT_Occupations.F90
  section.F90
  REPORT_Energies.F90
  com_compose_msg.F90
  com_utilities_subroutines.F90
  com_utilities_functions.F90
  com_utilities_netcdf.F90
  msg_manager.F90
  msg_characters_vector_int.F90
  msg_integers_vector_int.F90
  msg_reals_vector_int.F90
  DESC_write.F90
  DESC_compare.F90
)

file(GLOB MODULE_SOURCES
  CONFIGURE_DEPENDS
  ${CMAKE_CURRENT_SOURCE_DIR}/*.F90
)

preprocess_fortran(PROCESSED_SOURCES ${OBJS_MODULE})

add_library(${MODULE_NAME}_src OBJECT ${PROCESSED_SOURCES})
set(GLOBAL_SRC_OBJECT_LIBS ${GLOBAL_SRC_OBJECT_LIBS} ${MODULE_NAME}_src CACHE INTERNAL "")
target_link_libraries(${MODULE_NAME}_src PRIVATE modules_src driver_src parser_src)
target_include_directories(${MODULE_NAME}_src PRIVATE ${CMAKE_CURRENT_SOURCE_DIR} ${CMAKE_BINARY_DIR}/src/modules/ ${CMAKE_CURRENT_SOURCE_DIR} ${CMAKE_BINARY_DIR}/src/parser/ ${CMAKE_BINARY_DIR}/src/driver/)
target_include_directories(${MODULE_NAME}_src PRIVATE ${CMAKE_CURRENT_SOURCE_DIR})
