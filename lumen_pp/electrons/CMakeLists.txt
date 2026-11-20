# CMakeLists.txt.in - Template for module folder

set(MODULE_NAME electrons)

set(OBJS_MODULE
  electrons_driver.F90
  electrons_spin_factors.F90
  electrons_pdos_factors.F90
  electrons_magn_factors.F90
  electrons_dos.F90
  electrons_dos_elemental.F90
  electrons_dos_setup.F90
  electrons_density.F90
  electrons_bands.F90
  electrons_symmetries.F90
  electrons_WFs.F90
  electrons_current.F90
  electrons_magnetization.F90
  electrons_bands_interpolate.F90
  electrons_spin_and_magn_interpolate.F90
  transitions_symmetries.F90
)
# CMakeLists.txt.in - Template for module folder

set(MODULE_NAME electrons)

# CMakeLists.txt.in - Template for module folder

set(MODULE_NAME electrons)

# CMakeLists.txt.in - Template for module folder

set(MODULE_NAME electrons)

# CMakeLists.txt.in - Template for module folder

set(MODULE_NAME electrons)

preprocess_fortran(PROCESSED_SOURCES ${OBJS_MODULE})

add_library(${MODULE_NAME}_lpp OBJECT ${PROCESSED_SOURCES})
set(GLOBAL_LPP_OBJECT_LIBS ${GLOBAL_LPP_OBJECT_LIBS} ${MODULE_NAME}_lpp CACHE INTERNAL "")

target_include_directories(${MODULE_NAME}_lpp PRIVATE ${CMAKE_CURRENT_SOURCE_DIR})
target_link_libraries(${MODULE_NAME}_lpp PRIVATE modules_src interface_src interpolate_src parser_src linear_algebra_src LPP_modules_lpp)
target_include_directories(${MODULE_NAME}_lpp PRIVATE ${CMAKE_CURRENT_SOURCE_DIR} ${CMAKE_BINARY_DIR}/src/modules/ ${CMAKE_BINARY_DIR}/src/interface/ ${CMAKE_BINARY_DIR}/src/interpolate/ ${CMAKE_BINARY_DIR}/src/parser/ ${CMAKE_BINARY_DIR}/src/linear_algebra/ ${CMAKE_BINARY_DIR}/lumen_pp/LPP_modules/)
