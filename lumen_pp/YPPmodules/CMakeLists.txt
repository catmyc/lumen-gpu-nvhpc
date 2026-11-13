# CMakeLists.txt.in - Template for module folder

set(MODULE_NAME YPPmodules)

set(OBJS_MODULE
  mod_YPP.F90
  mod_YPP_symm.F90
  mod_YPP_interfaces.F90
  mod_YPP_post_bse.F90
  YPP_SET_defaults.F90
)
# CMakeLists.txt.in - Template for module folder

set(MODULE_NAME YPPmodules)

# CMakeLists.txt.in - Template for module folder

set(MODULE_NAME YPPmodules)

# CMakeLists.txt.in - Template for module folder

set(MODULE_NAME YPPmodules)

# CMakeLists.txt.in - Template for module folder

set(MODULE_NAME YPPmodules)

preprocess_fortran(PROCESSED_SOURCES ${OBJS_MODULE})

add_library(${MODULE_NAME}_ypp OBJECT ${PROCESSED_SOURCES})
set(GLOBAL_YPP_OBJECT_LIBS ${GLOBAL_YPP_OBJECT_LIBS} ${MODULE_NAME}_ypp CACHE INTERNAL "")

target_include_directories(${MODULE_NAME}_ypp PRIVATE ${CMAKE_CURRENT_SOURCE_DIR})
target_link_libraries(${MODULE_NAME}_ypp PRIVATE modules_src parser_src interpolate_src)
target_include_directories(${MODULE_NAME}_ypp PRIVATE ${CMAKE_CURRENT_SOURCE_DIR} ${CMAKE_BINARY_DIR}/src/modules/ ${CMAKE_BINARY_DIR}/src/parser/ ${CMAKE_BINARY_DIR}/src/interpolate/)
