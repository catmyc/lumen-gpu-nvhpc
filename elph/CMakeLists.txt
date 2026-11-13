# elph/CMakeLists.txt

project_targets(_libs src ${YAMBO_PH_LIBS})
add_project_executable(elph.x yambo_ph LIBS ${_libs})
