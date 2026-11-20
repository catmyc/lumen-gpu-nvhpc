cmake_minimum_required(VERSION 3.16)
project(lumen LANGUAGES Fortran C)

# The preprocessed sources (file.f90) are written in the build folder: in the source
# folder they would clash with file.F90 on case-insensitive file systems (macOS)
if("${CMAKE_BINARY_DIR}" STREQUAL "${CMAKE_SOURCE_DIR}")
  message(FATAL_ERROR "In-source builds are not supported: use a separate build folder")
endif()

# === Compiler Flags ===
#This should be removed and we should only use target_compile_defintions
#set(CMAKE_Fortran_FLAGS "-O3 -g -mtune=native -fno-lto -fopenmp -cpp -ffixed-line-length-none -extend-source -Wno-error=line-truncation -fPIE")
#set(CMAKE_Fortran_FLAGS "${CMAKE_Fortran_FLAGS} -O3 -g -mtune=native -fno-lto -fopenmp -cpp -ffixed-line-length-none -extend-source -Wno-error=line-truncation -fPIE")
set(CMAKE_POSITION_INDEPENDENT_CODE OFF)

find_package(Python3 REQUIRED COMPONENTS Interpreter)

# === Build verbosity ===
option(LUMEN_VERBOSE_BUILD "Print full commands and compiler output during the build" OFF)
if(LUMEN_VERBOSE_BUILD)
  set(CMAKE_VERBOSE_MAKEFILE ON)
else()
  # Only the [ nn%] progress lines are shown; full output goes to <build>/log/compile_lumen.log
  # (and is echoed on screen only if a command fails)
  set(CMAKE_VERBOSE_MAKEFILE OFF)
  file(MAKE_DIRECTORY "${CMAKE_BINARY_DIR}/log")
  file(WRITE "${CMAKE_BINARY_DIR}/log/compile_lumen.log" "")
  set(LUMEN_QUIET_LAUNCHER "${Python3_EXECUTABLE} ${CMAKE_SOURCE_DIR}/scripts/quiet_launcher.py ${CMAKE_BINARY_DIR}/log/compile_lumen.log")
  set_property(GLOBAL PROPERTY RULE_LAUNCH_COMPILE "${LUMEN_QUIET_LAUNCHER}")
  set_property(GLOBAL PROPERTY RULE_LAUNCH_LINK "${LUMEN_QUIET_LAUNCHER}")
  set_property(GLOBAL PROPERTY RULE_LAUNCH_CUSTOM "${LUMEN_QUIET_LAUNCHER}")
endif()

# === Module Search Path ===
list(APPEND CMAKE_MODULE_PATH "${CMAKE_SOURCE_DIR}/config/cmake")

# === Global Includes ===
set(LUMEN_INCLUDE_DIRS
  ${CMAKE_SOURCE_DIR}/include
  ${CMAKE_SOURCE_DIR}/include/headers/common
  ${CMAKE_SOURCE_DIR}/include/headers/parser
  ${CMAKE_SOURCE_DIR}/include/driver
  ${CMAKE_SOURCE_DIR}/include/version
  ${CMAKE_BINARY_DIR}
)

# === Configuration ===
include(config/cmake/Options.cmake)
include(config/cmake/Dependencies.cmake)
include(config/cmake/Sources.cmake)
include(config/cmake/PreprocessFortran.cmake)
include(config/cmake/AddUniqueSubDir.cmake)
include(config/cmake/Macros.cmake)
include(config/cmake/Projects.cmake)
include(config/cmake/DriverShared.cmake)
include(config/cmake/Checks.cmake)
include_directories(${LUMEN_INCLUDE_DIRS})

# Object libraries are registered in these cached lists by each folder: start empty at every configure
set(GLOBAL_SRC_OBJECT_LIBS "" CACHE INTERNAL "")
set(GLOBAL_LPP_OBJECT_LIBS "" CACHE INTERNAL "")

# Add external libraries
add_subdirectory(lib)

# ========= Compilation options ========== 
if(ENABLE_DOUBLE)
    set(PRECISION_DEFINITION _DOUBLE) # I set precision definition so that I can propagate to individual targets in bin/CMakeLists.txt
    message(STATUS "Compiling with double precision ${PRECISION_DEFINITION}")
    # Otherwise, I would hard-code all libraries and all executables to use _DOUBLE.
else()
    set(PRECISION_DEFINITION "")  # no definition
endif()

