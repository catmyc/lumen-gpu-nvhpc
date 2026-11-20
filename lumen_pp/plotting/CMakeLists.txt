# CMakeLists.txt.in - Template for module folder

set(MODULE_NAME plotting)

set(OBJS_MODULE
  plot_and_project_1D.F90
  plot_check_and_launch.F90
  plot_gnuplot.F90
  plot_xcrysden.F90
  plot_cube.F90
  plot_interpolated_values.F90
  PROJECTION_plot.F90
  PROJECTION_setup.F90
  PROJECTION_perpendicular_sampling.F90
  PROJECTION_axis.F90
  PROJECTION_k_on_the_path_or_plane.F90
)
# CMakeLists.txt.in - Template for module folder

set(MODULE_NAME plotting)

# CMakeLists.txt.in - Template for module folder

set(MODULE_NAME plotting)

# CMakeLists.txt.in - Template for module folder

set(MODULE_NAME plotting)

# CMakeLists.txt.in - Template for module folder

set(MODULE_NAME plotting)

preprocess_fortran(PROCESSED_SOURCES ${OBJS_MODULE})

add_library(${MODULE_NAME}_lpp OBJECT ${PROCESSED_SOURCES})
set(GLOBAL_LPP_OBJECT_LIBS ${GLOBAL_LPP_OBJECT_LIBS} ${MODULE_NAME}_lpp CACHE INTERNAL "")

target_include_directories(${MODULE_NAME}_lpp PRIVATE ${CMAKE_CURRENT_SOURCE_DIR})
target_link_libraries(${MODULE_NAME}_lpp PRIVATE modules_src driver_src parser_src interpolate_src LPP_modules_lpp)
target_include_directories(${MODULE_NAME}_lpp PRIVATE ${CMAKE_CURRENT_SOURCE_DIR} ${CMAKE_BINARY_DIR}/src/modules/ ${CMAKE_BINARY_DIR}/src/driver/ ${CMAKE_BINARY_DIR}/src/parser/ ${CMAKE_BINARY_DIR}/src/interpolate/ ${CMAKE_BINARY_DIR}/lumen_pp/LPP_modules/)
