# CMakeLists.txt.in - Template for module folder

set(MODULE_NAME matrices)

# Conditional objects based on SCALAPACK support
if(WITH_SCALAPACK)
    set(SLK_objects
        SLK_matrix_init.F90
    )
endif()

set(OBJS_MODULE
${SLK_objects}
MATRIX_init.F90
MATRIX_duplicate.F90
MATRIX_transfer_side_crop.F90
MATRIX_BSE_to_PAR.F90
MATRIX_PAR_to_from_PAR.F90
MATRIX_transfer.F90
MATRIX_transpose.F90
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
target_include_directories(${MODULE_NAME}_src PRIVATE ${CMAKE_CURRENT_SOURCE_DIR} ${CMAKE_BINARY_DIR}/src/modules/ ${CMAKE_BINARY_DIR}/src/driver/)