# config/cmake/Projects.cmake
#
# Helpers to build the former "projects" (hamiltonian_libs, elph, scf, tdrho, tdberry, floquet and
# elph_pp, scf_pp, tdrho_pp, tdberry_pp, floquet_pp). They are plain executables built on top of the lumen
# (and lpp) object libraries, as in the Makefile build: no project-specific
# preprocessor flag is used.

# Library folders of each project, in compile order
set(HAM_LIBS         hamiltonian common_scf_td collisions)
set(LUMEN_PH_LIBS    el-ph exc-ph raman interface_ph)
set(LUMEN_SC_LIBS    sc interface_sc)
set(LUMEN_RT_LIBS    real_time_control real_time_hamiltonian real_time_propagation real_time_initialize interface_rt)
set(LUMEN_NL_LIBS    nloptics interface_nl collisions_nl)
set(LUMEN_FL_LIBS    floptics interface_fl)
set(LPP_PH_LIBS      el-ph interface_ph)
set(LPP_SC_LIBS      sc interface_sc)
set(LPP_RT_LIBS      real_time interface_rt)
set(LPP_NL_LIBS      nloptics interface_nl)
set(LPP_FL_LIBS      floptics interface_fl)

# Binary folders where the Fortran modules of the libraries are written
set_property(GLOBAL PROPERTY LUMEN_PROJECT_MODULE_DIRS "")

# All the folders with Fortran modules available to a target of the given kind (src|lpp)
function(project_module_dirs out kind)
  set(dirs "")
  foreach(lib IN LISTS LUMEN_COMPILE_ORDER)
    if(TARGET ${lib}_src)
      list(APPEND dirs ${CMAKE_BINARY_DIR}/src/${lib})
    endif()
  endforeach()
  if(kind STREQUAL "lpp")
    foreach(lib IN LISTS LPP_COMPILE_ORDER)
      if(TARGET ${lib}_lpp)
        list(APPEND dirs ${CMAKE_BINARY_DIR}/lumen_pp/${lib})
      endif()
    endforeach()
  endif()
  get_property(_proj GLOBAL PROPERTY LUMEN_PROJECT_MODULE_DIRS)
  list(APPEND dirs ${_proj} ${CMAKE_BINARY_DIR}/lib/qe_pseudo)
  set(${out} "${dirs}" PARENT_SCOPE)
endfunction()

# Include directories of the external libraries
function(project_external_includes tgt)
  target_include_directories(${tgt} PRIVATE
    ${LUMEN_INCLUDE_DIRS}
    ${HDF5_INCLUDE_DIRS}
    ${NetCDF_INCLUDE_DIRS}
    ${IOTK_INCLUDE_DIR}
    ${LIBXC_INCLUDE_DIRS}
    ${LIBXC_INCLUDE_DIR}
    ${DEVXLIB_INCLUDE_DIR}
  )
endfunction()

# add_project_lib(<name> <src|lpp> <sources...>)
# Called from the CMakeLists.txt of each library folder. Creates the object
# library <name>_<src|lpp>. The folders are chained by add_project_lib_chain.
function(add_project_lib name kind)
  preprocess_fortran(PROCESSED_SOURCES ${ARGN})
  set(tgt ${name}_${kind})
  add_library(${tgt} OBJECT ${PROCESSED_SOURCES})
  project_module_dirs(_mod_dirs ${kind})
  target_include_directories(${tgt} PRIVATE ${CMAKE_CURRENT_SOURCE_DIR} ${_mod_dirs})
  project_external_includes(${tgt})
  set_property(GLOBAL APPEND PROPERTY LUMEN_PROJECT_MODULE_DIRS ${CMAKE_CURRENT_BINARY_DIR})
endfunction()

