# CMakeLists.txt.in - Template for module folder

set(MODULE_NAME pol_function)

set(OBJS_MODULE
OPTICS_driver.F90
OPTICS_select_q_and_G.F90
X_drude.F90
X_half_mat_check.F90
X_pre_setup.F90
X_eh_setup.F90
X_dielectric_matrix.F90
X_irredux.F90
X_irredux_residuals.F90
X_redux.F90
X_AVERAGE_do_it.F90
X_AVERAGE_setup.F90
X_OUTPUT.F90
#$(ELPH_objects)
X_GreenF_convoluted.F90
X_delta_part.F90
X_GreenF_analytical.F90
X_Double_Grid_setup.F90
X_mat_filling.F90
)

file(GLOB MODULE_SOURCES
  CONFIGURE_DEPENDS
  ${CMAKE_CURRENT_SOURCE_DIR}/*.F90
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