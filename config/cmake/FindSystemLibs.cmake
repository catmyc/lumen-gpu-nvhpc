set(SYSTEM_LIBS
  pthread
  m
  dl
  z
  #sz
  #curl
  #crypto
)
add_library(SystemDeps INTERFACE)
target_link_libraries(SystemDeps INTERFACE ${SYSTEM_LIBS})
