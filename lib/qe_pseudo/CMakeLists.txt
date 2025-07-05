find_package(IOTK REQUIRED)
include(${CMAKE_SOURCE_DIR}/config/cmake/ParseObjectsToSources.cmake)

#parse_object_list_to_sources(QE_PSEUDO_SOURCES
#  "${CMAKE_CURRENT_SOURCE_DIR}/DOUBLE_project.dep"
#  "${CMAKE_CURRENT_SOURCE_DIR}"
#)


set(OBJS_MODULE
atom.F90
becmod.F90
constants.F90
kind.F90
parameters.F90
pseudo_types.F90
s_psi.F90
uspp.F90
qe_auxdata.F90
invmat.F90
init_us_1.F90
init_us_2.F90
radial_grids.F90
ylmr2.F90
us_module.F90
recvec.F90
spin_orb.F90
simpsn.F90
upf_to_internal.F90
upf.F90
read_upf_v1.F90
read_upf_v2.F90
read_pseudo.F90
read_ncpp.F90
read_uspp.F90
struct_fact.F90
sph_ind.F90
spinor.F90
sph_bes.F90
qvan2.F90
setqf.F90
matches.F90
erf.F90
allocate_nlpot.F90
init_run.F90
qe_pseudo_module.F90
qe_errore.F90
addusdens.F90
sum_bec.F90
d_matrix.F90
)

preprocess_fortran(PROCESSED_SOURCES ${QE_PSEUDO_SOURCES})
add_library(qe_pseudo STATIC ${PROCESSED_SOURCES})
target_include_directories(qe_pseudo PUBLIC ${CMAKE_CURRENT_SOURCE_DIR}  ${IOTK_INCLUDE_DIRS})
target_link_libraries(qe_pseudo
  PUBLIC
    ${IOTK_LIBRARIES}
)
target_include_directories(qe_pseudo
  PUBLIC
    ${CMAKE_CURRENT_BINARY_DIR}  # this is where CMake puts qe_pseudo_m.mod
)
