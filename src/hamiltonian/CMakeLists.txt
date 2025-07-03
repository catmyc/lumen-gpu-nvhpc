# CMakeLists.txt.in - Template for module folder

set(MODULE_NAME hamiltonian)

set(OBJS_MODULE
Bare_Hamiltonian.F
V_Hartree.F
XC_additional_SC_potentials.F
XC_potentials.F
V_qp_basis_to_H.F
V_real_space_to_H.F
Vgrad_real_space_to_H.F
Apply_W_field.F
Check_symmetries.F
WF_and_dipole_dimensions.F
)

file(GLOB MODULE_SOURCES
  CONFIGURE_DEPENDS
  ${CMAKE_CURRENT_SOURCE_DIR}/*.F
)

preprocess_fortran(PROCESSED_SOURCES ${OBJS_MODULE})

add_library(${MODULE_NAME}_src OBJECT ${PROCESSED_SOURCES})
set(GLOBAL_SRC_OBJECT_LIBS ${GLOBAL_SRC_OBJECT_LIBS} ${MODULE_NAME}_src CACHE INTERNAL "")

target_include_directories(${MODULE_NAME}_src PRIVATE ${CMAKE_CURRENT_SOURCE_DIR})