# tdberry/CMakeLists.txt

project_targets(_libs src ${HAM_LIBS} ${YAMBO_RT_LIBS} ${YAMBO_NL_LIBS})
add_project_executable(tdberry.x tdberry LIBS ${_libs})
