include(${CMAKE_SOURCE_DIR}/config/cmake/ParseObjectsToSources.cmake)

#parse_object_list_to_sources(QE_PSEUDO_SOURCES
#  "${CMAKE_CURRENT_SOURCE_DIR}/DOUBLE_project.dep"
#  "${CMAKE_CURRENT_SOURCE_DIR}"
#)

set(OBJS_MODULE
)

# Add F files (manually or via globbing)
file(GLOB FORTRAN_SOURCES
  CONFIGURE_DEPENDS
  ${CMAKE_CURRENT_SOURCE_DIR}/*.f
)

set(FORTRAN_OBJS
avint.f
xermsg.f
fdump.f
j4save.f
xercnt.f
xerhlt.f
xerprn.f
xersve.f
i1mach.f
xgetua.f
polfit.f
pcoef.f
pvalue.f
besj0.f
besj1.f
besk0.f
besk1.f
csevl.f
inits.f
r1mach.f
besi0.f
besk0e.f
besi1.f
besk1e.f
besi0e.f
besi1e.f
qage.f
qag.f
qk15.f
qk21.f
qk31.f
qk41.f
qk51.f
qk61.f
qpsrt.f
qawo.f
qawoe.f
qc25f.f
qelg.f
qcheb.f
qwgtf.f
qk15w.f
qwgtf.f
sgtsl.f       
)

add_library(slatec STATIC ${FORTRAN_OBJS})
target_include_directories(slatec PUBLIC ${CMAKE_CURRENT_SOURCE_DIR})
target_link_libraries(slatec PUBLIC)
target_include_directories(slatec PUBLIC ${CMAKE_CURRENT_BINARY_DIR})  # this is where CMake puts slatec_m.mod
