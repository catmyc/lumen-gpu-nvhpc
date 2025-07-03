# CMakeLists.txt.in - Template for module folder

set(MODULE_NAME real_time_control)

set(OBJS_MODULE
RT_alloc.F
RT_free.F
RT_Dynamics_is_over.F
RT_RESTART_database_copy.F
RT_do_it.F
RT_current_AND_polarization.F
RT_Lifetimes_merge_intra_k.F
RT_Lifetimes_merge_inter_k.F
RT_Lifetimes_merge_driver.F
RT_output_INIT.F
RT_output.F
RT_databases_IO.F
RT_Observables.F
RT_mean_lifetimes_and_temperatures.F
RT_average_operator.F
RT_occupations_FIT.F
RT_carriers_object.F
RT_k_grid.F
RT_apply.F
RT_interpolation_driver.F
RT_interpolation_doit_and_transfer.F
RT_update_TIME_CONF_descriptions.F
RT_entropy.F
RT_carriers_number.F
RT_carriers_temperature.F
RT_energy_components.F
RT_output_and_IO_driver.F
RT_Fluence_and_PI_kind.F
RT_Rabi_frequency.F
RT_Rabi_frequency_ALL_and_print.F
)

file(GLOB MODULE_SOURCES
  CONFIGURE_DEPENDS
  ${CMAKE_CURRENT_SOURCE_DIR}/*.F
)

preprocess_fortran(PROCESSED_SOURCES ${OBJS_MODULE})

add_library(${MODULE_NAME}_src OBJECT ${PROCESSED_SOURCES})
set(GLOBAL_SRC_OBJECT_LIBS ${GLOBAL_SRC_OBJECT_LIBS} ${MODULE_NAME}_src CACHE INTERNAL "")

target_include_directories(${MODULE_NAME}_src PRIVATE ${CMAKE_CURRENT_SOURCE_DIR})