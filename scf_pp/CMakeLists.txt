# scf_pp/CMakeLists.txt

project_targets(_libs src ${HAM_LIBS} ${LUMEN_SC_LIBS})
project_targets(_lpp_libs lpp ${LPP_SC_LIBS})
add_project_executable(scf_pp.x scf_pp LIBS ${_libs} ${_lpp_libs})
