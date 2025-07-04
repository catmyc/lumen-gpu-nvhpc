# CMakeLists.txt.in - Template for module folder

set(MODULE_NAME bse)

set(OBJS_MODULE
K_blocks.F90
K_driver_init.F90
K_dipoles.F90
K_IP.F90
K_IP_sort.F90
K_Transitions_setup.F90
K_Transition_check.F90
K_driver.F90
BSE_utilities.F90
K_WF_phases.F90
K_fill_block_cyclic.F90
#LDIAGO_driver.F90
K_kernel.F90
K_correlation_collisions_dir.F90
K_correlation_collisions_std.F90
K_exchange_collisions.F90
K_correlation_kernel_dir.F90
K_correlation_kernel_std.F90
K_exchange_kernel.F90
K_restart.F90
K_solvers.F90
K_Haydock.F90
K_Haydock_response.F90
K_Haydock_gather.F90
K_Haydock_scatter.F90
K_screened_interaction.F90
K_inversion_do_it_full.F90
EPS_via_perturbative_inversion.F90
K_inversion_driver.F90
K_diagonal.F90
K_inversion_Lo.F90
K_inversion_restart.F90
K_inversion_engine.F90
K_diago_driver.F90
K_diago_left_residuals.F90
K_diago_right_residuals.F90
K_diago_overlap_matrix.F90
K_diago_perturbative.F90
K_diago_response_functions.F90
K_eps_interpolate.F90
K_observables.F90
K_multiply_by_V.F90
K_multiply_by_V_transpose.F90
K_dot_product.F90
K_components_folded_in_serial_arrays.F90
K_stored_in_a_big_matrix.F90
PL_diago_residual.F90
PL_via_perturbative_inversion.F90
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
#ldiago
set(LDIAGO_INCLUDE_DIR "${CMAKE_SOURCE_DIR}/lib/external/gfortran/mpifort/diago/no_gpu/include/" CACHE PATH "Path to ldiago include directory")
set(LDIAGO_LIBRARY_PATH "${CMAKE_SOURCE_DIR}/lib/external/gfortran/mpifort/diago/no_gpu/lib//libldiago.a" CACHE FILEPATH "Path to ldiago library")

target_include_directories(${MODULE_NAME}_src PRIVATE ${LDIAGO_INCLUDE_DIR})
target_link_libraries(${MODULE_NAME}_src PRIVATE ${LDIAGO_LIBRARY_PATH})
target_link_libraries(${MODULE_NAME}_src PRIVATE modules_src parser_src qe_pseudo driver_src)
target_include_directories(${MODULE_NAME}_src PRIVATE ${CMAKE_CURRENT_SOURCE_DIR} ${CMAKE_BINARY_DIR}/src/modules/ ${CMAKE_BINARY_DIR}/src/parser/  ${CMAKE_BINARY_DIR}/src/modules/ ${CMAKE_BINARY_DIR}/src/driver/)
