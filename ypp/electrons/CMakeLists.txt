# CMakeLists.txt.in - Template for module folder

set(MODULE_NAME electrons)

set(OBJS_MODULE
electrons_driver.F
electrons_spin_factors.F
electrons_pdos_factors.F
electrons_magn_factors.F
electrons_dos.F
electrons_dos_elemental.F
electrons_dos_setup.F
electrons_density.F
electrons_bands.F
electrons_WFs.F
electrons_current.F
electrons_magnetization.F
electrons_bands_interpolate.F
electrons_spin_and_magn_interpolate.F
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