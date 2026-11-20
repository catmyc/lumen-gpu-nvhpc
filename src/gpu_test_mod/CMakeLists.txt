# CMakeLists.txt.in - Template for module folder

set(MODULE_NAME gpu_test_mod)

set(OBJS_MODULE
  mod_data.F90
  mod_dev_memory.F90
  mod_dev_linalg.F90
  mod_gpu_loc.F90
)

file(GLOB MODULE_SOURCES
  CONFIGURE_DEPENDS
  ${CMAKE_CURRENT_SOURCE_DIR}/*.F90
)

preprocess_fortran(PROCESSED_SOURCES ${OBJS_MODULE})

add_library(${MODULE_NAME}_src OBJECT ${PROCESSED_SOURCES})
set(GLOBAL_SRC_OBJECT_LIBS ${GLOBAL_SRC_OBJECT_LIBS} ${MODULE_NAME}_src CACHE INTERNAL "")

target_include_directories(${MODULE_NAME}_src PRIVATE ${CMAKE_CURRENT_SOURCE_DIR} ${DEVXLIB_INCLUDE_DIR})