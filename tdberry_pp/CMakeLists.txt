# tdberry_pp/CMakeLists.txt

project_targets(_libs src ${HAM_LIBS} ${YAMBO_RT_LIBS} ${YAMBO_NL_LIBS})
project_targets(_ypp_libs ypp ${YPP_RT_LIBS} ${YPP_NL_LIBS})
add_project_executable(tdberry_pp.x tdberry_pp LIBS ${_libs} ${_ypp_libs})
