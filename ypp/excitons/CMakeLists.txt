# CMakeLists.txt.in - Template for module folder

set(MODULE_NAME excitons)

set(OBJS_MODULE
excitons_driver.F
excitons_sort_and_report.F
excitons_find_degeneracies.F
excitons_spin.F
excitons_read.F
excitons_interpolate_setup.F
excitons_bands.F
excitons_amplitudes.F
excitons_WFs.F
excitons_degeneracy_average.F
excitons_kinematics.F
)

file(GLOB MODULE_SOURCES
  CONFIGURE_DEPENDS
  ${CMAKE_CURRENT_SOURCE_DIR}/*.F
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