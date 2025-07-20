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

if(ENABLE_DOUBLE)
  set(FORTRAN_OBJS
    amach.f
    erfin.f
    ermor.f
    ermsg.f
    serv1.f
    zwofz.f
    dlaran.f
  )
else()
  set(FORTRAN_OBJS
    amach.f
    erfin.f
    ermor.f
    ermsg.f
    serv1.f
    cwofz.f
    dlaran.f
  )

endif()

add_library(math77 STATIC ${FORTRAN_OBJS})
target_include_directories(math77 PUBLIC ${CMAKE_CURRENT_BINARY_DIR})  # this is where CMake puts math77_m.mod
target_link_libraries(math77 PUBLIC)
