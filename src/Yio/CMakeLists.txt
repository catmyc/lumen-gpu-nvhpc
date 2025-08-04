# CMakeLists.txt.in - Template for module folder

set(MODULE_NAME Yio)

set(OBJS_MODULE
${CMAKE_CURRENT_SOURCE_DIR}/io_connect.F90
${CMAKE_CURRENT_SOURCE_DIR}/io_disconnect.F90
${CMAKE_CURRENT_SOURCE_DIR}/io_control.F90
${CMAKE_CURRENT_SOURCE_DIR}/io_utilities.F90
${CMAKE_CURRENT_SOURCE_DIR}/io_elemental.F90
${CMAKE_CURRENT_SOURCE_DIR}/io_bulk.F90
${CMAKE_CURRENT_SOURCE_DIR}/io_fragment.F90
${CMAKE_CURRENT_SOURCE_DIR}/io_fragment_disconnect.F90
${CMAKE_CURRENT_SOURCE_DIR}/def_variable_elemental.F90
${CMAKE_CURRENT_SOURCE_DIR}/io_variable_elemental.F90
${CMAKE_CURRENT_SOURCE_DIR}/def_variable_bulk.F90
${CMAKE_CURRENT_SOURCE_DIR}/io_variable_bulk.F90
${CMAKE_CURRENT_SOURCE_DIR}/IO_make_directories.F90
${CMAKE_CURRENT_SOURCE_DIR}/IO_and_Messaging_switch.F90
${CMAKE_CURRENT_SOURCE_DIR}/IO_temporary_jobdir_and_strings.F90
)

file(GLOB MODULE_SOURCES
  CONFIGURE_DEPENDS
  ${CMAKE_CURRENT_SOURCE_DIR}/*.F90
)

preprocess_fortran(PROCESSED_SOURCES ${OBJS_MODULE})

# Add C files (manually or via globbing)
file(GLOB C_SOURCES
  CONFIGURE_DEPENDS
  ${CMAKE_CURRENT_SOURCE_DIR}/*.c
)

set(C_OBJS
)
add_library(${MODULE_NAME}_src OBJECT ${PROCESSED_SOURCES})
set(GLOBAL_SRC_OBJECT_LIBS ${GLOBAL_SRC_OBJECT_LIBS} ${MODULE_NAME}_src CACHE INTERNAL "")

target_include_directories(${MODULE_NAME}_src PRIVATE ${CMAKE_CURRENT_SOURCE_DIR})
#NetCDF
if(WITH_NETCDF)
	#find_package(NetCDF REQUIRED COMPONENTS Fortran)
  target_include_directories(${MODULE_NAME}_src PRIVATE ${NetCDF_INCLUDE_DIRS})
  target_link_libraries(${MODULE_NAME}_src PRIVATE ${NetCDF_LIBRARIES})
  target_compile_definitions(${MODULE_NAME}_src PRIVATE _NETCDF ${PRECISION_DEFINITION})
endif()
target_link_libraries(${MODULE_NAME}_src PRIVATE modules_src driver_src parser_src)
target_include_directories(${MODULE_NAME}_src PRIVATE ${CMAKE_CURRENT_SOURCE_DIR} ${CMAKE_BINARY_DIR}/src/modules/ ${CMAKE_CURRENT_SOURCE_DIR} ${CMAKE_BINARY_DIR}/src/parser/ ${CMAKE_BINARY_DIR}/src/driver/)
target_compile_definitions(${MODULE_NAME}_src PRIVATE ${PRECISION_DEFINITION})