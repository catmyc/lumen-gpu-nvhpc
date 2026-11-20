# CMakeLists.txt.in - Template for module folder

set(MODULE_NAME k-points)

set(OBJS_MODULE
  k_grids.F90
  k_special.F90
  k_map_fine_to_coarse_driver.F90
  k_map_fine_to_coarse_init.F90
  k_map_fine_to_coarse.F90
  k_map_fine_to_coarse_reduce.F90
  k_map_fine_to_coarse_engine.F90
  k_map_E_fine.F90
  k_circuit_driver.F90
  k_circuit_made_of_special_points.F90
  k_circuit_made_of_user_points.F90
  k_FineGd_grid_consistency_check.F90
  k_random.F90
  k_find_border_and_merge.F90
  k_grid_printer.F90
)
# CMakeLists.txt.in - Template for module folder

set(MODULE_NAME k-points)

# CMakeLists.txt.in - Template for module folder

set(MODULE_NAME k-points)

# CMakeLists.txt.in - Template for module folder

set(MODULE_NAME k-points)

# CMakeLists.txt.in - Template for module folder

set(MODULE_NAME k-points)

preprocess_fortran(PROCESSED_SOURCES ${OBJS_MODULE})

add_library(${MODULE_NAME}_lpp OBJECT ${PROCESSED_SOURCES})
set(GLOBAL_LPP_OBJECT_LIBS ${GLOBAL_LPP_OBJECT_LIBS} ${MODULE_NAME}_lpp CACHE INTERNAL "")

target_include_directories(${MODULE_NAME}_lpp PRIVATE ${CMAKE_CURRENT_SOURCE_DIR})
target_link_libraries(${MODULE_NAME}_lpp PRIVATE modules_src parser_src LPP_modules_lpp)
target_include_directories(${MODULE_NAME}_lpp PRIVATE ${CMAKE_CURRENT_SOURCE_DIR} ${CMAKE_BINARY_DIR}/src/modules/ ${CMAKE_BINARY_DIR}/src/parser/ ${CMAKE_BINARY_DIR}/lumen_pp/LPP_modules/)
