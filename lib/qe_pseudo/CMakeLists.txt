find_package(IOTK REQUIRED)
include(${CMAKE_SOURCE_DIR}/config/cmake/ParseObjectsToSources.cmake)

parse_object_list_to_sources(QE_PSEUDO_SOURCES
  "${CMAKE_CURRENT_SOURCE_DIR}/DOUBLE_project.dep"
  "${CMAKE_CURRENT_SOURCE_DIR}"
)

preprocess_fortran(PROCESSED_SOURCES ${QE_PSEUDO_SOURCES})
add_library(qe_pseudo STATIC ${PROCESSED_SOURCES})
target_include_directories(qe_pseudo PUBLIC ${CMAKE_CURRENT_SOURCE_DIR}  ${IOTK_INCLUDE_DIRS})
target_link_libraries(qe_pseudo
  PUBLIC
    ${IOTK_LIBRARIES}
)
target_include_directories(qe_pseudo
  PUBLIC
    ${CMAKE_CURRENT_BINARY_DIR}  # this is where CMake puts qe_pseudo_m.mod
)