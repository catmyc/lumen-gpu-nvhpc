# CMakeLists.txt.in - Template for module folder

set(MODULE_NAME communicate)

set(OBJS_MODULE
acknowledge_yambo.F
REPORT_Occupations.F
section.F
REPORT_Energies.F
com_compose_msg.F
com_utilities_subroutines.F
com_utilities_functions.F
com_utilities_netcdf.F
msg_manager.F
msg_characters_vector_int.F
msg_integers_vector_int.F
msg_reals_vector_int.F
DESC_write.F
DESC_compare.F
)

file(GLOB MODULE_SOURCES
  CONFIGURE_DEPENDS
  ${CMAKE_CURRENT_SOURCE_DIR}/*.F
)

preprocess_fortran(PROCESSED_SOURCES ${OBJS_MODULE})

add_library(${MODULE_NAME}_src OBJECT ${PROCESSED_SOURCES})
set(GLOBAL_SRC_OBJECT_LIBS ${GLOBAL_SRC_OBJECT_LIBS} ${MODULE_NAME}_src CACHE INTERNAL "")
target_link_libraries(${MODULE_NAME}_src PRIVATE modules_src driver_src parser_src)
target_include_directories(${MODULE_NAME}_src PRIVATE ${CMAKE_CURRENT_SOURCE_DIR} ${CMAKE_BINARY_DIR}/src/modules/ ${CMAKE_CURRENT_SOURCE_DIR} ${CMAKE_BINARY_DIR}/src/parser/ ${CMAKE_BINARY_DIR}/src/driver/)
target_include_directories(${MODULE_NAME}_src PRIVATE ${CMAKE_CURRENT_SOURCE_DIR})
