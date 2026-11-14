# floquet_pp/CMakeLists.txt

project_targets(_libs src ${HAM_LIBS} ${YAMBO_RT_LIBS} ${YAMBO_NL_LIBS} ${YAMBO_SC_LIBS} ${YAMBO_FL_LIBS})
project_targets(_ypp_libs ypp ${YPP_RT_LIBS} ${YPP_NL_LIBS} ${YPP_FL_LIBS})
add_project_executable(floquet_pp.x floquet_pp LIBS ${_libs} ${_ypp_libs})
