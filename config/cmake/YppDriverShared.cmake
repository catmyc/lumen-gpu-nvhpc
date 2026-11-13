# config/cmake/YppDriverShared.cmake

function(add_ypp_executable name macro c_sources f_sources)
  preprocess_fortran(PROCESSED_F ${f_sources})
  add_library(${name}_ypp OBJECT ${c_sources})
  target_sources(${name}_ypp PRIVATE ${PROCESSED_F})
  # Note me the _C_US and _FORTRAN_US
  target_compile_definitions(${name}_ypp PRIVATE ${macro} _C_US _FORTRAN_US ${PRECISION_DEFINITION})
  target_include_directories(${name}_ypp PRIVATE ${CMAKE_SOURCE_DIR}/lumen_pp/driver)

  add_executable(${name} ${CMAKE_SOURCE_DIR}/src/driver/driver.c)
  target_compile_definitions(${name} PRIVATE ${macro} ${PRECISION_DEFINITION})
  target_include_directories(${name} PRIVATE ${YAMBO_INCLUDE_DIRS})
  target_sources(${name} PRIVATE $<TARGET_OBJECTS:${name}_ypp>)
  set_target_properties(${name} PROPERTIES 
  LINKER_LANGUAGE C
  LINK_FLAGS "-no-pie")
endfunction()