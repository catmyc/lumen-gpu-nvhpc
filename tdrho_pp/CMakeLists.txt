# tdrho_pp/CMakeLists.txt

project_targets(_libs src ${HAM_LIBS} ${LUMEN_RT_LIBS})
project_targets(_lpp_libs lpp ${LPP_RT_LIBS})
add_project_executable(tdrho_pp.x tdrho_pp LIBS ${_libs} ${_lpp_libs})
