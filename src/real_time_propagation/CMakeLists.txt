# CMakeLists.txt.in - Template for module folder

set(MODULE_NAME real_time_propagation)

set(RT_MODULE
RT_Integrator_init.F
RT_Integrator.F
RT_INV_step_std.F
RT_INV_step_accurate.F
RT_INV_step_diago.F
RT_EXP_step_std.F
RT_EXP_step_accurate.F
RT_EULER_step.F
RT_Glesser_evolve.F
RT_Glesser_rotate.F
RT_Scattering_step.F
RT_Dephasing_step.F
RT_propagate_fields.F
RT_apply_RWA.F
RT_Ext_fields.F
RT_occupations_eval.F
RT_MEMORY_index.F
RT_time_step_update.F
RT_IO_type_time_steps.F
)

set(OBJS_MODULE
)

file(GLOB MODULE_SOURCES
  CONFIGURE_DEPENDS
  ${CMAKE_CURRENT_SOURCE_DIR}/*.F
)

preprocess_fortran(PROCESSED_SOURCES ${OBJS_MODULE})

add_library(${MODULE_NAME}_src OBJECT ${PROCESSED_SOURCES})
set(GLOBAL_SRC_OBJECT_LIBS ${GLOBAL_SRC_OBJECT_LIBS} ${MODULE_NAME}_src CACHE INTERNAL "")

target_include_directories(${MODULE_NAME}_src PRIVATE ${CMAKE_CURRENT_SOURCE_DIR})