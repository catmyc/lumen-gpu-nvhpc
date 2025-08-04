# lib/External/ELPA.cmake
include(ExternalProject)

ExternalProject_Add(elpa
  PREFIX elpa
  SOURCE_DIR ${CMAKE_SOURCE_DIR}/lib/elpa
  CMAKE_ARGS
    -DCMAKE_INSTALL_PREFIX=<INSTALL_DIR>
    -DCMAKE_Fortran_COMPILER=${CMAKE_Fortran_COMPILER}
    -DCMAKE_C_COMPILER=${CMAKE_C_COMPILER}
    -DCMAKE_BUILD_TYPE=${CMAKE_BUILD_TYPE}
  BUILD_ALWAYS OFF
  BUILD_IN_SOURCE 1
)

ExternalProject_Get_Property(elpa install_dir)
set(ELPA_LIBRARY ${install_dir}/lib/libelpa.a PARENT_SCOPE)
set(ELPA_INCLUDE_DIR ${install_dir}/include PARENT_SCOPE)

# Make them visible globally
set(ELPA_LIBRARY ${ELPA_LIBRARY} PARENT_SCOPE)
set(ELPA_INCLUDE_DIR ${ELPA_INCLUDE_DIR} PARENT_SCOPE)
