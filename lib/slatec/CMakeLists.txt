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
# Both single and double precision routines are always built
set(FORTRAN_OBJS
  davint.f
  xermsg.f
  fdump.f
  j4save.f
  xercnt.f
  xerhlt.f
  xerprn.f
  xersve.f
  i1mach.f
  xgetua.f
  dpolft.f
  dpcoef.f
  dp1vlu.f
  dbesj0.f
  dbesj1.f
  dbesk0.f
  dbesk1.f
  dcsevl.f
  initds.f
  d1mach.f
  dbesi0.f
  dbsk0e.f
  dbesi1.f
  dbsk1e.f
  dbsi0e.f
  dbsi1e.f
  dqage.f
  dqag.f
  dqk15.f
  dqk21.f
  dqk31.f
  dqk41.f
  dqk51.f
  dqk61.f
  dqpsrt.f
  dqawo.f
  dqawoe.f
  dqc25f.f
  dqelg.f
  dqcheb.f
  dqwgtf.f
  dqk15w.f
  dgtsl.f
  d9b0mp.f
  d9b1mp.f
  avint.f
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
  sgtsl.f
)
add_library(slatec STATIC ${FORTRAN_OBJS})
target_include_directories(slatec PUBLIC ${CMAKE_CURRENT_BINARY_DIR})  # this is where CMake puts slatec_m.mod
target_link_libraries(slatec PUBLIC)
