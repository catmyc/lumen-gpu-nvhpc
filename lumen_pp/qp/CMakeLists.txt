# CMakeLists.txt.in - Template for module folder

set(MODULE_NAME qp)

set(OBJS_MODULE
  QP_DBs_create_and_modify.F90
  QP_DBs_manipulate.F90
  QP_DB_expand.F90
)
# CMakeLists.txt.in - Template for module folder

set(MODULE_NAME qp)

# CMakeLists.txt.in - Template for module folder

set(MODULE_NAME qp)

# CMakeLists.txt.in - Template for module folder

set(MODULE_NAME qp)

# CMakeLists.txt.in - Template for module folder

set(MODULE_NAME qp)

preprocess_fortran(PROCESSED_SOURCES ${OBJS_MODULE})

add_library(${MODULE_NAME}_ypp OBJECT ${PROCESSED_SOURCES})
set(GLOBAL_YPP_OBJECT_LIBS ${GLOBAL_YPP_OBJECT_LIBS} ${MODULE_NAME}_ypp CACHE INTERNAL "")

target_include_directories(${MODULE_NAME}_ypp PRIVATE ${CMAKE_CURRENT_SOURCE_DIR})

# Add dependency from src/qp
if(TARGET qp_src)
  target_sources(qp_ypp PRIVATE $<TARGET_OBJECTS:qp_src>)
endif()
target_link_libraries(${MODULE_NAME}_ypp PRIVATE modules_src YPPmodules_ypp)
target_include_directories(${MODULE_NAME}_ypp PRIVATE ${CMAKE_CURRENT_SOURCE_DIR} ${CMAKE_BINARY_DIR}/src/modules/ ${CMAKE_BINARY_DIR}/lumen_pp/YPPmodules/)
