# config/cmake/DriverShared.cmake

function(add_driver_executable name macro c_sources f_sources)
  preprocess_fortran(PROCESSED_F ${f_sources})
  add_library(${name}_src OBJECT ${c_sources})
  target_sources(${name}_src PRIVATE ${PROCESSED_F})
  target_compile_definitions(${name}_src PRIVATE ${macro} ${PRECISION_DEFINITION} _C_US _FORTRAN_US)
  target_include_directories(${name}_src PRIVATE ${CMAKE_SOURCE_DIR}/src/driver)

  add_executable(${name} ${CMAKE_SOURCE_DIR}/src/driver/driver.c)
  target_compile_definitions(${name} PRIVATE ${macro} ${PRECISION_DEFINITION})
  target_include_directories(${name} PRIVATE ${YAMBO_INCLUDE_DIRS})
  target_sources(${name} PRIVATE $<TARGET_OBJECTS:${name}_src>)
  set_target_properties(${name} PROPERTIES 
  LINKER_LANGUAGE C
  LINK_FLAGS "-no-pie")
endfunction()