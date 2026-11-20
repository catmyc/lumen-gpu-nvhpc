# e2y/CMakeLists.txt

add_interface_executable(e2y e2y
  etsf_data.F90
  e2y.F90
  e2y_db1.F90
  e2y_wf_components.F90
  e2y_wf.F90
  e2y_kb_pp.F90
)
