# yambo/CMakeLists.txt

# set(C_OBJS
# )

# set(F_OBJS
#   ${CMAKE_SOURCE_DIR}/src/driver/mod_C_driver.F90
#   ${CMAKE_SOURCE_DIR}/src/driver/C_driver_transfer.F90
# )

#add_driver_executable(yambo _yambo "${C_OBJS}" "${F_OBJS}")
add_executable(yambo ${CMAKE_SOURCE_DIR}/yambo/yambo_driver.c)
# Include object libraries
foreach(objlib IN LISTS GLOBAL_SRC_OBJECT_LIBS)
    target_sources(yambo PRIVATE $<TARGET_OBJECTS:${objlib}>)
endforeach()
# Optionally add additional object files
#target_sources(yambo PRIVATE $<TARGET_OBJECTS:qe_pseudo>)
target_sources(yambo PRIVATE $<TARGET_OBJECTS:driver_src>)

# Includes and compile flags
target_include_directories(yambo PRIVATE ${YAMBO_INCLUDE_DIRS})
target_compile_definitions(yambo PRIVATE _yambo)
set_target_properties(yambo PROPERTIES LINK_FLAGS "-no-pie")

#Linking libraries
target_include_directories(yambo PRIVATE 
${HDF5_INCLUDE_DIRS}
${LIBXC_INCLUDE_DIRS}
${LIBXC_INCLUDE_DIR}
)
target_link_libraries(yambo PRIVATE 
	#${YAMBO_OBJECT_LIBS_LD} 
	${YAMBO_INTERNAL_LIBS}
	${YAMBO_EXTERNAL_LIBS} 
)
target_link_libraries(yambo PRIVATE blas)

target_link_libraries(yambo PRIVATE modules_src driver_src parser_src)
target_include_directories(yambo PRIVATE ${CMAKE_CURRENT_SOURCE_DIR} ${CMAKE_BINARY_DIR}/src/modules/ ${CMAKE_BINARY_DIR}/src/parser/ ${CMAKE_BINARY_DIR}/src/driver/)

foreach(dep IN_LISTS OPTIONAL_DEPENDENCIES)
  link_optional_dependency(yambo ${dep})
endforeach()

target_link_libraries(yambo PRIVATE SystemDeps)
#devxlib
if(DevXlib_FOUND)
  target_link_libraries(yambo PRIVATE DevXlib::DevXlib)
endif()


