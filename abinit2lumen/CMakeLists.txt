# abinit2lumen/CMakeLists.txt

add_interface_executable(abinit2lumen.x abinit2lumen
  netcdf_data.F90
  abinit2lumen_main.F90
  a2y_db1.F90
  a2y_wf.F90
  a2y_kb_pp.F90
)
