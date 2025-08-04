include(${CMAKE_SOURCE_DIR}/config/cmake/DriverShared.cmake)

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
  ${CMAKE_SOURCE_DIR}/src/driver/options_yambo.c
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

add_driver_executable(a2y _a2y "${C_OBJS}" "${F_OBJS}")

target_link_libraries(a2y PRIVATE ${2Y_OBJECT_LIBS} ${2Y_EXTERNAL_LIBS} a2y_src interfaces_a2y_src)

# Optional external libs
find_package(OpenMP REQUIRED)
target_link_libraries(a2y PRIVATE OpenMP::OpenMP_C)

if(ENABLE_MPI)
  target_link_libraries(a2y PRIVATE MPI::MPI_Fortran)
endif()

if(WITH_NETCDF)
  target_include_directories(a2y PRIVATE ${NetCDF_INCLUDE_DIRS})
  target_link_libraries(a2y PRIVATE ${NetCDF_LIBRARIES})
  target_compile_definitions(a2y PRIVATE _NETCDF)
endif()

if(WITH_IOTK)
  target_include_directories(a2y PRIVATE ${IOTK_INCLUDE_DIR})
  target_link_libraries(a2y PRIVATE ${IOTK_LIBRARY})
endif()

if(WITH_HDF5)
  target_include_directories(a2y PRIVATE ${HDF5_INCLUDE_DIRS})
  target_link_libraries(a2y PRIVATE ${HDF5_LIBRARIES} ${HDF5_HL_LIBRARIES})
endif()

if(LIBXC_FOUND_BY_PACKAGE)
  target_include_directories(a2y PRIVATE ${LIBXC_INCLUDE_DIR})
  target_link_libraries(a2y PRIVATE Libxc::Libxc)
else()
  target_include_directories(a2y PRIVATE ${LIBXC_INCLUDE_DIR})
  target_link_libraries(a2y PRIVATE ${LIBXC_LIBRARY})
endif()

target_compile_definitions(a2y PRIVATE ${PRECISION_DEFINITION})
