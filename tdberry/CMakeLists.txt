# tdberry/CMakeLists.txt

project_targets(_libs src ${HAM_LIBS} ${LUMEN_RT_LIBS} ${LUMEN_NL_LIBS})
add_project_executable(tdberry.x tdberry LIBS ${_libs})