# add_project_lib_chain(<folder> <src|lpp> "<targets to depend on>" <libs...>)
# Adds <folder>/<lib> for each lib; each library depends on the previous one
# (so that the Fortran modules it uses exist). The last target is returned in
# <folder>_LAST (non alphanumeric characters replaced by _).
function(add_project_lib_chain folder kind first_dep)
  set(_prev "${first_dep}")
  foreach(lib ${ARGN})
    add_unique_subdir(${CMAKE_SOURCE_DIR}/${folder}/${lib} ${CMAKE_BINARY_DIR}/${folder}/${lib})
    set(_t ${lib}_${kind})
    if(TARGET ${_t})
      if(_prev)
        add_dependencies(${_t} ${_prev})
      endif()
      set(_prev ${_t})
    endif()
  endforeach()
  string(MAKE_C_IDENTIFIER ${folder} _id)
  set(${_id}_LAST ${_prev} PARENT_SCOPE)
endfunction()

# add_project_executable(<name> <base> LIBS <object library targets...>)
# <name> is the executable (elph.x, tdrho_pp.x, ...) and <base> the base name of its
# sources (elph, tdrho_pp, ...): the C driver and the main Fortran file are
# <base>_driver.c, <base>_launcher.c, <base>_options_maker.c, options_<base>.c and <base>_main.F90
function(add_project_executable name base)
  cmake_parse_arguments(P "" "" "LIBS" ${ARGN})
  set(C_OBJS
    ${base}_driver.c
    ${base}_launcher.c
    ${base}_options_maker.c
    options_${base}.c
  )
  preprocess_fortran(PROCESSED_SOURCES ${base}_main.F90)
  add_executable(${name} ${C_OBJS} ${PROCESSED_SOURCES})
  link_executable_to_bin(${name})

  set(_kind src)
  set(_libs ${GLOBAL_SRC_OBJECT_LIBS})
  if(base MATCHES "_pp$")
    set(_kind lpp)
    list(APPEND _libs ${GLOBAL_LPP_OBJECT_LIBS})
  endif()
  list(APPEND _libs ${P_LIBS})
  foreach(objlib IN LISTS _libs)
    target_sources(${name} PRIVATE $<TARGET_OBJECTS:${objlib}>)
  endforeach()
  # the Fortran modules of all the libraries must exist before compiling the main file
  add_dependencies(${name} ${_libs})

  project_module_dirs(_mod_dirs ${_kind})
  target_include_directories(${name} PRIVATE ${CMAKE_CURRENT_SOURCE_DIR} ${_mod_dirs})
  project_external_includes(${name})
  target_compile_definitions(${name} PRIVATE ${PRECISION_DEFINITION} _C_US _FORTRAN_US)
  # Some project libraries contain a routine that is also in a base library
  # (e.g. electrons_bands in scf_pp/sc). With the static
  # libraries of the Makefile build the first definition found is used and the
  # unneeded object files are not pulled in: the same is obtained here keeping
  # the first definition, which is the one of the base libraries.
  set_target_properties(${name} PROPERTIES LINK_FLAGS "-no-pie -Wl,--allow-multiple-definition")

  target_link_libraries(${name} PRIVATE
    ${LUMEN_INTERNAL_LIBS}
    ${LUMEN_EXTERNAL_LIBS}
    blas
    modules_src driver_src parser_src qe_pseudo slatec math77
    SystemDeps
  )
  if(_kind STREQUAL "lpp")
    target_link_libraries(${name} PRIVATE LPP_modules_lpp)
  endif()
  if(DevXlib_FOUND)
    target_link_libraries(${name} PRIVATE DevXlib::DevXlib)
  endif()
  if(ENABLE_MPI)
    target_link_libraries(${name} PRIVATE MPI::MPI_Fortran)
  endif()
endfunction()

# project_targets(<out> <src|lpp> <libs...>): object library targets of library folders
function(project_targets out kind)
  set(_t "")
  foreach(lib ${ARGN})
    list(APPEND _t ${lib}_${kind})
  endforeach()
  set(${out} "${_t}" PARENT_SCOPE)
endfunction()
