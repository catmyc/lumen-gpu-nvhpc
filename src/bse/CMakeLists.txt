# CMakeLists.txt.in - Template for module folder

set(MODULE_NAME bse)

set(OBJS_MODULE
K_blocks.F
K_driver_init.F
K_dipoles.F
K_IP.F
K_IP_sort.F
K_Transitions_setup.F
K_Transition_check.F
K_driver.F
BSE_utilities.F
K_WF_phases.F
K_fill_block_cyclic.F
YDIAGO_driver.F
K_kernel.F
K_correlation_collisions_dir.F
K_correlation_collisions_std.F
K_exchange_collisions.F
K_correlation_kernel_dir.F
K_correlation_kernel_std.F
K_exchange_kernel.F
K_restart.F
K_solvers.F
K_Haydock.F
K_Haydock_response.F
K_Haydock_gather.F
K_Haydock_scatter.F
K_screened_interaction.F
K_inversion_do_it_full.F
EPS_via_perturbative_inversion.F
K_inversion_driver.F
K_diagonal.F
K_inversion_Lo.F
K_inversion_restart.F
K_inversion_engine.F
K_diago_driver.F
K_diago_left_residuals.F
K_diago_right_residuals.F
K_diago_overlap_matrix.F
K_diago_perturbative.F
K_diago_response_functions.F
K_eps_interpolate.F
K_observables.F
K_multiply_by_V.F
K_multiply_by_V_transpose.F
K_dot_product.F
K_components_folded_in_serial_arrays.F
K_stored_in_a_big_matrix.F
PL_diago_residual.F
PL_via_perturbative_inversion.F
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
#ydiago
set(YDIAGO_INCLUDE_DIR "/usr/lib/x86_64-linux-gnu/gfortran/gfortran/no_gpu/include/" CACHE PATH "Path to ydiago include directory")
set(YDIAGO_LIBRARY_PATH "/usr/lib/x86_64-linux-gnu/gfortran/gfortran/no_gpu/lib/libydiago.a" CACHE FILEPATH "Path to ydiago library")

target_include_directories(${MODULE_NAME}_src PRIVATE ${YDIAGO_INCLUDE_DIR})
target_link_libraries(${MODULE_NAME}_src PRIVATE ${YDIAGO_LIBRARY_PATH})
target_link_libraries(${MODULE_NAME}_src PRIVATE modules_src parser_src qe_pseudo driver_src)
target_include_directories(${MODULE_NAME}_src PRIVATE ${CMAKE_CURRENT_SOURCE_DIR} ${CMAKE_BINARY_DIR}/src/modules/ ${CMAKE_BINARY_DIR}/src/parser/  ${CMAKE_BINARY_DIR}/src/modules/ ${CMAKE_BINARY_DIR}/src/driver/)