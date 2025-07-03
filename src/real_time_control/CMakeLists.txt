# CMakeLists.txt.in - Template for module folder

set(MODULE_NAME real_time_control)

set(OBJS_MODULE
RT_alloc.F90
RT_free.F90
RT_Dynamics_is_over.F90
RT_RESTART_database_copy.F90
RT_do_it.F90
RT_current_AND_polarization.F90
RT_Lifetimes_merge_intra_k.F90
RT_Lifetimes_merge_inter_k.F90
RT_Lifetimes_merge_driver.F90
RT_output_INIT.F90
RT_output.F90
RT_databases_IO.F90
RT_Observables.F90
RT_mean_lifetimes_and_temperatures.F90
RT_average_operator.F90
RT_occupations_FIT.F90
RT_carriers_object.F90
RT_k_grid.F90
RT_apply.F90
RT_interpolation_driver.F90
RT_interpolation_doit_and_transfer.F90
RT_update_TIME_CONF_descriptions.F90
RT_entropy.F90
RT_carriers_number.F90
RT_carriers_temperature.F90
RT_energy_components.F90
RT_output_and_IO_driver.F90
RT_Fluence_and_PI_kind.F90
RT_Rabi_frequency.F90
RT_Rabi_frequency_ALL_and_print.F90
)

file(GLOB MODULE_SOURCES
  CONFIGURE_DEPENDS
  ${CMAKE_CURRENT_SOURCE_DIR}/*.F90
)

preprocess_fortran(PROCESSED_SOURCES ${OBJS_MODULE})

add_library(${MODULE_NAME}_src OBJECT ${PROCESSED_SOURCES})
set(GLOBAL_SRC_OBJECT_LIBS ${GLOBAL_SRC_OBJECT_LIBS} ${MODULE_NAME}_src CACHE INTERNAL "")

target_include_directories(${MODULE_NAME}_src PRIVATE ${CMAKE_CURRENT_SOURCE_DIR})