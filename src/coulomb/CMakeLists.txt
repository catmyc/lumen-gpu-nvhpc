# CMakeLists.txt.in - Template for module folder

set(MODULE_NAME coulomb)

set(OBJS_MODULE
col_driver.F90
rim.F90
rim_integrate_v.F90
rim_integrate_w.F90
rim_spherical.F90
bessel_F2.F90
bessel_F3.F90
bessel_F4.F90
bessel_F5.F90
bessel_F6.F90
bessel_J0.F90
cutoff_driver.F90
cutoff_sphere.F90
cutoff_box.F90
cutoff_test.F90
cutoff_cylinder.F90
cutoff_ws.F90
cutoff_ws_tools.F90
cutoff_slab.F90
)

file(GLOB MODULE_SOURCES
  CONFIGURE_DEPENDS
  ${CMAKE_CURRENT_SOURCE_DIR}/*.F90
)

preprocess_fortran(PROCESSED_SOURCES ${OBJS_MODULE})

add_library(${MODULE_NAME}_src OBJECT ${PROCESSED_SOURCES})
set(GLOBAL_SRC_OBJECT_LIBS ${GLOBAL_SRC_OBJECT_LIBS} ${MODULE_NAME}_src CACHE INTERNAL "")

target_include_directories(${MODULE_NAME}_src PRIVATE ${CMAKE_CURRENT_SOURCE_DIR})
target_link_libraries(${MODULE_NAME}_src PRIVATE modules_src driver_src parser_src)
target_include_directories(${MODULE_NAME}_src PRIVATE ${CMAKE_CURRENT_SOURCE_DIR} ${CMAKE_BINARY_DIR}/src/modules/ ${CMAKE_BINARY_DIR}/src/parser/ ${CMAKE_BINARY_DIR}/src/driver/)
#devxlib
#if (CMAKE_Fortran_COMPILER_ID STREQUAL "GNU")
#    set(DEVXLIB_INCLUDE_DIR "/usr/lib/x86_64-linux-gnu/gfortran/gfortran/no_gpu/include" CACHE PATH "Path to libxc include directory")
#elseif (CMAKE_Fortran_COMPILER_ID STREQUAL "Intel")
#  set(DEVXLIB_INCLUDE_DIR "/usr/lib/x86_64-linux-gnu/intel/ifx/no_gpu/include/" CACHE PATH "Path to libxc include directory")
#endif()
#target_include_directories(${MODULE_NAME}_src PRIVATE ${DEVXLIB_INCLUDE_DIR})