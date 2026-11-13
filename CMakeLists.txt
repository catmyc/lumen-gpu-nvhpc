cmake_minimum_required(VERSION 3.16)
project(yambo LANGUAGES Fortran C)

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
option(YAMBO_VERBOSE_BUILD "Print full commands and compiler output during the build" OFF)
if(YAMBO_VERBOSE_BUILD)
  set(CMAKE_VERBOSE_MAKEFILE ON)
else()
  # Only the [ nn%] progress lines are shown; full output goes to <build>/log/compile_yambo.log
  # (and is echoed on screen only if a command fails)
  set(CMAKE_VERBOSE_MAKEFILE OFF)
  file(MAKE_DIRECTORY "${CMAKE_BINARY_DIR}/log")
  file(WRITE "${CMAKE_BINARY_DIR}/log/compile_yambo.log" "")
  set(YAMBO_QUIET_LAUNCHER "${Python3_EXECUTABLE} ${CMAKE_SOURCE_DIR}/scripts/quiet_launcher.py ${CMAKE_BINARY_DIR}/log/compile_yambo.log")
  set_property(GLOBAL PROPERTY RULE_LAUNCH_COMPILE "${YAMBO_QUIET_LAUNCHER}")
  set_property(GLOBAL PROPERTY RULE_LAUNCH_LINK "${YAMBO_QUIET_LAUNCHER}")
  set_property(GLOBAL PROPERTY RULE_LAUNCH_CUSTOM "${YAMBO_QUIET_LAUNCHER}")
endif()

# === Module Search Path ===
list(APPEND CMAKE_MODULE_PATH "${CMAKE_SOURCE_DIR}/config/cmake")

