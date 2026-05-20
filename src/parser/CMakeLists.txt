# CMakeLists.txt.in - Template for module folder

set(MODULE_NAME parser)

set(OBJS_MODULE
  OUTPUT_unit_conversion.F90
  PARSER_lib.F90
  mod_parser_m.F90
  mod_itm.F90
  mod_it_tools.F90
  PARSER_close_G.F90
  PARSER_convert_INT.F90
  PARSER_convert_REAL.F90
  PARSER_array.F90
  PARSER_dump_the_additional_lines.F90
  initinfio.F90
  initactivate.F90
  initverbosity.F90
)

file(GLOB MODULE_SOURCES
  CONFIGURE_DEPENDS
  ${CMAKE_CURRENT_SOURCE_DIR}/*.F90
)

# Add C files (manually or via globbing)
file(GLOB C_SOURCES
  CONFIGURE_DEPENDS
  ${CMAKE_CURRENT_SOURCE_DIR}/*.c
)

set(C_OBJS
${CMAKE_CURRENT_SOURCE_DIR}/PARSER_math.c
${CMAKE_CURRENT_SOURCE_DIR}/PARSER_interface.c
${CMAKE_CURRENT_SOURCE_DIR}/PARSER.c
${CMAKE_CURRENT_SOURCE_DIR}/PARSER_exp.c
${CMAKE_CURRENT_SOURCE_DIR}/PARSER_symbols.c
)

preprocess_fortran(PROCESSED_SOURCES ${OBJS_MODULE})

add_library(${MODULE_NAME}_src OBJECT ${C_OBJS} ${PROCESSED_SOURCES})
set(GLOBAL_SRC_OBJECT_LIBS ${GLOBAL_SRC_OBJECT_LIBS} ${MODULE_NAME}_src CACHE INTERNAL "")

target_include_directories(${MODULE_NAME}_src PRIVATE ${CMAKE_CURRENT_SOURCE_DIR})
target_link_libraries(${MODULE_NAME}_src PRIVATE modules_src driver_src)
target_include_directories(${MODULE_NAME}_src PRIVATE ${CMAKE_CURRENT_SOURCE_DIR} ${CMAKE_BINARY_DIR}/src/modules/ ${CMAKE_BINARY_DIR}/src/driver/)
target_compile_definitions(${MODULE_NAME}_src PRIVATE ${EXECUTABLE_NAMES} _FORTRAN_US _C_US ${PRECISION_DEFINITION})
