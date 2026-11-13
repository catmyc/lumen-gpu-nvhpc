# tdrho/CMakeLists.txt

project_targets(_libs src ${HAM_LIBS} ${YAMBO_RT_LIBS})
add_project_executable(tdrho.x yambo_rt LIBS ${_libs})