# === Global Includes ===
set(YAMBO_INCLUDE_DIRS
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
include_directories(${YAMBO_INCLUDE_DIRS})

# Object libraries are registered in these cached lists by each folder: start empty at every configure
set(GLOBAL_SRC_OBJECT_LIBS "" CACHE INTERNAL "")
set(GLOBAL_YPP_OBJECT_LIBS "" CACHE INTERNAL "")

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

# ===Executables ===
message(STATUS "Executables to build: ${EXECUTABLE_TARGETS}")

# === Projects that need double precision ===
# (non-linear and F-optics: they do not compile in single precision)
if(NOT ENABLE_DOUBLE)
  foreach(_p NL FL)
    foreach(_e YAMBO YPP)
      if(BUILD_${_e}_${_p})
        message(FATAL_ERROR "BUILD_${_e}_${_p}=ON requires double precision: configure with -DENABLE_DOUBLE=ON")
      endif()
    endforeach()
  endforeach()
endif()

# === Projects: which libraries are needed ===
# (a project executable needs the libraries of the projects it is built on)
set(_need_yambo OFF)
set(_need_ypp OFF)
if(BUILD_YAMBO)
  set(_need_yambo ON)
endif()
if(BUILD_YPP)
  set(_need_yambo ON)
  set(_need_ypp ON)
endif()
foreach(_p PH SC RT NL FL)
  if(BUILD_YAMBO_${_p})
    set(_need_yambo ON)
  endif()
  if(BUILD_YPP_${_p})
    set(_need_yambo ON)
    set(_need_ypp ON)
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
_any(_need_ph      BUILD_YAMBO_PH BUILD_YPP_PH)
_any(_need_sc      BUILD_YAMBO_SC BUILD_YPP_SC BUILD_YAMBO_FL BUILD_YPP_FL)
_any(_need_rt      BUILD_YAMBO_RT BUILD_YPP_RT BUILD_YAMBO_NL BUILD_YPP_NL BUILD_YAMBO_FL BUILD_YPP_FL)
_any(_need_nl      BUILD_YAMBO_NL BUILD_YPP_NL BUILD_YAMBO_FL BUILD_YPP_FL)
_any(_need_fl      BUILD_YAMBO_FL BUILD_YPP_FL)
_any(_need_ypp_rt  BUILD_YPP_RT BUILD_YPP_NL BUILD_YPP_FL)
_any(_need_ypp_nl  BUILD_YPP_NL BUILD_YPP_FL)
_any(_need_ham     _need_sc _need_rt)

# === Build Object Libraries ===
set(MODULES_TO_BUILD "")
if(BUILD_YAMBO)
	message(STATUS "Yambo folders to build in src: ${YAMBO_COMPILE_ORDER}")
	list(APPEND MODULES_TO_BUILD ${YAMBO_COMPILE_ORDER})
endif()
if(BUILD_YPP)
	message(STATUS "Ypp folders to build in ypp: ${YPP_COMPILE_ORDER}")
	list(APPEND MODULES_TO_BUILD ${YPP_COMPILE_ORDER})
endif()

if(BUILD_P2Y OR BUILD_A2Y OR BUILD_E2Y)
	message(STATUS "Interfaces folders to build in src: ${2Y_COMPILE_ORDER}")
	list(APPEND MODULES_TO_BUILD ${2Y_COMPILE_ORDER})
endif()


# The folders are compiled in the order of the *_COMPILE_ORDER lists: each folder
# depends on the previous one, so that the Fortran .mod files it uses exist
# (parallel builds would otherwise race on modules not listed as link dependencies)
if(_need_yambo OR _need_ypp)
  set(_src_order ${YAMBO_COMPILE_ORDER})
else()
  set(_src_order ${2Y_COMPILE_ORDER})
endif()
if(_need_yambo OR _need_ypp OR BUILD_P2Y OR BUILD_A2Y OR BUILD_E2Y)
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
if(_need_ypp)
  set(_prev_lib "")
  foreach(lib ${YPP_COMPILE_ORDER})
    add_unique_subdir(${CMAKE_SOURCE_DIR}/lumen_pp/${lib} ${CMAKE_BINARY_DIR}/lumen_pp/${lib})
    if(TARGET ${lib}_ypp)
      if(_prev_lib)
        add_dependencies(${lib}_ypp ${_prev_lib}_ypp)
      endif()
      set(_prev_lib ${lib})
    endif()
  endforeach()
endif()

# === Libraries of the projects ===
# Each group of folders is chained to what it is built on (the Fortran modules must exist)
if(_need_yambo)
  set(_yambo_last bse_src)
  if(_need_ham)
    add_project_lib_chain(hamiltonian_libs src "${_yambo_last}" ${HAM_LIBS})
    set(_ham_last ${hamiltonian_libs_LAST})
  endif()
  if(_need_ph)
    add_project_lib_chain(elph src "${_yambo_last}" ${YAMBO_PH_LIBS})
    set(_ph_last ${elph_LAST})
  endif()
  if(_need_sc)
    add_project_lib_chain(scf src "${_ham_last}" ${YAMBO_SC_LIBS})
    set(_sc_last ${scf_LAST})
  endif()
  if(_need_rt)
    add_project_lib_chain(tdrho src "${_ham_last}" ${YAMBO_RT_LIBS})
    set(_rt_last ${tdrho_LAST})
  endif()
  if(_need_nl)
    add_project_lib_chain(tdberry src "${_rt_last}" ${YAMBO_NL_LIBS})
    set(_nl_last ${tdberry_LAST})
  endif()
  if(_need_fl)
    add_project_lib_chain(floquet src "${_nl_last};${_sc_last}" ${YAMBO_FL_LIBS})
    set(_fl_last ${floquet_LAST})
  endif()
endif()
if(_need_ypp)
  set(_ypp_last post_bse_ypp)
  if(BUILD_YPP_PH)
    add_project_lib_chain(elph_pp ypp "${_ypp_last};${_ph_last}" ${YPP_PH_LIBS})
  endif()
  if(BUILD_YPP_SC)
    add_project_lib_chain(scf_pp ypp "${_ypp_last};${_sc_last}" ${YPP_SC_LIBS})
  endif()
  if(_need_ypp_rt)
    add_project_lib_chain(tdrho_pp ypp "${_ypp_last};${_rt_last}" ${YPP_RT_LIBS})
    set(_ypp_rt_last ${tdrho_pp_LAST})
  endif()
  if(_need_ypp_nl)
    add_project_lib_chain(tdberry_pp ypp "${_ypp_rt_last};${_nl_last}" ${YPP_NL_LIBS})
    set(_ypp_nl_last ${tdberry_pp_LAST})
  endif()
  if(BUILD_YPP_FL)
    add_project_lib_chain(floquet_pp ypp "${_ypp_nl_last};${_fl_last}" ${YPP_FL_LIBS})
  endif()
endif()

# === Core Executables ===
if(BUILD_YAMBO)
  add_subdirectory(${CMAKE_SOURCE_DIR}/src ${CMAKE_BINARY_DIR}/src)
endif()
if(BUILD_YPP)
  add_subdirectory(${CMAKE_SOURCE_DIR}/lumen_pp ${CMAKE_BINARY_DIR}/lumen_pp)
endif()

# === Interfaces ===
if(BUILD_C2Y)
  message(WARNING "c2y is not built: it has no driver in the one-folder-per-executable layout (the Makefile build skips it too)")
endif()
if(BUILD_P2Y OR BUILD_A2Y OR BUILD_E2Y)
  include(${CMAKE_SOURCE_DIR}/config/cmake/DriverShared.cmake)
  add_subdirectory(${CMAKE_SOURCE_DIR}/int_modules ${CMAKE_BINARY_DIR}/int_modules)
  add_dependencies(int_modules_src setup_src)
endif()
if(BUILD_P2Y)
  add_subdirectory(${CMAKE_SOURCE_DIR}/pw2lumen ${CMAKE_BINARY_DIR}/pw2lumen)
endif()
if(BUILD_A2Y)
  add_subdirectory(${CMAKE_SOURCE_DIR}/abinit2lumen ${CMAKE_BINARY_DIR}/abinit2lumen)
endif()
if(BUILD_E2Y)
  if(NOT ETSF_IO_FOUND)
    message(FATAL_ERROR "BUILD_E2Y requires ETSF_IO: set WITH_ETSF_IO=ON and ETSF_IO_ROOT")
  endif()
  add_subdirectory(${CMAKE_SOURCE_DIR}/e2y ${CMAKE_BINARY_DIR}/e2y)
endif()

# === Projects ===
# folders of the project executables (elph.x, scf.x, tdrho.x, tdberry.x, floquet.x and the _pp.x post-processing ones)
set(_dir_yambo_ph elph)
set(_dir_yambo_sc scf)
set(_dir_yambo_rt tdrho)
set(_dir_yambo_nl tdberry)
set(_dir_yambo_fl floquet)
set(_dir_ypp_ph elph_pp)
set(_dir_ypp_sc scf_pp)
set(_dir_ypp_rt tdrho_pp)
set(_dir_ypp_nl tdberry_pp)
set(_dir_ypp_fl floquet_pp)
foreach(_p ph sc rt nl fl)
  string(TOUPPER ${_p} _P)
  if(BUILD_YAMBO_${_P})
    add_subdirectory(${CMAKE_SOURCE_DIR}/${_dir_yambo_${_p}} ${CMAKE_BINARY_DIR}/${_dir_yambo_${_p}})
  endif()
  if(BUILD_YPP_${_P})
    add_subdirectory(${CMAKE_SOURCE_DIR}/${_dir_ypp_${_p}} ${CMAKE_BINARY_DIR}/${_dir_ypp_${_p}})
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
