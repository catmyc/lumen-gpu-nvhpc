# floquet_pp/CMakeLists.txt

project_targets(_libs src ${HAM_LIBS} ${LUMEN_RT_LIBS} ${LUMEN_NL_LIBS} ${LUMEN_SC_LIBS} ${LUMEN_FL_LIBS})
project_targets(_lpp_libs lpp ${LPP_RT_LIBS} ${LPP_NL_LIBS} ${LPP_FL_LIBS})
add_project_executable(floquet_pp.x floquet_pp LIBS ${_libs} ${_lpp_libs})
