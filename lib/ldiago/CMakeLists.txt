add_custom_target(ldiago_build ALL
  COMMAND ${CMAKE_MAKE_PROGRAM} ldiago
  WORKING_DIRECTORY ${CMAKE_SOURCE_DIR}  # Run make from top-level dir!
  COMMENT "Building ldiago library from top-level makefile"
)

add_dependencies(ldiago_build configure_lumen)
