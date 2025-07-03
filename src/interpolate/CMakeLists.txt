# CMakeLists.txt.in - Template for module folder

set(MODULE_NAME interpolate)

set(OBJS_MODULE
INTERPOLATION_driver_seed.F
INTERPOLATION_driver_do.F
INTERPOLATION_driver_end.F
INTERPOLATION_BZ_coeff.F
INTERPOLATION_BZ.F
INTERPOLATION_BZ_setup.F
INTERPOLATION_coefficients.F
INTERPOLATION_fourier.F
INTERPOLATION_create_the_grid.F
INTERPOLATION_vec_in_star.F
INTERPOLATION_nearest_E.F
INTERPOLATION_nearest_k.F
INTERPOLATION_integral_respect.F
)

file(GLOB MODULE_SOURCES
  CONFIGURE_DEPENDS
  ${CMAKE_CURRENT_SOURCE_DIR}/*.F
)

preprocess_fortran(PROCESSED_SOURCES ${OBJS_MODULE})

add_library(${MODULE_NAME}_src OBJECT ${PROCESSED_SOURCES})
set(GLOBAL_SRC_OBJECT_LIBS ${GLOBAL_SRC_OBJECT_LIBS} ${MODULE_NAME}_src CACHE INTERNAL "")

target_include_directories(${MODULE_NAME}_src PRIVATE ${CMAKE_CURRENT_SOURCE_DIR})
target_link_libraries(${MODULE_NAME}_src PRIVATE modules_src parser_src qe_pseudo)
target_include_directories(${MODULE_NAME}_src PRIVATE ${CMAKE_CURRENT_SOURCE_DIR} ${CMAKE_BINARY_DIR}/src/modules/ ${CMAKE_BINARY_DIR}/src/parser/)