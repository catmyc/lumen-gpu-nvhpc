# CMakeLists.txt.in - Template for module folder

set(MODULE_NAME hamiltonian)

set(OBJS_MODULE
mod_hamiltonian.F90
mod_collision_ext.F90
Bare_Hamiltonian.F90
V_Hartree.F90
XC_additional_SC_potentials.F90
XC_potentials.F90
V_qp_basis_to_H.F90
V_real_space_to_H.F90
Vgrad_real_space_to_H.F90
Apply_W_field.F90
Check_symmetries.F90
WF_and_dipole_dimensions.F90
)

file(GLOB MODULE_SOURCES
  CONFIGURE_DEPENDS
  ${CMAKE_CURRENT_SOURCE_DIR}/*.F90
)

preprocess_fortran(PROCESSED_SOURCES ${OBJS_MODULE})

add_library(${MODULE_NAME}_src OBJECT ${PROCESSED_SOURCES})
set(GLOBAL_SRC_OBJECT_LIBS ${GLOBAL_SRC_OBJECT_LIBS} ${MODULE_NAME}_src CACHE INTERNAL "")

target_include_directories(${MODULE_NAME}_src PRIVATE ${CMAKE_CURRENT_SOURCE_DIR})
