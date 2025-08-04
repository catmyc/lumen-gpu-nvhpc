include(${CMAKE_SOURCE_DIR}/config/cmake/YppDriverShared.cmake)
include(${CMAKE_SOURCE_DIR}/config/cmake/DriverShared.cmake)
include(${CMAKE_SOURCE_DIR}/config/cmake/Macros.cmake)  # Make sure macros like link_optional_dependency() are available

# Source files for the C driver code
set(C_OBJS
  ${CMAKE_SOURCE_DIR}/src/driver/command_line.c
  ${CMAKE_SOURCE_DIR}/src/driver/get_libraries.c
  ${CMAKE_SOURCE_DIR}/src/driver/get_runlevel.c
  ${CMAKE_SOURCE_DIR}/src/driver/get_running_project.c
  ${CMAKE_SOURCE_DIR}/src/driver/get_running_tool.c
  ${CMAKE_SOURCE_DIR}/src/driver/get_version.c
  ${CMAKE_SOURCE_DIR}/src/driver/input_file.c
  ${CMAKE_SOURCE_DIR}/src/driver/launcher.c
  ${CMAKE_SOURCE_DIR}/src/driver/load_environments.c
  ${CMAKE_SOURCE_DIR}/src/driver/options_control.c
  ${CMAKE_SOURCE_DIR}/src/driver/options_help.c
  ${CMAKE_SOURCE_DIR}/src/driver/options_interfaces.c
  ${CMAKE_SOURCE_DIR}/src/driver/options_maker.c
  ${CMAKE_SOURCE_DIR}/src/driver/options_projects.c
  ${CMAKE_SOURCE_DIR}/src/driver/options_ypp.c
  ${CMAKE_SOURCE_DIR}/src/driver/title.c
  ${CMAKE_SOURCE_DIR}/src/driver/tool_init.c
  ${CMAKE_SOURCE_DIR}/src/driver/usage.c
  ${CMAKE_SOURCE_DIR}/src/driver/use_me.c
)

set(F_OBJS
  ${CMAKE_SOURCE_DIR}/src/driver/mod_C_driver.F90
  ${CMAKE_SOURCE_DIR}/src/driver/C_driver_transfer.F90
)

# Create the ypp executable target
add_driver_executable(ypp _ypp "${C_OBJS}" "${F_OBJS}")

# Link the internal object libraries for ypp
target_sources(ypp PRIVATE $<TARGET_OBJECTS:driver_ypp>)

foreach(lib IN LISTS GLOBAL_YPP_OBJECT_LIBS)
  target_sources(ypp PRIVATE $<TARGET_OBJECTS:${lib}>)
endforeach()

foreach(lib IN LISTS GLOBAL_SRC_OBJECT_LIBS)
  target_sources(ypp PRIVATE $<TARGET_OBJECTS:${lib}>)
endforeach()

# Link 2Y external libs (like yambo-related libs)
target_link_libraries(ypp PRIVATE ${2Y_EXTERNAL_LIBS})

# Link YPP internal libs only if target exists (better than checking in two loops separately)
foreach(lib IN LISTS 2Y_OBJECT_LIBS YPP_BASIC_LIBS_LD)
  if(TARGET ${lib})
    target_link_libraries(ypp PRIVATE ${lib})
  endif()
endforeach()

# Link optional external dependencies using your macro
foreach(_dep IN LISTS OPTIONAL_DEPENDENCIES)
  link_optional_dependency(ypp ${_dep})
endforeach()

# System libs and options (example: OpenMP, MPI, etc.)
if(ENABLE_OPENMP)
  target_link_libraries(ypp PRIVATE OpenMP::OpenMP_C)
endif()
# devxlib
if(DevXlib_FOUND)
  target_link_libraries(ypp PRIVATE DevXlib::DevXlib)
endif()