# === Executables ===
# All the BUILD_* options are ON by default. The ones that cannot be built in this
# configuration are skipped: tdberry and floquet (non-linear and F-optics) do not
# compile in single precision, e2y needs ETSF_IO
if(NOT ENABLE_DOUBLE)
  foreach(_o BUILD_TDBERRY BUILD_TDBERRY_PP BUILD_FLOQUET BUILD_FLOQUET_PP)
    if(${_o})
      message(STATUS "${_o} skipped: it needs double precision (-DENABLE_DOUBLE=ON)")
      set(${_o} OFF)
    endif()
  endforeach()
endif()
if(BUILD_E2Y AND NOT ETSF_IO_FOUND)
  message(STATUS "BUILD_E2Y skipped: it needs ETSF_IO (-DWITH_ETSF_IO=ON and ETSF_IO_ROOT)")
  set(BUILD_E2Y OFF)
endif()
set(_exe_LUMEN          lumen.x)
set(_exe_LUMEN_PP       lumen_pp.x)
set(_exe_PW2LUMEN       pw2lumen.x)
set(_exe_ABINIT2LUMEN   abinit2lumen.x)
set(_exe_E2Y            e2y)
set(_exe_ELPH           elph.x)
set(_exe_ELPH_PP        elph_pp.x)
set(_exe_SCF            scf.x)
set(_exe_SCF_PP         scf_pp.x)
set(_exe_TDRHO          tdrho.x)
set(_exe_TDRHO_PP       tdrho_pp.x)
set(_exe_TDBERRY        tdberry.x)
set(_exe_TDBERRY_PP     tdberry_pp.x)
set(_exe_FLOQUET        floquet.x)
set(_exe_FLOQUET_PP     floquet_pp.x)
set(EXECUTABLE_TARGETS "")
foreach(_e LUMEN LUMEN_PP PW2LUMEN ABINIT2LUMEN E2Y ELPH ELPH_PP SCF SCF_PP TDRHO TDRHO_PP
           TDBERRY TDBERRY_PP FLOQUET FLOQUET_PP)
  if(BUILD_${_e})
    list(APPEND EXECUTABLE_TARGETS ${_exe_${_e}})
  endif()
endforeach()
message(STATUS "Executables to build: ${EXECUTABLE_TARGETS}")

# Project of each executable folder
set(_proj_ph ELPH)
set(_proj_sc SCF)
set(_proj_rt TDRHO)
set(_proj_nl TDBERRY)
set(_proj_fl FLOQUET)

# === Projects: which libraries are needed ===
# (a project executable needs the libraries of the projects it is built on)
set(_need_lumen OFF)
set(_need_lpp OFF)
if(BUILD_LUMEN)
  set(_need_lumen ON)
endif()
if(BUILD_LUMEN_PP)
  set(_need_lumen ON)
  set(_need_lpp ON)
endif()
foreach(_p ph sc rt nl fl)
  if(BUILD_${_proj_${_p}})
    set(_need_lumen ON)
  endif()
  if(BUILD_${_proj_${_p}}_PP)
    set(_need_lumen ON)
    set(_need_lpp ON)
  endif()
endforeach()
# _any(<out> <options...>): ON if any of the options is enabled
function(_any out)
  set(${out} OFF PARENT_SCOPE)
  foreach(_o ${ARGN})
    if(${_o})
      set(${out} ON PARENT_SCOPE)
    endif()
  endforeach()
endfunction()
_any(_need_ph      BUILD_ELPH BUILD_ELPH_PP)
_any(_need_sc      BUILD_SCF BUILD_SCF_PP BUILD_FLOQUET BUILD_FLOQUET_PP)
_any(_need_rt      BUILD_TDRHO BUILD_TDRHO_PP BUILD_TDBERRY BUILD_TDBERRY_PP BUILD_FLOQUET BUILD_FLOQUET_PP)
_any(_need_nl      BUILD_TDBERRY BUILD_TDBERRY_PP BUILD_FLOQUET BUILD_FLOQUET_PP)
_any(_need_fl      BUILD_FLOQUET BUILD_FLOQUET_PP)
_any(_need_lpp_rt  BUILD_TDRHO_PP BUILD_TDBERRY_PP BUILD_FLOQUET_PP)
_any(_need_lpp_nl  BUILD_TDBERRY_PP BUILD_FLOQUET_PP)
_any(_need_ham     _need_sc _need_rt)

# === Build Object Libraries ===
set(MODULES_TO_BUILD "")
if(BUILD_LUMEN)
	message(STATUS "Lumen folders to build in src: ${LUMEN_COMPILE_ORDER}")
	list(APPEND MODULES_TO_BUILD ${LUMEN_COMPILE_ORDER})
endif()
if(BUILD_LUMEN_PP)
	message(STATUS "Lumen_pp folders to build in lumen_pp: ${LPP_COMPILE_ORDER}")
	list(APPEND MODULES_TO_BUILD ${LPP_COMPILE_ORDER})
endif()

