cmake_minimum_required(VERSION 3.16)
project(yambo LANGUAGES Fortran C)

# === Compiler Flags ===
#This should be removed and we should only use target_compile_defintions
#set(CMAKE_Fortran_FLAGS "-O3 -g -mtune=native -fno-lto -fopenmp -cpp -ffixed-line-length-none -extend-source -Wno-error=line-truncation -fPIE")
#set(CMAKE_Fortran_FLAGS "${CMAKE_Fortran_FLAGS} -O3 -g -mtune=native -fno-lto -fopenmp -cpp -ffixed-line-length-none -extend-source -Wno-error=line-truncation -fPIE")
set(CMAKE_POSITION_INDEPENDENT_CODE OFF)
set(CMAKE_VERBOSE_MAKEFILE ON)

# === Module Search Path ===
list(APPEND CMAKE_MODULE_PATH "${CMAKE_SOURCE_DIR}/config/cmake")

# === Required Packages ===
find_package(Python3 REQUIRED COMPONENTS Interpreter)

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

if(BUILD_P2Y OR BUILD_A2Y OR BUILD_C2Y)
	message(STATUS "Interfaces folders to build in ypp: ${YPP_COMPILE_ORDER}")
	list(APPEND MODULES_TO_BUILD ${2Y_COMPILE_ORDER})
endif()


foreach(lib ${MODULES_TO_BUILD})
  if(lib IN_LIST YAMBO_COMPILE_ORDER AND BUILD_YAMBO)
    add_unique_subdir(${CMAKE_SOURCE_DIR}/src/${lib} ${CMAKE_BINARY_DIR}/src/${lib})
  endif()
  if(lib IN_LIST YPP_COMPILE_ORDER AND BUILD_YPP)
    add_unique_subdir(${CMAKE_SOURCE_DIR}/ypp/${lib} ${CMAKE_BINARY_DIR}/ypp/${lib})
  endif()
endforeach()

# === Core Executables ===
if(BUILD_YAMBO)
  add_subdirectory(${CMAKE_SOURCE_DIR}/src ${CMAKE_BINARY_DIR}/src)
endif()
if(BUILD_YPP)
  add_subdirectory(${CMAKE_SOURCE_DIR}/ypp ${CMAKE_BINARY_DIR}/ypp)
endif()

# === Interfaces ===
if(BUILD_P2Y OR BUILD_A2Y OR BUILD_C2Y)
  add_subdirectory(${CMAKE_SOURCE_DIR}/int_modules ${CMAKE_BINARY_DIR}/int_modules)
endif()
if(BUILD_P2Y)
  add_subdirectory(${CMAKE_SOURCE_DIR}/p2y ${CMAKE_BINARY_DIR}/p2y)
endif()
if(BUILD_A2Y)
  add_subdirectory(${CMAKE_SOURCE_DIR}/a2y ${CMAKE_BINARY_DIR}/a2y)
endif()
if(BUILD_C2Y)
  add_subdirectory(${CMAKE_SOURCE_DIR}/c2y ${CMAKE_BINARY_DIR}/c2y)
endif()
