# CMakeLists.txt.in - Template for module folder

set(MODULE_NAME real_time_propagation)

set(RT_MODULE
RT_Integrator_init.F90
RT_Integrator.F90
RT_INV_step_std.F90
RT_INV_step_accurate.F90
RT_INV_step_diago.F90
RT_EXP_step_std.F90
RT_EXP_step_accurate.F90
RT_EULER_step.F90
RT_Glesser_evolve.F90
RT_Glesser_rotate.F90
RT_Scattering_step.F90
RT_Dephasing_step.F90
RT_propagate_fields.F90
RT_apply_RWA.F90
RT_Ext_fields.F90
RT_occupations_eval.F90
RT_MEMORY_index.F90
RT_time_step_update.F90
RT_IO_type_time_steps.F90
)

set(OBJS_MODULE
  RT_PHEL_Scattering_step.F90
  RT_Integrator_init.F90
  RT_Integrator.F90
  RT_INV_step_std.F90
  RT_INV_step_accurate.F90
  RT_INV_step_diago.F90
  RT_EXP_step_std.F90
  RT_EXP_step_accurate.F90
  RT_EULER_step.F90
  RT_Glesser_evolve.F90
  RT_Glesser_rotate.F90
  RT_Scattering_step.F90
  RT_Dephasing_step.F90
  RT_propagate_fields.F90
  RT_apply_RWA.F90
  RT_Ext_fields.F90
  RT_occupations_eval.F90
  RT_MEMORY_index.F90
  RT_time_step_update.F90
  RT_IO_type_time_steps.F90
)
# CMakeLists.txt.in - Template for module folder

set(MODULE_NAME real_time_propagation)

set(RT_MODULE
RT_Integrator_init.F90
RT_Integrator.F90
RT_INV_step_std.F90
RT_INV_step_accurate.F90
RT_INV_step_diago.F90
RT_EXP_step_std.F90
RT_EXP_step_accurate.F90
RT_EULER_step.F90
RT_Glesser_evolve.F90
RT_Glesser_rotate.F90
RT_Scattering_step.F90
RT_Dephasing_step.F90
RT_propagate_fields.F90
RT_apply_RWA.F90
RT_Ext_fields.F90
RT_occupations_eval.F90
RT_MEMORY_index.F90
RT_time_step_update.F90
RT_IO_type_time_steps.F90
)

# CMakeLists.txt.in - Template for module folder

set(MODULE_NAME real_time_propagation)

set(RT_MODULE
RT_Integrator_init.F90
RT_Integrator.F90
RT_INV_step_std.F90
RT_INV_step_accurate.F90
RT_INV_step_diago.F90
RT_EXP_step_std.F90
RT_EXP_step_accurate.F90
RT_EULER_step.F90
RT_Glesser_evolve.F90
RT_Glesser_rotate.F90
RT_Scattering_step.F90
RT_Dephasing_step.F90
RT_propagate_fields.F90
RT_apply_RWA.F90
RT_Ext_fields.F90
RT_occupations_eval.F90
RT_MEMORY_index.F90
RT_time_step_update.F90
RT_IO_type_time_steps.F90
)

# CMakeLists.txt.in - Template for module folder

set(MODULE_NAME real_time_propagation)

set(RT_MODULE
RT_Integrator_init.F90
RT_Integrator.F90
RT_INV_step_std.F90
RT_INV_step_accurate.F90
RT_INV_step_diago.F90
RT_EXP_step_std.F90
RT_EXP_step_accurate.F90
RT_EULER_step.F90
RT_Glesser_evolve.F90
RT_Glesser_rotate.F90
RT_Scattering_step.F90
RT_Dephasing_step.F90
RT_propagate_fields.F90
RT_apply_RWA.F90
RT_Ext_fields.F90
RT_occupations_eval.F90
RT_MEMORY_index.F90
RT_time_step_update.F90
RT_IO_type_time_steps.F90
)

# CMakeLists.txt.in - Template for module folder

set(MODULE_NAME real_time_propagation)

set(RT_MODULE
RT_Integrator_init.F90
RT_Integrator.F90
RT_INV_step_std.F90
RT_INV_step_accurate.F90
RT_INV_step_diago.F90
RT_EXP_step_std.F90
RT_EXP_step_accurate.F90
RT_EULER_step.F90
RT_Glesser_evolve.F90
RT_Glesser_rotate.F90
RT_Scattering_step.F90
RT_Dephasing_step.F90
RT_propagate_fields.F90
RT_apply_RWA.F90
RT_Ext_fields.F90
RT_occupations_eval.F90
RT_MEMORY_index.F90
RT_time_step_update.F90
RT_IO_type_time_steps.F90
)

preprocess_fortran(PROCESSED_SOURCES ${OBJS_MODULE})

add_library(${MODULE_NAME}_src OBJECT ${PROCESSED_SOURCES})
set(GLOBAL_SRC_OBJECT_LIBS ${GLOBAL_SRC_OBJECT_LIBS} ${MODULE_NAME}_src CACHE INTERNAL "")

target_include_directories(${MODULE_NAME}_src PRIVATE ${CMAKE_CURRENT_SOURCE_DIR})
