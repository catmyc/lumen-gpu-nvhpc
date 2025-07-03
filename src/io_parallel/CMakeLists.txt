# CMakeLists.txt.in - Template for module folder

set(MODULE_NAME io_parallel)

set(OBJS_MODULE
io_BS_header.F
io_BS_PAR_init.F
io_BS_PAR_free.F
io_BS_PAR_block.F
io_DIPOLES.F
io_Overlaps.F
variables_BS.F
variables_BS_more.F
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
set_source_files_properties(PARALLEL_global_Oscillators.F PROPERTIES COMPILE_DEFINITIONS ${EXECUTABLE_NAMES} _FORTRAN_US)
target_link_libraries(${MODULE_NAME}_src PRIVATE modules_src driver_src)
target_include_directories(${MODULE_NAME}_src PRIVATE ${CMAKE_CURRENT_SOURCE_DIR} ${CMAKE_BINARY_DIR}/src/modules/ ${CMAKE_BINARY_DIR}/src/driver/)