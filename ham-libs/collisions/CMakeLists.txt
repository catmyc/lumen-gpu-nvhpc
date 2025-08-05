# CMakeLists.txt.in - Template for module folder

set(MODULE_NAME collisions)

set(OBJS_MODULE
mod_COLL_interfaces.F90
mod_plasma.F90
PLASMA_parallel_setup.F90
COLLISIONS_basic_operations.F90
PLASMA_build_up.F90
PLASMA_tables_and_dimensions.F90
COLLISIONS_alloc_and_free.F90
COLLISIONS_eval.F90
COLLISIONS_load.F90
COLLISIONS_linearize_and_IO.F90
COLLISIONS_map_to_QP_table.F90
COLLISIONS_NEQ_GW_static.F90
COLLISIONS_HXC.F90
SCATTERING_GW_kinematics.F90
)

file(GLOB MODULE_SOURCES
  CONFIGURE_DEPENDS
  ${CMAKE_CURRENT_SOURCE_DIR}/*.F90
)

preprocess_fortran(PROCESSED_SOURCES ${OBJS_MODULE})

add_library(${MODULE_NAME}_src OBJECT ${PROCESSED_SOURCES})
set(GLOBAL_SRC_OBJECT_LIBS ${GLOBAL_SRC_OBJECT_LIBS} ${MODULE_NAME}_src CACHE INTERNAL "")

target_include_directories(${MODULE_NAME}_src PRIVATE ${CMAKE_CURRENT_SOURCE_DIR})
