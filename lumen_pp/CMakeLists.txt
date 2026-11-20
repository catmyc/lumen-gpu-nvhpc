# lumen_pp/CMakeLists.txt

set(C_OBJS
lumen_pp_driver.c
lumen_pp_launcher.c
lumen_pp_options_maker.c
options_lumen_pp.c
)

set(F_OBJS
lumen_pp_main.F90
)

preprocess_fortran(PROCESSED_SOURCES ${F_OBJS})

add_executable(lumen_pp.x ${C_OBJS} ${PROCESSED_SOURCES})
link_executable_to_bin(lumen_pp.x)

target_sources(lumen_pp.x PRIVATE ${C_OBJS} ${PROCESSED_SOURCES})

# Include object libraries
foreach(objlib IN LISTS GLOBAL_SRC_OBJECT_LIBS)
    target_sources(lumen_pp.x PRIVATE $<TARGET_OBJECTS:${objlib}>)
endforeach()
foreach(objlib IN LISTS GLOBAL_LPP_OBJECT_LIBS)
    target_sources(lumen_pp.x PRIVATE $<TARGET_OBJECTS:${objlib}>)
endforeach()

# Includes and compile flags
target_include_directories(lumen_pp.x PRIVATE ${LUMEN_INCLUDE_DIRS})
target_compile_definitions(lumen_pp.x PRIVATE _yambo ${PRECISION_DEFINITION} _C_US _FORTRAN_US)
set_target_properties(lumen_pp.x PROPERTIES LINK_FLAGS "-no-pie")

#Linking libraries
target_include_directories(lumen_pp.x PRIVATE 
${HDF5_INCLUDE_DIRS}
${LIBXC_INCLUDE_DIRS}
${LIBXC_INCLUDE_DIR}
)
target_link_libraries(lumen_pp.x PRIVATE 
	#${LUMEN_OBJECT_LIBS_LD} 
	#${LPP_LIBS_LD} 
	${LUMEN_INTERNAL_LIBS}
	${LUMEN_EXTERNAL_LIBS} 
)
target_link_libraries(lumen_pp.x PRIVATE blas)

target_link_libraries(lumen_pp.x PRIVATE modules_src driver_src parser_src LPP_modules_lpp)
target_include_directories(lumen_pp.x PRIVATE ${CMAKE_CURRENT_SOURCE_DIR} ${CMAKE_BINARY_DIR}/src/modules/ ${CMAKE_BINARY_DIR}/src/parser/ ${CMAKE_BINARY_DIR}/src/driver/ ${CMAKE_BINARY_DIR}/lumen_pp/LPP_modules)

foreach(dep IN_LISTS OPTIONAL_DEPENDENCIES)
  link_optional_dependency(lumen_pp.x ${dep})
endforeach()

target_link_libraries(lumen_pp.x PRIVATE SystemDeps)
#devxlib
if(DevXlib_FOUND)
  target_link_libraries(lumen_pp.x PRIVATE DevXlib::DevXlib)
endif()

# MPI support
if(ENABLE_MPI)
  target_link_libraries(lumen_pp.x PRIVATE MPI::MPI_Fortran)
endif()











