# CMakeLists.txt.in - Template for module folder

set(MODULE_NAME collisions)

set(OBJS_MODULE
PLASMA_parallel_setup.F
COLLISIONS_basic_operations.F
PLASMA_build_up.F
PLASMA_tables_and_dimensions.F
COLLISIONS_alloc_and_free.F
COLLISIONS_eval.F
COLLISIONS_load.F
COLLISIONS_linearize_and_IO.F
COLLISIONS_map_to_QP_table.F
COLLISIONS_NEQ_GW_static.F
COLLISIONS_HXC.F
SCATTERING_GW_kinematics.F
)

file(GLOB MODULE_SOURCES
  CONFIGURE_DEPENDS
  ${CMAKE_CURRENT_SOURCE_DIR}/*.F
)

preprocess_fortran(PROCESSED_SOURCES ${OBJS_MODULE})

add_library(${MODULE_NAME}_src OBJECT ${PROCESSED_SOURCES})
set(GLOBAL_SRC_OBJECT_LIBS ${GLOBAL_SRC_OBJECT_LIBS} ${MODULE_NAME}_src CACHE INTERNAL "")

target_include_directories(${MODULE_NAME}_src PRIVATE ${CMAKE_CURRENT_SOURCE_DIR})
