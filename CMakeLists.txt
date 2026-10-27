cmake_minimum_required(VERSION 3.16)
project(yambo LANGUAGES Fortran C)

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
if(BUILD_YAMBO OR BUILD_YPP)
  set(_src_order ${YAMBO_COMPILE_ORDER})
else()
  set(_src_order ${2Y_COMPILE_ORDER})
endif()
if(BUILD_YAMBO OR BUILD_YPP OR BUILD_P2Y OR BUILD_A2Y OR BUILD_E2Y)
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
if(BUILD_YPP)
  set(_prev_lib "")
  foreach(lib ${YPP_COMPILE_ORDER})
    add_unique_subdir(${CMAKE_SOURCE_DIR}/ypp/${lib} ${CMAKE_BINARY_DIR}/ypp/${lib})
    if(TARGET ${lib}_ypp)
      if(_prev_lib)
        add_dependencies(${lib}_ypp ${_prev_lib}_ypp)
      endif()
      set(_prev_lib ${lib})
    endif()
  endforeach()
endif()

# === Core Executables ===
if(BUILD_YAMBO)
  add_subdirectory(${CMAKE_SOURCE_DIR}/src ${CMAKE_BINARY_DIR}/src)
endif()
if(BUILD_YPP)
  add_subdirectory(${CMAKE_SOURCE_DIR}/ypp ${CMAKE_BINARY_DIR}/ypp)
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
  add_subdirectory(${CMAKE_SOURCE_DIR}/p2y ${CMAKE_BINARY_DIR}/p2y)
endif()
if(BUILD_A2Y)
  add_subdirectory(${CMAKE_SOURCE_DIR}/a2y ${CMAKE_BINARY_DIR}/a2y)
endif()
if(BUILD_E2Y)
  if(NOT ETSF_IO_FOUND)
    message(FATAL_ERROR "BUILD_E2Y requires ETSF_IO: set WITH_ETSF_IO=ON and ETSF_IO_ROOT")
  endif()
  add_subdirectory(${CMAKE_SOURCE_DIR}/e2y ${CMAKE_BINARY_DIR}/e2y)
endif()
