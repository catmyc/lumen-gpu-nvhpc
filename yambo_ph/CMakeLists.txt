# yambo_ph/CMakeLists.txt

project_targets(_libs src ${YAMBO_PH_LIBS})
add_project_executable(yambo_ph LIBS ${_libs})
