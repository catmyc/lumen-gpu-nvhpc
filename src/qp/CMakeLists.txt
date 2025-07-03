# CMakeLists.txt.in - Template for module folder

set(MODULE_NAME qp)

set(OBJS_MODULE
QP_driver.F
QP_newton.F
QP_mpa.F
QP_interpolate_W.F
QP_ppa_cohsex.F
QP_ppa_EET_terminator.F
QP_logicals.F
QP_secant_driver.F
QP_real_axis.F
QP_W2Sc.F
QP_life_transitions.F
QP_secant.F
QP_bracket.F
QP_expand.F
QP_descriptions.F
QP_report_and_write.F
QP_Green_Function.F
QP_of.F
QP_states_simmetrize.F
XCo_driver.F
XCo_Hartree_Fock.F
XCo_local.F
XCo_report.F
)

file(GLOB MODULE_SOURCES
  CONFIGURE_DEPENDS
  ${CMAKE_CURRENT_SOURCE_DIR}/*.F
)

preprocess_fortran(PROCESSED_SOURCES ${OBJS_MODULE})

add_library(${MODULE_NAME}_src OBJECT ${PROCESSED_SOURCES})
set(GLOBAL_SRC_OBJECT_LIBS ${GLOBAL_SRC_OBJECT_LIBS} ${MODULE_NAME}_src CACHE INTERNAL "")

target_include_directories(${MODULE_NAME}_src PRIVATE ${CMAKE_CURRENT_SOURCE_DIR})

#devxlib
if (CMAKE_Fortran_COMPILER_ID STREQUAL "GNU")
    set(DEVXLIB_INCLUDE_DIR "/usr/lib/x86_64-linux-gnu/gfortran/gfortran/no_gpu/include" CACHE PATH "Path to libxc include directory")
elseif (CMAKE_Fortran_COMPILER_ID STREQUAL "Intel")
  set(DEVXLIB_INCLUDE_DIR "/usr/lib/x86_64-linux-gnu/intel/ifx/no_gpu/include/" CACHE PATH "Path to libxc include directory")
endif()
if(NOT DEVXLIB_INCLUDE_DIR STREQUAL "NOTFOUND")
  target_include_directories(${MODULE_NAME}_src PRIVATE ${DEVXLIB_INCLUDE_DIR})
else()
  message(WARNING "DevXlib include directory not found; some features might be disabled.")
endif()
target_link_libraries(${MODULE_NAME}_src PRIVATE modules_src parser_src qe_pseudo)
target_include_directories(${MODULE_NAME}_src PRIVATE ${CMAKE_CURRENT_SOURCE_DIR} ${CMAKE_BINARY_DIR}/src/modules/ ${CMAKE_BINARY_DIR}/src/parser/)