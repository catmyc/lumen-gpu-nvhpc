# yambo_sc/CMakeLists.txt

project_targets(_libs src ${HAM_LIBS} ${YAMBO_SC_LIBS})
add_project_executable(yambo_sc LIBS ${_libs})
