# CMakeLists.txt.in - Template for module folder

set(MODULE_NAME sc)

set(OBJS_MODULE
SC_driver.F
SC_start_and_restart.F
SC_Energy.F
OEP_exact_inversion.F
V_Mean_Potential.F
SC_add_XC.F
SC_precondition.F
SC_History.F
OEP_driver.F
OEP_Hole.F
OEP_iterative.F
OEP_app_inversion.F
OEP_Weighted_Density.F
OEP_ApplySigmaX.F
OEP_ApplySigmaCSX.F
ELECTR_initial_check.F
SC_add_efield.F
)

file(GLOB MODULE_SOURCES
  CONFIGURE_DEPENDS
  ${CMAKE_CURRENT_SOURCE_DIR}/*.F
)

preprocess_fortran(PROCESSED_SOURCES ${OBJS_MODULE})

add_library(${MODULE_NAME}_src OBJECT ${PROCESSED_SOURCES})
set(GLOBAL_SRC_OBJECT_LIBS ${GLOBAL_SRC_OBJECT_LIBS} ${MODULE_NAME}_src CACHE INTERNAL "")

target_include_directories(${MODULE_NAME}_src PRIVATE ${CMAKE_CURRENT_SOURCE_DIR})