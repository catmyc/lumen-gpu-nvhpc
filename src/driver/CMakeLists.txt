# src/driver/CMakeLists.txt

# C sources
set(DRIVER_C_SRCS
  command_line.c
  get_libraries.c
  get_runlevel.c
  get_running_project.c
  get_running_tool.c
  get_version.c
  input_file.c
  launcher.c
  load_environments.c
  options_control.c
  options_help.c
  options_interfaces.c
  options_maker.c
  options_projects.c
  options_yambo.c
  options_ypp.c
  title.c
  tool_init.c
  usage.c
  use_me.c
)

# Fortran sources
set(DRIVER_F_SRCS
  mod_C_driver.F90
  C_driver_transfer.F90
)

# Create object library so it can be reused
add_library(driver_src OBJECT
  ${DRIVER_C_SRCS}
  ${DRIVER_F_SRCS}
)

target_include_directories(driver_src PUBLIC
  ${CMAKE_CURRENT_SOURCE_DIR}
  ${CMAKE_CURRENT_BINARY_DIR}
)
target_compile_definitions(driver_src PRIVATE _FORTRAN_US _C_US ${PRECISION_DEFINITION})
