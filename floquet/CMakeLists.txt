# floquet/CMakeLists.txt

project_targets(_libs src ${HAM_LIBS} ${YAMBO_RT_LIBS} ${YAMBO_NL_LIBS} ${YAMBO_SC_LIBS} ${YAMBO_FL_LIBS})
add_project_executable(floquet.x yambo_fl LIBS ${_libs})
