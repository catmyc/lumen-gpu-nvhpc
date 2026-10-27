# a2y/CMakeLists.txt

add_interface_executable(a2y
  netcdf_data.F90
  a2y.F90
  a2y_db1.F90
  a2y_wf.F90
  a2y_kb_pp.F90
)
