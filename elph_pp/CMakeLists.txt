# elph_pp/CMakeLists.txt

project_targets(_libs src ${YAMBO_PH_LIBS})
project_targets(_ypp_libs ypp ${YPP_PH_LIBS})
add_project_executable(elph_pp.x elph_pp LIBS ${_libs} ${_ypp_libs})
