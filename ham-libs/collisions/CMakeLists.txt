# CMakeLists.txt.in - Template for module folder

set(MODULE_NAME collisions)

# Conditional objects based on QED support
if(WITH_QED)
    set(QED_objects
    SCATTERING_QED_transverse_matrix.F90
    COLLISIONS_momentum.F90    )
endif()

set(OBJS_MODULE
  io_COLLISIONS_header.F90
  io_COLLISIONS.F90
  COLLISIONS_dbname.F90
  COLLISIONS_compress.F90
  io_COLLISIONS_serial.F90
  mod_COLL_interfaces.F90
  mod_plasma.F90
  PLASMA_parallel_setup.F90
  COLLISIONS_basic_operations.F90
  PLASMA_build_up.F90
  PLASMA_tables_and_dimensions.F90
  COLLISIONS_alloc_and_free.F90
  COLLISIONS_load.F90
  COLLISIONS_linearize_and_IO.F90
  COLLISIONS_map_to_QP_table.F90
  COLLISIONS_NEQ_GW_static.F90
  COLLISIONS_HXC.F90
  SCATTERING_GW_kinematics.F90
  COLLISIONS_init.F90
  COLLISIONS_eval.F90
  COLLISIONS_from_bse.F90
  ${QED_objects}
)

file(GLOB MODULE_SOURCES
  CONFIGURE_DEPENDS
  ${CMAKE_CURRENT_SOURCE_DIR}/*.F90
)

preprocess_fortran(PROCESSED_SOURCES ${OBJS_MODULE})

add_library(${MODULE_NAME}_src OBJECT ${PROCESSED_SOURCES})
set(GLOBAL_SRC_OBJECT_LIBS ${GLOBAL_SRC_OBJECT_LIBS} ${MODULE_NAME}_src CACHE INTERNAL "")

target_include_directories(${MODULE_NAME}_src PRIVATE ${CMAKE_CURRENT_SOURCE_DIR})
