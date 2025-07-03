# yambo/CMakeLists.txt

# set(C_OBJS
#   ${CMAKE_SOURCE_DIR}/src/driver/command_line.c
#   ${CMAKE_SOURCE_DIR}/src/driver/get_libraries.c
#   ${CMAKE_SOURCE_DIR}/src/driver/get_runlevel.c
#   ${CMAKE_SOURCE_DIR}/src/driver/get_running_project.c
#   ${CMAKE_SOURCE_DIR}/src/driver/get_running_tool.c
#   ${CMAKE_SOURCE_DIR}/src/driver/get_version.c
#   ${CMAKE_SOURCE_DIR}/src/driver/input_file.c
#   ${CMAKE_SOURCE_DIR}/src/driver/launcher.c
#   ${CMAKE_SOURCE_DIR}/src/driver/load_environments.c
#   ${CMAKE_SOURCE_DIR}/src/driver/options_control.c
#   ${CMAKE_SOURCE_DIR}/src/driver/options_help.c
#   ${CMAKE_SOURCE_DIR}/src/driver/options_interfaces.c
#   ${CMAKE_SOURCE_DIR}/src/driver/options_maker.c
#   ${CMAKE_SOURCE_DIR}/src/driver/options_projects.c
#   ${CMAKE_SOURCE_DIR}/src/driver/options_yambo.c
#   ${CMAKE_SOURCE_DIR}/src/driver/options_ypp.c
#   ${CMAKE_SOURCE_DIR}/src/driver/title.c
#   ${CMAKE_SOURCE_DIR}/src/driver/tool_init.c
#   ${CMAKE_SOURCE_DIR}/src/driver/usage.c
#   ${CMAKE_SOURCE_DIR}/src/driver/use_me.c
# )

# set(F_OBJS
#   ${CMAKE_SOURCE_DIR}/src/driver/mod_C_driver.F90
#   ${CMAKE_SOURCE_DIR}/src/driver/C_driver_transfer.F90
# )

#add_driver_executable(yambo _yambo "${C_OBJS}" "${F_OBJS}")
add_executable(yambo ${CMAKE_SOURCE_DIR}/src/driver/driver.c)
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
${YAMBO_EXTERNAL_LIBS} 
${HDF5_LIBRARIES}
${LIXBXC_LIBRARIES}
${LIBXC_LIBRARY_PATH}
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


