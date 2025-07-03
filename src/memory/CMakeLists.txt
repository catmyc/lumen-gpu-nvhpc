# CMakeLists.txt.in - Template for module folder

set(MODULE_NAME memory)

set(OBJS_MODULE
MEM_defaults.F
MEM_manager_init.F
MEM_library.F
MEM_bits.F
MEM_report.F
MEM_treshold_estimate.F
MEM_error.F
MEM_free.F
MEM_global_mesg.F
MEM_manager_alloc.F
MEM_manager_init.F
MEM_manager_messages.F
)

file(GLOB MODULE_SOURCES
  CONFIGURE_DEPENDS
  ${CMAKE_CURRENT_SOURCE_DIR}/*.F
)

preprocess_fortran(PROCESSED_SOURCES ${OBJS_MODULE})

add_library(${MODULE_NAME}_src OBJECT ${PROCESSED_SOURCES})
set(GLOBAL_SRC_OBJECT_LIBS ${GLOBAL_SRC_OBJECT_LIBS} ${MODULE_NAME}_src CACHE INTERNAL "")

target_link_libraries(${MODULE_NAME}_src PRIVATE modules_src driver_src)
target_include_directories(${MODULE_NAME}_src PRIVATE ${CMAKE_CURRENT_SOURCE_DIR} ${CMAKE_BINARY_DIR}/src/modules/ ${CMAKE_BINARY_DIR}/src/driver/)