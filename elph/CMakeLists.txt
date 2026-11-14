# elph/CMakeLists.txt

project_targets(_libs src ${YAMBO_PH_LIBS})
add_project_executable(elph.x elph LIBS ${_libs})
