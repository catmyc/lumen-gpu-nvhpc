# CMakeLists.txt.in - Template for module folder

set(MODULE_NAME interpolate)

set(OBJS_MODULE
  mod_interpolate.F90
  mod_interpolate_tools.F90
  INTERPOLATION_driver_seed.F90
  INTERPOLATION_driver_do.F90
  INTERPOLATION_driver_end.F90
  INTERPOLATION_BZ_coeff.F90
  INTERPOLATION_BZ.F90
  INTERPOLATION_BZ_setup.F90
  INTERPOLATION_coefficients.F90
  INTERPOLATION_fourier.F90
  INTERPOLATION_create_the_grid.F90
  INTERPOLATION_vec_in_star.F90
  INTERPOLATION_nearest_E.F90
  INTERPOLATION_nearest_k.F90
  INTERPOLATION_integral_respect.F90
)

file(GLOB MODULE_SOURCES
  CONFIGURE_DEPENDS
  ${CMAKE_CURRENT_SOURCE_DIR}/*.F90
)

preprocess_fortran(PROCESSED_SOURCES ${OBJS_MODULE})

add_library(${MODULE_NAME}_src OBJECT ${PROCESSED_SOURCES})
set(GLOBAL_SRC_OBJECT_LIBS ${GLOBAL_SRC_OBJECT_LIBS} ${MODULE_NAME}_src CACHE INTERNAL "")

target_include_directories(${MODULE_NAME}_src PRIVATE ${CMAKE_CURRENT_SOURCE_DIR})
target_link_libraries(${MODULE_NAME}_src PRIVATE modules_src parser_src qe_pseudo)
target_include_directories(${MODULE_NAME}_src PRIVATE ${CMAKE_CURRENT_SOURCE_DIR} ${CMAKE_BINARY_DIR}/src/modules/ ${CMAKE_BINARY_DIR}/src/parser/)
