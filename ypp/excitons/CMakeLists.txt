# CMakeLists.txt.in - Template for module folder

set(MODULE_NAME excitons)

set(OBJS_MODULE
  excitons_driver.F90
  excitons_get_user_states.F90
  excitons_sort_and_report.F90
  excitons_find_degeneracies.F90
  excitons_spin.F90
  excitons_read.F90
  excitons_interpolate_setup.F90
  excitons_bands.F90
  excitons_amplitudes.F90
  excitons_WFs.F90
  excitons_degeneracy_average.F90
  excitons_kinematics.F90
  excitons_symmetries.F90
  excitons_lifetimes.F90
)
# CMakeLists.txt.in - Template for module folder

set(MODULE_NAME excitons)

# CMakeLists.txt.in - Template for module folder

set(MODULE_NAME excitons)

# CMakeLists.txt.in - Template for module folder

set(MODULE_NAME excitons)

# CMakeLists.txt.in - Template for module folder

set(MODULE_NAME excitons)

preprocess_fortran(PROCESSED_SOURCES ${OBJS_MODULE})

add_library(${MODULE_NAME}_ypp OBJECT ${PROCESSED_SOURCES})
set(GLOBAL_YPP_OBJECT_LIBS ${GLOBAL_YPP_OBJECT_LIBS} ${MODULE_NAME}_ypp CACHE INTERNAL "")

target_include_directories(${MODULE_NAME}_ypp PRIVATE ${CMAKE_CURRENT_SOURCE_DIR})

target_link_libraries(${MODULE_NAME}_ypp PRIVATE modules_src linear_algebra_src interpolate_src allocations_src parser_src YPPmodules_ypp)
target_include_directories(${MODULE_NAME}_ypp PRIVATE ${CMAKE_CURRENT_SOURCE_DIR} ${CMAKE_BINARY_DIR}/src/modules/ ${CMAKE_BINARY_DIR}/src/interpolate/ ${CMAKE_BINARY_DIR}/src/linear_algebra/ ${CMAKE_BINARY_DIR}/src/allocations ${CMAKE_BINARY_DIR}/src/parser ${CMAKE_BINARY_DIR}/ypp/YPPmodules/)
