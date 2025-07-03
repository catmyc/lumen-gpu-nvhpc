# CMakeLists.txt.in - Template for module folder

set(MODULE_NAME k-points)

set(OBJS_MODULE
k_grids.F
k_special.F
k_map_fine_to_coarse_driver.F
k_map_fine_to_coarse_init.F
k_map_fine_to_coarse.F
k_map_fine_to_coarse_reduce.F
k_map_fine_to_coarse_engine.F
k_map_E_fine.F
k_circuit_driver.F
k_circuit_made_of_special_points.F
k_circuit_made_of_user_points.F
k_FineGd_grid_consistency_check.F
k_random.F
k_find_border_and_merge.F
k_grid_printer.F
)

file(GLOB MODULE_SOURCES
  CONFIGURE_DEPENDS
  ${CMAKE_CURRENT_SOURCE_DIR}/*.F
)

preprocess_fortran(PROCESSED_SOURCES ${OBJS_MODULE})

add_library(${MODULE_NAME}_ypp OBJECT ${PROCESSED_SOURCES})
set(GLOBAL_YPP_OBJECT_LIBS ${GLOBAL_YPP_OBJECT_LIBS} ${MODULE_NAME}_ypp CACHE INTERNAL "")

target_include_directories(${MODULE_NAME}_ypp PRIVATE ${CMAKE_CURRENT_SOURCE_DIR})
target_link_libraries(${MODULE_NAME}_ypp PRIVATE modules_src driver_src)
target_include_directories(${MODULE_NAME}_ypp PRIVATE ${CMAKE_CURRENT_SOURCE_DIR} ${CMAKE_BINARY_DIR}/src/modules/ ${CMAKE_BINARY_DIR}/src/driver/)