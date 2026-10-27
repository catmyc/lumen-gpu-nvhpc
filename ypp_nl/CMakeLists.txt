# ypp_nl/CMakeLists.txt

project_targets(_libs src ${HAM_LIBS} ${YAMBO_RT_LIBS} ${YAMBO_NL_LIBS})
project_targets(_ypp_libs ypp ${YPP_RT_LIBS} ${YPP_NL_LIBS})
add_project_executable(ypp_nl LIBS ${_libs} ${_ypp_libs})
