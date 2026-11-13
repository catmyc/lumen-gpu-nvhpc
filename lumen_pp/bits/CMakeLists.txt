# CMakeLists.txt.in - Template for module folder

set(MODULE_NAME bits)

set(OBJS_MODULE
  WANNIER_driver.F90
  WF_map_perturbative_SOC.F90
)
# CMakeLists.txt.in - Template for module folder

set(MODULE_NAME bits)

# CMakeLists.txt.in - Template for module folder

set(MODULE_NAME bits)

# CMakeLists.txt.in - Template for module folder

set(MODULE_NAME bits)

# CMakeLists.txt.in - Template for module folder

set(MODULE_NAME bits)

preprocess_fortran(PROCESSED_SOURCES ${OBJS_MODULE})

add_library(${MODULE_NAME}_ypp OBJECT ${PROCESSED_SOURCES})
set(GLOBAL_YPP_OBJECT_LIBS ${GLOBAL_YPP_OBJECT_LIBS} ${MODULE_NAME}_ypp CACHE INTERNAL "")

target_include_directories(${MODULE_NAME}_ypp PRIVATE ${CMAKE_CURRENT_SOURCE_DIR})
target_link_libraries(${MODULE_NAME}_ypp PRIVATE modules_src YPPmodules_ypp)
target_include_directories(${MODULE_NAME}_ypp PRIVATE ${CMAKE_CURRENT_SOURCE_DIR} ${CMAKE_BINARY_DIR}/src/modules/ ${CMAKE_BINARY_DIR}/lumen_pp/YPPmodules/)
