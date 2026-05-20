# CMakeLists.txt.in - Template for module folder

set(MODULE_NAME real_time)

set(OBJS_MODULE
  mod_YPP_real_time.F90
  RT_ypp_driver.F90
  RT_OBSERVABLES_IO_path.F90
  RT_OBSERVABLES_IO.F90
  RT_TR_ARPES.F90
  RT_TRabs_driver.F90
  RT_TRabs.F90
  RT_TRabs_residuals.F90
  RT_TRabs_rotate_exciton.F90
  RT_TRabs_output.F90
  RT_fields.F90
  RT_X_LRR_real_field.F90
  RT_X_response.F90
  RT_manual_excitation.F90
  RT_DBs_carriers_setup.F90
  RT_OBSERVABLES_damp_and_write.F90
  RT_1D_Fourier_setup.F90
  RT_1D_Fourier_Transform.F90
  RT_occupations_driver.F90
  RT_components_energy_plot.F90
  RT_occ_time_plot.F90
  RT_density.F90
  RT_apply_Texp.F90
  RT_G_two_times_driver.F90
  RT_G_two_times_build.F90
  RT_G_two_times_interp_and_plot.F90
  RT_dos_time_plot.F90
  RT_occ_bands_interpolation.F90
  RT_time_configuration_setup.F90
  RT_damp_it.F90
  RT_Fermi_excitation.F90
  RT_Polarization.F90
  RT_coefficients_Inversion.F90
  RT_plot_interpolated_values.F90
)
# CMakeLists.txt.in - Template for module folder

set(MODULE_NAME real_time)

# CMakeLists.txt.in - Template for module folder

set(MODULE_NAME real_time)

# CMakeLists.txt.in - Template for module folder

set(MODULE_NAME real_time)

# CMakeLists.txt.in - Template for module folder

set(MODULE_NAME real_time)

preprocess_fortran(PROCESSED_SOURCES ${OBJS_MODULE})

add_library(${MODULE_NAME}_ypp OBJECT ${PROCESSED_SOURCES})
set(GLOBAL_YPP_OBJECT_LIBS ${GLOBAL_YPP_OBJECT_LIBS} ${MODULE_NAME}_ypp CACHE INTERNAL "")

target_include_directories(${MODULE_NAME}_ypp PRIVATE ${CMAKE_CURRENT_SOURCE_DIR})
