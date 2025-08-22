# CMakeLists.txt.in - Template for module folder

set(MODULE_NAME io_serial)

set(OBJS_MODULE
${CMAKE_CURRENT_SOURCE_DIR}/io_BS.F90 
${CMAKE_CURRENT_SOURCE_DIR}/io_DIPOLES.F90 
${CMAKE_CURRENT_SOURCE_DIR}/variables_BS.F90
${CMAKE_CURRENT_SOURCE_DIR}/io_Overlaps.F90
)

file(GLOB MODULE_SOURCES
  CONFIGURE_DEPENDS
  ${CMAKE_CURRENT_SOURCE_DIR}/*.F90
)

preprocess_fortran(PROCESSED_SOURCES ${OBJS_MODULE})

add_library(${MODULE_NAME}_src OBJECT ${PROCESSED_SOURCES})

target_include_directories(${MODULE_NAME}_src PRIVATE ${CMAKE_CURRENT_SOURCE_DIR})
set(GLOBAL_SRC_OBJECT_LIBS ${GLOBAL_SRC_OBJECT_LIBS} ${MODULE_NAME}_src CACHE INTERNAL "")
target_link_libraries(${MODULE_NAME}_src PRIVATE modules_src driver_src)
target_include_directories(${MODULE_NAME}_src PRIVATE ${CMAKE_CURRENT_SOURCE_DIR} ${CMAKE_BINARY_DIR}/src/modules/ ${CMAKE_BINARY_DIR}/src/driver/ ${CMAKE_BINARY_DIR}/src/allocations/)
