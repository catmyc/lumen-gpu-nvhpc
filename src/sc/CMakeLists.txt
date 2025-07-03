# CMakeLists.txt.in - Template for module folder

set(MODULE_NAME sc)

set(OBJS_MODULE
SC_driver.F90
SC_start_and_restart.F90
SC_Energy.F90
OEP_exact_inversion.F90
V_Mean_Potential.F90
SC_add_XC.F90
SC_precondition.F90
SC_History.F90
OEP_driver.F90
OEP_Hole.F90
OEP_iterative.F90
OEP_app_inversion.F90
OEP_Weighted_Density.F90
OEP_ApplySigmaX.F90
OEP_ApplySigmaCSX.F90
ELECTR_initial_check.F90
SC_add_efield.F90
)

file(GLOB MODULE_SOURCES
  CONFIGURE_DEPENDS
  ${CMAKE_CURRENT_SOURCE_DIR}/*.F90
)

preprocess_fortran(PROCESSED_SOURCES ${OBJS_MODULE})

add_library(${MODULE_NAME}_src OBJECT ${PROCESSED_SOURCES})
set(GLOBAL_SRC_OBJECT_LIBS ${GLOBAL_SRC_OBJECT_LIBS} ${MODULE_NAME}_src CACHE INTERNAL "")

target_include_directories(${MODULE_NAME}_src PRIVATE ${CMAKE_CURRENT_SOURCE_DIR})