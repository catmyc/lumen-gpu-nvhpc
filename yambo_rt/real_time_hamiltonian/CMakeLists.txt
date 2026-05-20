# CMakeLists.txt.in - Template for module folder

set(MODULE_NAME real_time_hamiltonian)

set(OBJS_MODULE
  RT_Hamiltonian.F90
  RT_Hamiltonian_diagonalize.F90
  RT_apply_field.F90
  RT_gradk_rho_times_E.F90
  el_density_matrix.F90
  el_magnetization_matrix.F90
)
# CMakeLists.txt.in - Template for module folder

set(MODULE_NAME real_time_hamiltonian)

# CMakeLists.txt.in - Template for module folder

set(MODULE_NAME real_time_hamiltonian)

# CMakeLists.txt.in - Template for module folder

set(MODULE_NAME real_time_hamiltonian)

# CMakeLists.txt.in - Template for module folder

set(MODULE_NAME real_time_hamiltonian)

preprocess_fortran(PROCESSED_SOURCES ${OBJS_MODULE})

add_library(${MODULE_NAME}_src OBJECT ${PROCESSED_SOURCES})
set(GLOBAL_SRC_OBJECT_LIBS ${GLOBAL_SRC_OBJECT_LIBS} ${MODULE_NAME}_src CACHE INTERNAL "")

target_include_directories(${MODULE_NAME}_src PRIVATE ${CMAKE_CURRENT_SOURCE_DIR})
