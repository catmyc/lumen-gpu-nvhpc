# CMakeLists.txt.in - Template for module folder

set(MODULE_NAME timing)

set(OBJS_MODULE
  TIMING_clock_write.F90
  TIMING_overview.F90
)
# CMakeLists.txt.in - Template for module folder

set(MODULE_NAME timing)

# CMakeLists.txt.in - Template for module folder

set(MODULE_NAME timing)

# CMakeLists.txt.in - Template for module folder

set(MODULE_NAME timing)

# CMakeLists.txt.in - Template for module folder

set(MODULE_NAME timing)

preprocess_fortran(PROCESSED_SOURCES ${OBJS_MODULE})

add_library(${MODULE_NAME}_src OBJECT ${PROCESSED_SOURCES})
set(GLOBAL_SRC_OBJECT_LIBS ${GLOBAL_SRC_OBJECT_LIBS} ${MODULE_NAME}_src CACHE INTERNAL "")

target_include_directories(${MODULE_NAME}_src PRIVATE ${CMAKE_CURRENT_SOURCE_DIR})
target_link_libraries(${MODULE_NAME}_src PRIVATE modules_src driver_src)
target_include_directories(${MODULE_NAME}_src PRIVATE ${CMAKE_CURRENT_SOURCE_DIR} ${CMAKE_BINARY_DIR}/src/modules/)
