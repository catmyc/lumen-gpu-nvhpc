# tdrho/CMakeLists.txt

project_targets(_libs src ${HAM_LIBS} ${LUMEN_RT_LIBS})
add_project_executable(tdrho.x tdrho LIBS ${_libs})
