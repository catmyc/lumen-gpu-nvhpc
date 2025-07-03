include(FetchContent)

FetchContent_Declare(
  iotk_full
  GIT_REPOSITORY https://github.com/QEF/iotk
  GIT_TAG        master
)
FetchContent_MakeAvailable(iotk_full)

set(IOTK_SRC_DIR ${iotk_full_SOURCE_DIR}/iotk)

file(GLOB IOTK_SOURCES CONFIGURE_DEPENDS
    ${IOTK_SRC_DIR}/*.F9090
    ${IOTK_SRC_DIR}/*.f90
    ${IOTK_SRC_DIR}/*.F90
)
preprocess_fortran(PROCESSED_SOURCES ${IOTK_SOURCES})
add_library(iotk STATIC ${PROCESSED_SOURCES})
target_include_directories(iotk PUBLIC ${IOTK_SRC_DIR})
target_compile_definitions(iotk PUBLIC __IOTK__)
