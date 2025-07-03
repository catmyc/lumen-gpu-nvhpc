# CMakeLists.txt.in - Template for module folder

set(MODULE_NAME gpu_test)

set(OBJS_MODULE
${CMAKE_CURRENT_SOURCE_DIR}/saxpy_explicit.F90
${CMAKE_CURRENT_SOURCE_DIR}/GPU_test.F90
${CMAKE_CURRENT_SOURCE_DIR}/startup.F90
)

file(GLOB MODULE_SOURCES
  CONFIGURE_DEPENDS
  ${CMAKE_CURRENT_SOURCE_DIR}/*.F90
)

preprocess_fortran(PROCESSED_SOURCES ${OBJS_MODULE})

add_library(${MODULE_NAME}_src OBJECT ${PROCESSED_SOURCES})
set(GLOBAL_SRC_OBJECT_LIBS ${GLOBAL_SRC_OBJECT_LIBS} ${MODULE_NAME}_src CACHE INTERNAL "")

target_include_directories(${MODULE_NAME}_src
  PRIVATE
    ${CMAKE_CURRENT_SOURCE_DIR}
    ${CMAKE_BINARY_DIR}/src/gpu_test_mod
)

target_link_libraries(${MODULE_NAME}_src PRIVATE gpu_test_mod_src)
#target_link_libraries(${MODULE_NAME}_src PRIVATE ${CMAKE_SOURCE_DIR}/mod_data)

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
#data_m
set(DATA_M_INCLUDE_DIR "/usr/lib/x86_64-linux-gnu/gfortran/gfortran/no_gpu/include/" CACHE PATH "Path to ydiago include directory")
set(DATA_M_LIBRARY_PATH "/usr/lib/x86_64-linux-gnu/libicudata.a" CACHE FILEPATH "Path to ydiago library")

target_include_directories(${MODULE_NAME}_src PRIVATE ${DATAM_M_INCLUDE_DIR})
target_link_libraries(${MODULE_NAME}_src PRIVATE ${DATA_M_LIBRARY_PATH})
