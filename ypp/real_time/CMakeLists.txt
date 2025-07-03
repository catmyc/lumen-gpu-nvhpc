# CMakeLists.txt.in - Template for module folder

set(MODULE_NAME real_time)

set(OBJS_MODULE
)

set(YPP_NL
NL_ypp_driver.F
RT_coefficients_Inversion.F
NL_exc_driver.F
)

set(YPP_RT
RT_ypp_driver.F
RT_OBSERVABLES_IO_path.F RT_OBSERVABLES_IO.F
RT_TRabs_driver.F RT_TRabs_residuals.F RT_TRabs_output.F
RT_X_LRR_real_field.F RT_X_response.F RT_manual_excitation.F RT_DBs_carriers_setup.F 
RT_OBSERVABLES_damp_and_write.F RT_1D_Fourier_setup.F RT_1D_Fourier_Transform.F 
RT_occupations_driver.F RT_components_energy_plot.F RT_occ_time_plot.F RT_density.F 
RT_apply_Texp.F RT_G_two_times_driver.F RT_G_two_times_build.F RT_G_two_times_interp_and_plot.F 
RT_dos_time_plot.F RT_occ_bands_interpolation.F 
RT_time_configuration_setup.F RT_damp_it.F RT_Fermi_excitation.F RT_Polarization.F
)

file(GLOB MODULE_SOURCES
  CONFIGURE_DEPENDS
  ${CMAKE_CURRENT_SOURCE_DIR}/*.F
)

preprocess_fortran(PROCESSED_SOURCES ${OBJS_MODULE})

add_library(${MODULE_NAME}_ypp OBJECT ${PROCESSED_SOURCES})
set(GLOBAL_YPP_OBJECT_LIBS ${GLOBAL_YPP_OBJECT_LIBS} ${MODULE_NAME}_ypp CACHE INTERNAL "")

target_include_directories(${MODULE_NAME}_ypp PRIVATE ${CMAKE_CURRENT_SOURCE_DIR})