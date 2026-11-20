# floquet/CMakeLists.txt

project_targets(_libs src ${HAM_LIBS} ${LUMEN_RT_LIBS} ${LUMEN_NL_LIBS} ${LUMEN_SC_LIBS} ${LUMEN_FL_LIBS})
add_project_executable(floquet.x floquet LIBS ${_libs})
