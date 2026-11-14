# config/cmake/DriverShared.cmake
#
# Helper to build one of the *2y interface executables (abinit2lumen.x, e2y, pw2lumen.x).
# Each interface folder contains its own C driver (<name>_driver.c, launcher.c,
# options_interfaces.c, options_maker.c) and its Fortran sources; the common
# driver and the basic Yambo libraries are taken from the src/ object libraries.
#
#   add_interface_executable(<name> <base> <fortran sources...>)
# <name> is the executable (pw2lumen.x, ...), <base> the base name of its C driver (pw2lumen_driver.c)
function(add_interface_executable name base)
  set(C_OBJS
    ${CMAKE_CURRENT_SOURCE_DIR}/${base}_driver.c
    ${CMAKE_CURRENT_SOURCE_DIR}/launcher.c
    ${CMAKE_CURRENT_SOURCE_DIR}/options_interfaces.c
    ${CMAKE_CURRENT_SOURCE_DIR}/options_maker.c
  )
  preprocess_fortran(PROCESSED_F ${ARGN})
  add_executable(${name} ${C_OBJS} ${PROCESSED_F})
  link_executable_to_bin(${name})

  # Basic Yambo libraries (and int_modules) needed by the interfaces
  set(_2y_libs "")
  foreach(lib IN LISTS 2Y_COMPILE_ORDER)
    list(APPEND _2y_libs ${lib}_src)
    target_include_directories(${name} PRIVATE ${CMAKE_BINARY_DIR}/src/${lib})
  endforeach()
  list(APPEND _2y_libs int_modules_src qe_pseudo)
  target_include_directories(${name} PRIVATE ${CMAKE_BINARY_DIR}/int_modules ${CMAKE_BINARY_DIR}/lib/qe_pseudo)
  foreach(objlib IN LISTS _2y_libs)
    if(objlib STREQUAL "qe_pseudo")
      continue()
    endif()
    target_sources(${name} PRIVATE $<TARGET_OBJECTS:${objlib}>)
  endforeach()
  # the Fortran modules of these libraries must exist before compiling the interface
  add_dependencies(${name} ${_2y_libs})

  target_include_directories(${name} PRIVATE
    ${YAMBO_INCLUDE_DIRS}
    ${CMAKE_CURRENT_SOURCE_DIR}
    ${HDF5_INCLUDE_DIRS}
    ${NetCDF_INCLUDE_DIRS}
    ${IOTK_INCLUDE_DIR}
    ${LIBXC_INCLUDE_DIRS}
    ${LIBXC_INCLUDE_DIR}
  )
  target_compile_definitions(${name} PRIVATE ${PRECISION_DEFINITION} _C_US _FORTRAN_US)
  set_target_properties(${name} PROPERTIES LINK_FLAGS "-no-pie")

  target_link_libraries(${name} PRIVATE
    ${YAMBO_INTERNAL_LIBS}
    ${YAMBO_EXTERNAL_LIBS}
    ${IOTK_LIBRARY}
    SystemDeps
  )
  if(DevXlib_FOUND)
    target_link_libraries(${name} PRIVATE DevXlib::DevXlib)
  endif()
  if(ENABLE_MPI)
    target_link_libraries(${name} PRIVATE MPI::MPI_Fortran)
  endif()
endfunction()
