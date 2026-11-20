# CMakeLists.txt.in - Template for module folder

set(MODULE_NAME dipoles)

set(OBJS_MODULE
  DIPOLE_ypp_driver.F90
)
# CMakeLists.txt.in - Template for module folder

set(MODULE_NAME dipoles)

# CMakeLists.txt.in - Template for module folder

set(MODULE_NAME dipoles)

# CMakeLists.txt.in - Template for module folder

set(MODULE_NAME dipoles)

# CMakeLists.txt.in - Template for module folder

set(MODULE_NAME dipoles)

preprocess_fortran(PROCESSED_SOURCES ${OBJS_MODULE})

add_library(${MODULE_NAME}_lpp OBJECT ${PROCESSED_SOURCES})
set(GLOBAL_LPP_OBJECT_LIBS ${GLOBAL_LPP_OBJECT_LIBS} ${MODULE_NAME}_lpp CACHE INTERNAL "")

target_include_directories(${MODULE_NAME}_lpp PRIVATE ${CMAKE_CURRENT_SOURCE_DIR})

# Add dependency from src/qp
if(TARGET ${MODULE_NAME}_src)
  target_sources(${MODULE_NAME}_lpp PRIVATE $<TARGET_OBJECTS:${MODULE_NAME}_src>)
endif()
target_link_libraries(${MODULE_NAME}_lpp PRIVATE modules_src allocations_src parser_src interpolate_src LPP_modules_lpp)
target_include_directories(${MODULE_NAME}_lpp PRIVATE ${CMAKE_CURRENT_SOURCE_DIR} ${CMAKE_BINARY_DIR}/src/modules/ ${CMAKE_BINARY_DIR}/src/allocations/ ${CMAKE_BINARY_DIR}/src/parser/ ${CMAKE_BINARY_DIR}/src/interpolate/ ${CMAKE_BINARY_DIR}/lumen_pp/LPP_modules/)
