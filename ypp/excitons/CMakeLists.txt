# CMakeLists.txt.in - Template for module folder

set(MODULE_NAME excitons)

set(OBJS_MODULE
excitons_driver.F90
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
)

file(GLOB MODULE_SOURCES
  CONFIGURE_DEPENDS
  ${CMAKE_CURRENT_SOURCE_DIR}/*.F90
)

preprocess_fortran(PROCESSED_SOURCES ${OBJS_MODULE})

add_library(${MODULE_NAME}_ypp OBJECT ${PROCESSED_SOURCES})
set(GLOBAL_YPP_OBJECT_LIBS ${GLOBAL_YPP_OBJECT_LIBS} ${MODULE_NAME}_ypp CACHE INTERNAL "")

target_include_directories(${MODULE_NAME}_ypp PRIVATE ${CMAKE_CURRENT_SOURCE_DIR})

# Add dependency from src/qp
if(TARGET dipole_src)
  target_sources(${MODULE_NAME}_ypp PRIVATE $<TARGET_OBJECTS:dipole_src>)
endif()
target_link_libraries(${MODULE_NAME}_ypp PRIVATE modules_src driver_src)
target_include_directories(${MODULE_NAME}_ypp PRIVATE ${CMAKE_CURRENT_SOURCE_DIR} ${CMAKE_BINARY_DIR}/src/modules/ ${CMAKE_BINARY_DIR}/src/driver/)