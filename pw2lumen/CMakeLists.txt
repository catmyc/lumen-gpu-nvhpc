# pw2lumen/CMakeLists.txt

add_interface_executable(pw2lumen.x pw2lumen
  mod_pw_data.F90
  qexml.F90
  qexsd_p2y.F90
  qeh5_module.F90
  qexpt_p2y.F90
  atmproj_tools.F90
  pw_pseudo_read.F90
  mod_p2y.F90
  numrec_kinds.F90
  mod_numerical.F90
  numrec_module.F90
  numrec_locate.F90
  numrec_polint.F90
  numrec_polcof.F90
  numrec_ddpoly.F90
  num_interpolation_module.F90
  pw_struct_module.F90
  pw_basis_module.F90
  pw_wfc_module.F90
  pw_pseudo_module.F90
  pw_atoms_module.F90
  pw_setqf.F90
  qe_pseudo_init.F90
  p2y_atmproj.F90
  p2y_pseudo.F90
  PP_PWscf_comp.F90
  PP_PWscf_comp_nlcc.F90
  p2y_db1.F90
  p2y_wf.F90
  pw2lumen_main.F90
)
