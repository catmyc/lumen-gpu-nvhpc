# CMakeLists.txt.in - Template for module folder

set(MODULE_NAME tools)

set(OBJS_MODULE
)

file(GLOB MODULE_SOURCES
  CONFIGURE_DEPENDS
  ${CMAKE_CURRENT_SOURCE_DIR}/*.F90
)

# Add C files (manually or via globbing)
file(GLOB C_SOURCES
  CONFIGURE_DEPENDS
  ${CMAKE_CURRENT_SOURCE_DIR}/*.c
)

# Base C objects
set(C_OBJS
${CMAKE_CURRENT_SOURCE_DIR}/c_printing.c
${CMAKE_CURRENT_SOURCE_DIR}/io.c
${CMAKE_CURRENT_SOURCE_DIR}/memstat.c
${CMAKE_CURRENT_SOURCE_DIR}/stack.c
)

# Conditional C objects based on OpenMP support
if(ENABLE_OPENMP)
    list(APPEND C_OBJS ${CMAKE_CURRENT_SOURCE_DIR}/ct_cptimer.c)
endif()

preprocess_fortran(PROCESSED_SOURCES ${OBJS_MODULE})

add_library(${MODULE_NAME}_src OBJECT ${PROCESSED_SOURCES} ${C_OBJS})
set(GLOBAL_SRC_OBJECT_LIBS ${GLOBAL_SRC_OBJECT_LIBS} ${MODULE_NAME}_src CACHE INTERNAL "")

# === Wrapper flags ===
target_compile_definitions(${MODULE_NAME}_src PRIVATE ${EXECUTABLE_NAMES} _FORTRAN_US _C_US ${PRECISION_DEFINITION})
target_include_directories(${MODULE_NAME}_src PRIVATE ${LUMEN_INCLUDE_DIRS})
target_include_directories(${MODULE_NAME}_src PRIVATE ${CMAKE_CURRENT_SOURCE_DIR})