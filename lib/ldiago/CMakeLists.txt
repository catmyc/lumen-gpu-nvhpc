add_custom_target(ydiago_build ALL
  COMMAND ${CMAKE_MAKE_PROGRAM} ydiago
  WORKING_DIRECTORY ${CMAKE_SOURCE_DIR}  # Run make from top-level dir!
  COMMENT "Building Ydiago library from top-level makefile"
)

add_dependencies(ydiago_build configure_lumen)
