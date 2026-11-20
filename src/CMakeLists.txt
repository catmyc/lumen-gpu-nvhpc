# src/CMakeLists.txt

set(C_OBJS
lumen_driver.c
lumen_launcher.c
lumen_options_maker.c
options_lumen.c
)

set(F_OBJS
lumen_main.F90
)

#file(GLOB F90_SOURCES
#  CONFIGURE_DEPENDS
#  ${CMAKE_CURRENT_SOURCE_DIR}/*.F90
#)
#
#file(GLOB C_SOURCES
#  CONFIGURE_DEPENDS
#  ${CMAKE_CURRENT_SOURCE_DIR}/*.c
#)

preprocess_fortran(PROCESSED_SOURCES ${F_OBJS})

#add_driver_executable(lumen.x _yambo "${C_OBJS}" "${F_OBJS}")
add_executable(lumen.x ${C_OBJS} ${PROCESSED_SOURCES})
link_executable_to_bin(lumen.x)
#add_executable(lumen.x lumen_driver.c)
#add_executable(lumen.x ${CMAKE_SOURCE_DIR}/src/lumen_driver.c)

target_sources(lumen.x PRIVATE ${C_OBJS} ${PROCESSED_SOURCES})

# Include object libraries
foreach(objlib IN LISTS GLOBAL_SRC_OBJECT_LIBS)
    target_sources(lumen.x PRIVATE $<TARGET_OBJECTS:${objlib}>)
endforeach()
# Optionally add additional object files
#target_sources(lumen.x PRIVATE $<TARGET_OBJECTS:qe_pseudo>)
#target_sources(lumen.x PRIVATE $<TARGET_OBJECTS:driver_src>)

# Includes and compile flags
target_include_directories(lumen.x PRIVATE ${LUMEN_INCLUDE_DIRS})
target_compile_definitions(lumen.x PRIVATE _yambo ${PRECISION_DEFINITION} _C_US _FORTRAN_US)
set_target_properties(lumen.x PROPERTIES LINK_FLAGS "-no-pie")

#Linking libraries
target_include_directories(lumen.x PRIVATE 
${HDF5_INCLUDE_DIRS}
${LIBXC_INCLUDE_DIRS}
${LIBXC_INCLUDE_DIR}
)
target_link_libraries(lumen.x PRIVATE 
	#${LUMEN_OBJECT_LIBS_LD} 
	${LUMEN_INTERNAL_LIBS}
	${LUMEN_EXTERNAL_LIBS} 
)
target_link_libraries(lumen.x PRIVATE blas)

target_link_libraries(lumen.x PRIVATE modules_src driver_src parser_src qe_pseudo slatec math77)
target_include_directories(lumen.x PRIVATE ${CMAKE_CURRENT_SOURCE_DIR} ${CMAKE_BINARY_DIR}/src/modules/ ${CMAKE_BINARY_DIR}/src/parser/ ${CMAKE_BINARY_DIR}/src/driver/)

foreach(dep IN_LISTS OPTIONAL_DEPENDENCIES)
  link_optional_dependency(lumen.x ${dep})
endforeach()

target_link_libraries(lumen.x PRIVATE SystemDeps)
#devxlib
if(DevXlib_FOUND)
  target_link_libraries(lumen.x PRIVATE DevXlib::DevXlib)
endif()

# MPI support
if(ENABLE_MPI)
  target_link_libraries(lumen.x PRIVATE MPI::MPI_Fortran)
endif()











