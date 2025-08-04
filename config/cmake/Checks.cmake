include(CheckFunctionExists)

check_function_exists(mallinfo HAVE_MALLINFO)

configure_file(
  ${CMAKE_SOURCE_DIR}/include/headers/common/have_malloc.h.in
  ${CMAKE_SOURCE_DIR}/include/headers/common/have_malloc.h
)