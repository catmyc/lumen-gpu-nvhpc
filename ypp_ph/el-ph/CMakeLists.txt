# CMakeLists.txt.in - Template for module folder

set(MODULE_NAME el-ph)

set(OBJS_MODULE
  mod_YPP_ELPH.F90
  electrons_driver_ph.F90
  electrons_bands_ph.F90
  polaronic_WFs.F90
  k_map_fine_to_coarse_init_ph.F90
  ELPH_databases.F90
  ELPH_databases_IO_elemental.F90
  ELPH_databases_IO_pol_and_freqs.F90
  ELPH_databases_IO_grids_check.F90
  ELPH_databases_IO_transfer_and_write.F90
  ELPH_databases_IO_gkkp_expand.F90
  ELPH_databases_IO_freqs.F90
  ELPH_eliashberg_dos.F90
  ELPH_general_gFsq.F90
  ELPH_excitonic_gkkp.F90
  ELPH_databases_IO_modes.F90
  ELPH_atomic_amplitude.F90
  ELPH_double_grid.F90
  Eliashberg_Dos_Func.F90
  ELPH_plot_gkkp.F90
  ELPH_sngl_db.F90
  ELPH_load_indexes.F90
  ELPH_databases_COPY_gkkp.F90
  excitons_driver_ph.F90
  excitons_ph_ass_dos.F90
)
# CMakeLists.txt.in - Template for module folder

set(MODULE_NAME el-ph)

# CMakeLists.txt.in - Template for module folder

set(MODULE_NAME el-ph)

# CMakeLists.txt.in - Template for module folder

set(MODULE_NAME el-ph)

# CMakeLists.txt.in - Template for module folder

set(MODULE_NAME el-ph)

preprocess_fortran(PROCESSED_SOURCES ${OBJS_MODULE})

add_library(${MODULE_NAME}_ypp OBJECT ${PROCESSED_SOURCES})
set(GLOBAL_YPP_OBJECT_LIBS ${GLOBAL_YPP_OBJECT_LIBS} ${MODULE_NAME}_ypp CACHE INTERNAL "")

target_include_directories(${MODULE_NAME}_ypp PRIVATE ${CMAKE_CURRENT_SOURCE_DIR})
