# CMakeLists.txt.in - Template for module folder

set(MODULE_NAME stop_and_restart)

set(OBJS_MODULE
  STOP_now.F90
  CLOSE_the_run.F90
)
# CMakeLists.txt.in - Template for module folder

set(MODULE_NAME stop_and_restart)

# CMakeLists.txt.in - Template for module folder

set(MODULE_NAME stop_and_restart)

# CMakeLists.txt.in - Template for module folder

set(MODULE_NAME stop_and_restart)

# CMakeLists.txt.in - Template for module folder

set(MODULE_NAME stop_and_restart)

preprocess_fortran(PROCESSED_SOURCES ${OBJS_MODULE})

add_library(${MODULE_NAME}_src OBJECT ${PROCESSED_SOURCES})
set(GLOBAL_SRC_OBJECT_LIBS ${GLOBAL_SRC_OBJECT_LIBS} ${MODULE_NAME}_src CACHE INTERNAL "")

target_include_directories(${MODULE_NAME}_src PRIVATE ${CMAKE_CURRENT_SOURCE_DIR})
target_link_libraries(${MODULE_NAME}_src PRIVATE modules_src parser_src qe_pseudo)
target_include_directories(${MODULE_NAME}_src PRIVATE ${CMAKE_CURRENT_SOURCE_DIR} ${CMAKE_BINARY_DIR}/src/modules/ ${CMAKE_BINARY_DIR}/src/parser/)