if(BUILD_PW2LUMEN OR BUILD_ABINIT2LUMEN OR BUILD_E2Y)
	message(STATUS "Interfaces folders to build in src: ${2Y_COMPILE_ORDER}")
	list(APPEND MODULES_TO_BUILD ${2Y_COMPILE_ORDER})
endif()


# The folders are compiled in the order of the *_COMPILE_ORDER lists: each folder
# depends on the previous one, so that the Fortran .mod files it uses exist
# (parallel builds would otherwise race on modules not listed as link dependencies)
if(_need_lumen OR _need_lpp)
  set(_src_order ${LUMEN_COMPILE_ORDER})
else()
  set(_src_order ${2Y_COMPILE_ORDER})
endif()
if(_need_lumen OR _need_lpp OR BUILD_PW2LUMEN OR BUILD_ABINIT2LUMEN OR BUILD_E2Y)
  set(_prev_lib "")
  foreach(lib ${_src_order})
    add_unique_subdir(${CMAKE_SOURCE_DIR}/src/${lib} ${CMAKE_BINARY_DIR}/src/${lib})
    if(TARGET ${lib}_src)
      if(_prev_lib)
        add_dependencies(${lib}_src ${_prev_lib}_src)
      endif()
      set(_prev_lib ${lib})
    endif()
  endforeach()
endif()
if(_need_lpp)
  set(_prev_lib "")
  foreach(lib ${LPP_COMPILE_ORDER})
    add_unique_subdir(${CMAKE_SOURCE_DIR}/lumen_pp/${lib} ${CMAKE_BINARY_DIR}/lumen_pp/${lib})
    if(TARGET ${lib}_lpp)
      if(_prev_lib)
        add_dependencies(${lib}_lpp ${_prev_lib}_lpp)
      endif()
      set(_prev_lib ${lib})
    endif()
  endforeach()
endif()

# === Libraries of the projects ===
# Each group of folders is chained to what it is built on (the Fortran modules must exist)
if(_need_lumen)
  set(_lumen_last bse_src)
  if(_need_ham)
    add_project_lib_chain(hamiltonian_libs src "${_lumen_last}" ${HAM_LIBS})
    set(_ham_last ${hamiltonian_libs_LAST})
  endif()
  if(_need_ph)
    add_project_lib_chain(elph src "${_lumen_last}" ${LUMEN_PH_LIBS})
    set(_ph_last ${elph_LAST})
  endif()
  if(_need_sc)
    add_project_lib_chain(scf src "${_ham_last}" ${LUMEN_SC_LIBS})
    set(_sc_last ${scf_LAST})
  endif()
  if(_need_rt)
    add_project_lib_chain(tdrho src "${_ham_last}" ${LUMEN_RT_LIBS})
    set(_rt_last ${tdrho_LAST})
  endif()
  if(_need_nl)
    add_project_lib_chain(tdberry src "${_rt_last}" ${LUMEN_NL_LIBS})
    set(_nl_last ${tdberry_LAST})
  endif()
  if(_need_fl)
    add_project_lib_chain(floquet src "${_nl_last};${_sc_last}" ${LUMEN_FL_LIBS})
    set(_fl_last ${floquet_LAST})
  endif()
endif()
if(_need_lpp)
  set(_lpp_last post_bse_lpp)
  if(BUILD_ELPH_PP)
    add_project_lib_chain(elph_pp lpp "${_lpp_last};${_ph_last}" ${LPP_PH_LIBS})
  endif()
  if(BUILD_SCF_PP)
    add_project_lib_chain(scf_pp lpp "${_lpp_last};${_sc_last}" ${LPP_SC_LIBS})
  endif()
  if(_need_lpp_rt)
    add_project_lib_chain(tdrho_pp lpp "${_lpp_last};${_rt_last}" ${LPP_RT_LIBS})
    set(_lpp_rt_last ${tdrho_pp_LAST})
  endif()
  if(_need_lpp_nl)
    add_project_lib_chain(tdberry_pp lpp "${_lpp_rt_last};${_nl_last}" ${LPP_NL_LIBS})
    set(_lpp_nl_last ${tdberry_pp_LAST})
  endif()
  if(BUILD_FLOQUET_PP)
    add_project_lib_chain(floquet_pp lpp "${_lpp_nl_last};${_fl_last}" ${LPP_FL_LIBS})
  endif()
endif()

# === Core Executables ===
if(BUILD_LUMEN)
  add_subdirectory(${CMAKE_SOURCE_DIR}/src ${CMAKE_BINARY_DIR}/src)
endif()
if(BUILD_LUMEN_PP)
  add_subdirectory(${CMAKE_SOURCE_DIR}/lumen_pp ${CMAKE_BINARY_DIR}/lumen_pp)
