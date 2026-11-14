# tdrho_pp/CMakeLists.txt

project_targets(_libs src ${HAM_LIBS} ${YAMBO_RT_LIBS})
project_targets(_ypp_libs ypp ${YPP_RT_LIBS})
add_project_executable(tdrho_pp.x tdrho_pp LIBS ${_libs} ${_ypp_libs})
