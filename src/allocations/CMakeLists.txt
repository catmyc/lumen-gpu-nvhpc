# CMakeLists.txt.in - Template for module folder

set(MODULE_NAME allocations)

set(OBJS_MODULE
mod_ALLOC.F90
X_ALLOC_parallel.F90 
X_ALLOC_global.F90 
X_ALLOC_elemental.F90 
MPA_ALLOC_parallel.F90 
DIPOLE_ALLOC_elemental.F90 
DIPOLE_ALLOC_global.F90
)

file(GLOB MODULE_SOURCES
  CONFIGURE_DEPENDS
  ${CMAKE_CURRENT_SOURCE_DIR}/*.F90
)

preprocess_fortran(PROCESSED_SOURCES ${OBJS_MODULE})

add_library(${MODULE_NAME}_src OBJECT ${PROCESSED_SOURCES})
set(GLOBAL_SRC_OBJECT_LIBS ${GLOBAL_SRC_OBJECT_LIBS} ${MODULE_NAME}_src CACHE INTERNAL "")

target_include_directories(${MODULE_NAME}_src PRIVATE ${CMAKE_CURRENT_SOURCE_DIR})

target_link_libraries(${MODULE_NAME}_src PRIVATE modules_src driver_src)
target_include_directories(${MODULE_NAME}_src PRIVATE ${CMAKE_CURRENT_SOURCE_DIR} ${CMAKE_BINARY_DIR}/src/modules/ ${CMAKE_BINARY_DIR}/src/driver/ ${DEVXLIB_INCLUDE_DIR})
