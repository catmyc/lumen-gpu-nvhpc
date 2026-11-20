# CMakeLists.txt.in - Template for module folder

set(MODULE_NAME bse)

if(WITH_SLEPC)
	set(SLEPC_objects
		K_stored_in_a_slepc_matrix.F90
		K_shell_matrix.F90
		K_stored_in_a_nest_matrix.F90
		K_multiply_by_V_slepc.F90
		K_multiply_by_V_slepc_nest.F90
		K_multiply_by_V_transpose_slepc.F90
	)
endif()

if(ENABLE_PAR_IO)
	set(PARIO_objects
		K_compress.F90
	)
endif()

if(WITH_SCALAPACK)
	set(SLK_objects
		K_inversion_do_it_SLK.F90
		LDIAGO_driver.F90
		K_fill_block_cyclic.F90
	)
endif()

# Conditional objects based on SCALAPACK support
if(WITH_SCALAPACK)
    set(SLK_objects
    K_inversion_do_it_SLK.F90
    LDIAGO_driver.F90
    K_fill_block_cyclic.F90    )
endif()

# Conditional objects based on SLEPC support
if(WITH_SLEPC)
    set(SLEPC_objects
    K_shell_matrix.F90
    K_stored_in_a_slepc_matrix.F90
    K_stored_in_a_nest_matrix.F90
    K_multiply_by_V_slepc.F90
    K_multiply_by_V_slepc_nest.F90
    K_multiply_by_V_transpose_slepc.F90    )
endif()

# Conditional objects based on CHASE support
if(WITH_CHASE)
    set(CHASE_objs
    CHASE_driver.F90
    )
endif()

set(OBJS_MODULE
  K_compress.F90
  K_output.F90
  mod_DICHROISM.F90
  mod_MAGNONS.F90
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
  K_kernel.F90
  K_correlation_collisions_dir.F90
  K_correlation_collisions_std.F90
  K_exchange_collisions.F90
  K_correlation_kernel_dir.F90
  K_correlation_kernel_std.F90
  K_exchange_kernel.F90
  K_kernel_batched.F90
  K_kernel_terms.F90
  K_kernel_default.F90
  K_block_tables.F90
  K_correlation_batched.F90
  K_restart.F90
  K_solvers.F90
  K_Haydock.F90
  K_Haydock_response.F90
  K_Haydock_gather.F90
  K_Haydock_scatter.F90
  K_screened_interaction.F90
  K_inversion_do_it_full.F90
  EPS_via_perturbative_inversion.F90
  K_diagonal.F90
  K_inversion_driver.F90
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
  K_stored_in_a_blacs_matrix.F90
  ODIAGO_driver.F90
  PL_diago_residual.F90
  PL_via_perturbative_inversion.F90
  EXC_occupations.F90
  ${SLK_objects}
  ${SLEPC_objects}
  ${CHASE_objs}
)

file(GLOB MODULE_SOURCES
  CONFIGURE_DEPENDS
  ${CMAKE_CURRENT_SOURCE_DIR}/*.F90
)

preprocess_fortran(PROCESSED_SOURCES ${OBJS_MODULE})

add_library(${MODULE_NAME}_src ${PROCESSED_SOURCES})
set(GLOBAL_SRC_OBJECT_LIBS ${GLOBAL_SRC_OBJECT_LIBS} ${MODULE_NAME}_src CACHE INTERNAL "")

#ldiago
#set(LDIAGO_INCLUDE_DIR "${CMAKE_SOURCE_DIR}/lib/external/gfortran/mpifort/diago/no_gpu/include/" CACHE PATH "Path to ldiago include directory")
#set(LDIAGO_LIBRARY_PATH "${CMAKE_SOURCE_DIR}/lib/external/gfortran/mpifort/diago/no_gpu/lib//libldiago.a" CACHE FILEPATH "Path to ldiago library")
#target_include_directories(${MODULE_NAME}_src PRIVATE ${LDIAGO_INCLUDE_DIR})
#target_link_libraries(${MODULE_NAME}_src PRIVATE ${LDIAGO_LIBRARY_PATH})

#final linking
target_link_libraries(${MODULE_NAME}_src PRIVATE modules_src parser_src allocations_src qe_pseudo driver_src)
#target_link_libraries(${MODULE_NAME}_src PRIVATE modules_src parser_src communicate_src allocations_src qe_pseudo driver_src)
target_include_directories(${MODULE_NAME}_src PRIVATE ${CMAKE_CURRENT_SOURCE_DIR} ${CMAKE_BINARY_DIR}/src/modules/ ${CMAKE_BINARY_DIR}/src/parser/  ${CMAKE_BINARY_DIR}/src/communicate/ ${CMAKE_BINARY_DIR}/src/allocations/ ${CMAKE_BINARY_DIR}/src/linear_algebra/ ${DEVXLIB_INCLUDE_DIR})
