# scf/CMakeLists.txt

project_targets(_libs src ${HAM_LIBS} ${YAMBO_SC_LIBS})
add_project_executable(scf.x yambo_sc LIBS ${_libs})
