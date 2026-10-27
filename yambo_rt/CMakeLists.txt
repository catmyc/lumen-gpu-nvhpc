# yambo_rt/CMakeLists.txt

project_targets(_libs src ${HAM_LIBS} ${YAMBO_RT_LIBS})
add_project_executable(yambo_rt LIBS ${_libs})