endif()

# === Interfaces ===
if(BUILD_C2Y)
  message(WARNING "c2y is not built: it has no driver in the one-folder-per-executable layout (the Makefile build skips it too)")
endif()
if(BUILD_PW2LUMEN OR BUILD_ABINIT2LUMEN OR BUILD_E2Y)
  include(${CMAKE_SOURCE_DIR}/config/cmake/DriverShared.cmake)
  add_subdirectory(${CMAKE_SOURCE_DIR}/int_modules ${CMAKE_BINARY_DIR}/int_modules)
  add_dependencies(int_modules_src setup_src)
endif()
if(BUILD_PW2LUMEN)
  add_subdirectory(${CMAKE_SOURCE_DIR}/pw2lumen ${CMAKE_BINARY_DIR}/pw2lumen)
endif()
if(BUILD_ABINIT2LUMEN)
  add_subdirectory(${CMAKE_SOURCE_DIR}/abinit2lumen ${CMAKE_BINARY_DIR}/abinit2lumen)
endif()
if(BUILD_E2Y)
  add_subdirectory(${CMAKE_SOURCE_DIR}/e2y ${CMAKE_BINARY_DIR}/e2y)
endif()

# === Projects ===
# folders of the project executables (elph.x, scf.x, tdrho.x, tdberry.x, floquet.x and the _pp.x post-processing ones)
set(_dir_lumen_ph elph)
set(_dir_lumen_sc scf)
set(_dir_lumen_rt tdrho)
set(_dir_lumen_nl tdberry)
set(_dir_lumen_fl floquet)
set(_dir_lpp_ph elph_pp)
set(_dir_lpp_sc scf_pp)
set(_dir_lpp_rt tdrho_pp)
set(_dir_lpp_nl tdberry_pp)
set(_dir_lpp_fl floquet_pp)
foreach(_p ph sc rt nl fl)
  if(BUILD_${_proj_${_p}})
    add_subdirectory(${CMAKE_SOURCE_DIR}/${_dir_lumen_${_p}} ${CMAKE_BINARY_DIR}/${_dir_lumen_${_p}})
  endif()
  if(BUILD_${_proj_${_p}}_PP)
    add_subdirectory(${CMAKE_SOURCE_DIR}/${_dir_lpp_${_p}} ${CMAKE_BINARY_DIR}/${_dir_lpp_${_p}})
  endif()
endforeach()

# === Groups of executables ===
# As in the Makefile build: make core, make rt-project, ... (only the enabled executables)
set(_group_interfaces pw2lumen.x abinit2lumen.x e2y)
set(_group_core       lumen.x lumen_pp.x ${_group_interfaces})
set(_group_ph-project elph.x elph_pp.x)
set(_group_sc-project scf.x scf_pp.x)
set(_group_rt-project tdrho.x tdrho_pp.x)
set(_group_nl-project tdberry.x tdberry_pp.x)
set(_group_fl-project floquet.x floquet_pp.x)
set(_group_main       ${_group_core} ${_group_ph-project} ${_group_sc-project}
                      ${_group_rt-project} ${_group_nl-project} ${_group_fl-project})
set(_groups interfaces core ph-project sc-project rt-project nl-project fl-project main)
set(_enabled_groups "")
foreach(_g ${_groups})
  set(_members "")
  foreach(_e ${_group_${_g}})
    if(TARGET ${_e})
      list(APPEND _members ${_e})
    endif()
  endforeach()
  if(_members)
    add_custom_target(${_g} DEPENDS ${_members})
    string(REPLACE ";" "+" _members_str "${_members}")
    list(APPEND _enabled_groups "${_g}:${_members_str}")
  else()
    add_custom_target(${_g}
      COMMAND ${CMAKE_COMMAND} -E echo "make ${_g}: no executable of this group is enabled (see make info)"
      VERBATIM)
    set_property(TARGET ${_g} PROPERTY RULE_LAUNCH_CUSTOM "")
  endif()
endforeach()

# === Info target ===
# "make info" lists the executables (marking the ones already compiled) and the groups
string(REPLACE ";" "," _info_exes "${EXECUTABLE_TARGETS}")
string(REPLACE ";" "," _info_groups "${_enabled_groups}")
add_custom_target(info
  COMMAND ${CMAKE_COMMAND} -DBIN_DIR=${CMAKE_BINARY_DIR}/bin -DEXES=${_info_exes} -DGROUPS=${_info_groups}
          -P ${CMAKE_SOURCE_DIR}/config/cmake/Info.cmake
  VERBATIM)
# the launcher of the quiet build would hide the list
set_property(TARGET info PROPERTY RULE_LAUNCH_CUSTOM "")
