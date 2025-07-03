# CMakeLists.txt.in - Template for module folder

set(MODULE_NAME allocations)

set(OBJS_MODULE
${CMAKE_CURRENT_SOURCE_DIR}/X_ALLOC_parallel.F90 
${CMAKE_CURRENT_SOURCE_DIR}/X_ALLOC_global.F90 
${CMAKE_CURRENT_SOURCE_DIR}/X_ALLOC_elemental.F90 
${CMAKE_CURRENT_SOURCE_DIR}/MPA_ALLOC_parallel.F90 
${CMAKE_CURRENT_SOURCE_DIR}/DIPOLE_ALLOC_elemental.F90 
${CMAKE_CURRENT_SOURCE_DIR}/DIPOLE_ALLOC_global.F90
)

file(GLOB MODULE_SOURCES
  CONFIGURE_DEPENDS
  ${CMAKE_CURRENT_SOURCE_DIR}/*.F90
)

preprocess_fortran(PROCESSED_SOURCES ${OBJS_MODULE})

add_library(${MODULE_NAME}_src OBJECT ${PROCESSED_SOURCES})
set(GLOBAL_SRC_OBJECT_LIBS ${GLOBAL_SRC_OBJECT_LIBS} ${MODULE_NAME}_src CACHE INTERNAL "")

target_include_directories(${MODULE_NAME}_src PRIVATE ${CMAKE_CURRENT_SOURCE_DIR})

#devxlib
if (CMAKE_Fortran_COMPILER_ID STREQUAL "GNU")
    set(DEVXLIB_INCLUDE_DIR "/usr/lib/x86_64-linux-gnu/gfortran/gfortran/no_gpu/include" CACHE PATH "Path to libxc include directory")
elseif (CMAKE_Fortran_COMPILER_ID STREQUAL "Intel")
  set(DEVXLIB_INCLUDE_DIR "/usr/lib/x86_64-linux-gnu/intel/ifx/no_gpu/include/" CACHE PATH "Path to libxc include directory")
endif()
if(NOT DEVXLIB_INCLUDE_DIR STREQUAL "NOTFOUND")
  target_include_directories(${MODULE_NAME}_src PRIVATE ${DEVXLIB_INCLUDE_DIR})
else()
  message(WARNING "DevXlib include directory not found; some features might be disabled.")
endif()

target_link_libraries(${MODULE_NAME}_src PRIVATE modules_src driver_src)
target_include_directories(${MODULE_NAME}_src PRIVATE ${CMAKE_CURRENT_SOURCE_DIR} ${CMAKE_BINARY_DIR}/src/modules/ ${CMAKE_BINARY_DIR}/src/driver/)