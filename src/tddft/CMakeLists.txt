# CMakeLists.txt.in - Template for module folder

set(MODULE_NAME tddft)

set(OBJS_MODULE
  #TDDFT_BSK_2_FXC.F90       # Old nanoquanta kernel. Broken feature
  #TDDFT_BSK_disk_2_FXC.F90  # Old nanoquanta kernel. Broken feature
  TDDFT_do_X_W_typs.F90
  TDDFT_ALDA_G_space.F90
  TDDFT_ALDA_lower_cutoff.F90
  TDDFT_ALDA_eh_space_R_kernel.F90
  TDDFT_ALDA_eh_space_G_collisions_L.F90
  TDDFT_ALDA_eh_space_G_collisions_R.F90
  TDDFT_ALDA_eh_space_G_kernel.F90
  TDDFT_PF_coefficient.F90
)

file(GLOB MODULE_SOURCES
  CONFIGURE_DEPENDS
  ${CMAKE_CURRENT_SOURCE_DIR}/*.F90
)

preprocess_fortran(PROCESSED_SOURCES ${OBJS_MODULE})

add_library(${MODULE_NAME}_src OBJECT ${PROCESSED_SOURCES})
set(GLOBAL_SRC_OBJECT_LIBS ${GLOBAL_SRC_OBJECT_LIBS} ${MODULE_NAME}_src CACHE INTERNAL "")

target_include_directories(${MODULE_NAME}_src PRIVATE ${CMAKE_CURRENT_SOURCE_DIR})

target_link_libraries(${MODULE_NAME}_src PRIVATE modules_src parser_src qe_pseudo driver_src)
target_include_directories(${MODULE_NAME}_src PRIVATE ${CMAKE_CURRENT_SOURCE_DIR} ${CMAKE_BINARY_DIR}/src/modules/ ${CMAKE_BINARY_DIR}/src/parser/  ${CMAKE_BINARY_DIR}/src/modules/ ${CMAKE_BINARY_DIR}/src/linear_algebra/)
