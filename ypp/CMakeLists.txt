# ypp/CMakeLists.txt

set(C_OBJS
ypp_driver.c
ypp_launcher.c
ypp_options_maker.c
options_ypp.c
)

set(F_OBJS
ypp.F90
)

preprocess_fortran(PROCESSED_SOURCES ${F_OBJS})

add_executable(ypp ${C_OBJS} ${PROCESSED_SOURCES})
link_executable_to_bin(ypp)

target_sources(ypp PRIVATE ${C_OBJS} ${PROCESSED_SOURCES})

# Include object libraries
foreach(objlib IN LISTS GLOBAL_SRC_OBJECT_LIBS)
    target_sources(ypp PRIVATE $<TARGET_OBJECTS:${objlib}>)
endforeach()
foreach(objlib IN LISTS GLOBAL_YPP_OBJECT_LIBS)
    target_sources(ypp PRIVATE $<TARGET_OBJECTS:${objlib}>)
endforeach()

# Includes and compile flags
target_include_directories(ypp PRIVATE ${YAMBO_INCLUDE_DIRS})
target_compile_definitions(ypp PRIVATE _yambo ${PRECISION_DEFINITION} _C_US _FORTRAN_US)
set_target_properties(ypp PROPERTIES LINK_FLAGS "-no-pie")

#Linking libraries
target_include_directories(ypp PRIVATE 
${HDF5_INCLUDE_DIRS}
${LIBXC_INCLUDE_DIRS}
${LIBXC_INCLUDE_DIR}
)
target_link_libraries(ypp PRIVATE 
	#${YAMBO_OBJECT_LIBS_LD} 
	#${YPP_LIBS_LD} 
	${YAMBO_INTERNAL_LIBS}
	${YAMBO_EXTERNAL_LIBS} 
)
target_link_libraries(ypp PRIVATE blas)

target_link_libraries(ypp PRIVATE modules_src driver_src parser_src YPPmodules_ypp)
target_include_directories(ypp PRIVATE ${CMAKE_CURRENT_SOURCE_DIR} ${CMAKE_BINARY_DIR}/src/modules/ ${CMAKE_BINARY_DIR}/src/parser/ ${CMAKE_BINARY_DIR}/src/driver/ ${CMAKE_BINARY_DIR}/ypp/YPPmodules)

foreach(dep IN_LISTS OPTIONAL_DEPENDENCIES)
  link_optional_dependency(ypp ${dep})
endforeach()

target_link_libraries(ypp PRIVATE SystemDeps)
#devxlib
if(DevXlib_FOUND)
  target_link_libraries(ypp PRIVATE DevXlib::DevXlib)
endif()

# MPI support
if(ENABLE_MPI)
  target_link_libraries(ypp PRIVATE MPI::MPI_Fortran)
endif()











