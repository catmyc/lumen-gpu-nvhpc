# scf/CMakeLists.txt

project_targets(_libs src ${HAM_LIBS} ${LUMEN_SC_LIBS})
add_project_executable(scf.x scf LIBS ${_libs})
