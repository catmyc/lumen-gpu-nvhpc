# elph_pp/CMakeLists.txt

project_targets(_libs src ${LUMEN_PH_LIBS})
project_targets(_lpp_libs lpp ${LPP_PH_LIBS})
add_project_executable(elph_pp.x elph_pp LIBS ${_libs} ${_lpp_libs})
