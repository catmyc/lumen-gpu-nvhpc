cmake_minimum_required(VERSION 3.16)
project(yambo LANGUAGES Fortran C)

# === Compiler Flags ===
#This should be removed and we should only use target_compile_defintions
set(CMAKE_Fortran_FLAGS "-O3 -g -mtune=native -fno-lto -fopenmp -cpp -ffixed-line-length-none -extend-source -Wno-error=line-truncation -fPIE -D_DOUBLE")
#set(CMAKE_Fortran_FLAGS "${CMAKE_Fortran_FLAGS} -O3 -g -mtune=native -fno-lto -fopenmp -cpp -ffixed-line-length-none -extend-source -Wno-error=line-truncation -fPIE")
set(CMAKE_POSITION_INDEPENDENT_CODE OFF)
set(CMAKE_VERBOSE_MAKEFILE OFF)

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
if(WITH_DOUBLE_PRECISION)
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
  list(APPEND MODULES_TO_BUILD ${YAMBO_COMPILE_ORDER})
endif()
if(BUILD_YPP)
  list(APPEND MODULES_TO_BUILD ${YPP_COMPILE_ORDER} ${YPP_BASIC_LIBS})
endif()
if(BUILD_P2Y OR BUILD_A2Y OR BUILD_C2Y)
  list(APPEND MODULES_TO_BUILD ${2Y_COMPILE_ORDER})
endif()

message(STATUS "MODULES TO BUILD: ${MODULES_TO_BUILD}")

foreach(lib ${MODULES_TO_BUILD})
  if(lib IN_LIST YAMBO_COMPILE_ORDER)
    add_unique_subdir(${CMAKE_SOURCE_DIR}/src/${lib} ${CMAKE_BINARY_DIR}/src/${lib})
  endif()
  if(lib IN_LIST YPP_COMPILE_ORDER)
    add_unique_subdir(${CMAKE_SOURCE_DIR}/src/${lib} ${CMAKE_BINARY_DIR}/ypp_from_src/${lib})
  endif()
  if(lib IN_LIST YPP_BASIC_LIBS OR lib IN_LIST YPP_LIBS AND BUILD_YPP)
    add_unique_subdir(${CMAKE_SOURCE_DIR}/ypp/${lib} ${CMAKE_BINARY_DIR}/ypp/${lib})
  endif()
endforeach()

# Is driver always needed?
add_subdirectory(driver)

# === Interfaces ===
add_subdirectory(interfaces/int_modules)
if(BUILD_YAMBO)
  add_subdirectory(yambo)
endif()
if(BUILD_P2Y)
  add_subdirectory(${CMAKE_SOURCE_DIR}/interfaces/p2y ${CMAKE_BINARY_DIR}/interfaces/p2y)
  add_subdirectory(p2y)
endif()
if(BUILD_A2Y)
  add_subdirectory(a2y)
  add_subdirectory(${CMAKE_SOURCE_DIR}/interfaces/a2y ${CMAKE_BINARY_DIR}/interfaces/a2y)
endif()
if(BUILD_C2Y)
  add_subdirectory(c2y)
  add_subdirectory(${CMAKE_SOURCE_DIR}/interfaces/c2y ${CMAKE_BINARY_DIR}/interfaces/c2y)
endif()
if(BUILD_YPP)
  add_subdirectory(${CMAKE_SOURCE_DIR}/ypp ${CMAKE_BINARY_DIR}/ypp)
endif()
