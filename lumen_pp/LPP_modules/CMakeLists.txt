# CMakeLists.txt.in - Template for module folder

set(MODULE_NAME LPP_modules)

set(OBJS_MODULE
  mod_LPP.F90
  mod_LPP_symm.F90
  mod_LPP_interfaces.F90
  mod_LPP_post_bse.F90
  LPP_SET_defaults.F90
)
# CMakeLists.txt.in - Template for module folder

set(MODULE_NAME LPP_modules)

# CMakeLists.txt.in - Template for module folder

set(MODULE_NAME LPP_modules)

# CMakeLists.txt.in - Template for module folder

set(MODULE_NAME LPP_modules)

# CMakeLists.txt.in - Template for module folder

set(MODULE_NAME LPP_modules)

preprocess_fortran(PROCESSED_SOURCES ${OBJS_MODULE})

add_library(${MODULE_NAME}_lpp OBJECT ${PROCESSED_SOURCES})
set(GLOBAL_LPP_OBJECT_LIBS ${GLOBAL_LPP_OBJECT_LIBS} ${MODULE_NAME}_lpp CACHE INTERNAL "")

target_include_directories(${MODULE_NAME}_lpp PRIVATE ${CMAKE_CURRENT_SOURCE_DIR})
target_link_libraries(${MODULE_NAME}_lpp PRIVATE modules_src parser_src interpolate_src)
target_include_directories(${MODULE_NAME}_lpp PRIVATE ${CMAKE_CURRENT_SOURCE_DIR} ${CMAKE_BINARY_DIR}/src/modules/ ${CMAKE_BINARY_DIR}/src/parser/ ${CMAKE_BINARY_DIR}/src/interpolate/)
