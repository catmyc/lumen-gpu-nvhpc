# CMakeLists.txt.in - Template for module folder

set(MODULE_NAME real_time_initialize)

set(OBJS_MODULE
  RT_ELPH_initialize.F90
  RT_initialize.F90
  RT_start_and_restart.F90
  RT_Dephasing_Matrix.F90
  RT_G_lesser_init.F90
  RT_occupations_update.F90
  RT_occupations_and_levels_init.F90
  SET_defaults_rt.F90
  RT_driver.F90
)
# CMakeLists.txt.in - Template for module folder

set(MODULE_NAME real_time_initialize)

# CMakeLists.txt.in - Template for module folder

set(MODULE_NAME real_time_initialize)

# CMakeLists.txt.in - Template for module folder

set(MODULE_NAME real_time_initialize)

# CMakeLists.txt.in - Template for module folder

set(MODULE_NAME real_time_initialize)

preprocess_fortran(PROCESSED_SOURCES ${OBJS_MODULE})

add_library(${MODULE_NAME}_src OBJECT ${PROCESSED_SOURCES})
set(GLOBAL_SRC_OBJECT_LIBS ${GLOBAL_SRC_OBJECT_LIBS} ${MODULE_NAME}_src CACHE INTERNAL "")

target_include_directories(${MODULE_NAME}_src PRIVATE ${CMAKE_CURRENT_SOURCE_DIR})
