# scf_pp/CMakeLists.txt

project_targets(_libs src ${HAM_LIBS} ${YAMBO_SC_LIBS})
project_targets(_ypp_libs ypp ${YPP_SC_LIBS})
add_project_executable(scf_pp.x ypp_sc LIBS ${_libs} ${_ypp_libs})
