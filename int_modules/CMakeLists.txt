# CMakeLists.txt.in - Template for module folder

set(MODULE_NAME int_modules)

set(OBJS_MODULE
  mod_com2y.F90
  mod_wf2y.F90
  mod_xc2y.F90
)

file(GLOB MODULE_SOURCES
  CONFIGURE_DEPENDS
  ${CMAKE_CURRENT_SOURCE_DIR}/*.F90
)

preprocess_fortran(PROCESSED_SOURCES ${OBJS_MODULE})

add_library(${MODULE_NAME}_src OBJECT ${PROCESSED_SOURCES})

target_include_directories(${MODULE_NAME}_src PRIVATE ${CMAKE_CURRENT_SOURCE_DIR})

if(LIBXC_FOUND_BY_PACKAGE)
  target_include_directories(${MODULE_NAME}_src PRIVATE ${LIBXC_INCLUDE_DIR})
  target_link_libraries(${MODULE_NAME}_src PRIVATE Libxc::Libxc)
else()
  target_include_directories(${MODULE_NAME}_src PRIVATE ${LIBXC_INCLUDE_DIR})
  target_link_libraries(${MODULE_NAME}_src PRIVATE ${LIBXC_LIBRARY})
  #target_link_libraries(${MODULE_NAME}_src PRIVATE ${2Y_OBJECT_LIBS} ${LIBXC_LIBRARY})
endif()

# === Manual Config for Libxc ===
# Default values, can be overridden with -D at CMake invocation
#set(LIBXC_INCLUDE_DIR "/usr/include" CACHE PATH "Path to libxc include directory")
#set(LIBXC_LIBRARY_PATH "/usr/lib/x86_64-linux-gnu/libxc.so" CACHE FILEPATH "Path to libxc library")

if(EXISTS "${LIBXC_INCLUDE_DIR}/xc_f03_lib_m.mod")
  message(STATUS "Found Libxc Fortran module in ${LIBXC_INCLUDE_DIR}")
else()
  message(FATAL_ERROR "Libxc Fortran module (xc_f03_lib_m.mod) not found in ${LIBXC_INCLUDE_DIR}")
endif()
target_include_directories(${MODULE_NAME}_src PRIVATE ${LIBXC_INCLUDE_DIR})
target_link_libraries(${MODULE_NAME}_src PRIVATE modules_src driver_src)
target_include_directories(${MODULE_NAME}_src PRIVATE ${CMAKE_CURRENT_SOURCE_DIR} ${CMAKE_BINARY_DIR}/src/modules/ ${CMAKE_BINARY_DIR}/src/driver/)
