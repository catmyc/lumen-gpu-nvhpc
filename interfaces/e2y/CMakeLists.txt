# CMakeLists.txt.in - Template for module folder

set(MODULE_NAME interfaces_e2y)

set(OBJS_MODULE
etsf_data.F90 
e2y.F90
e2y_db1.F90 
e2y_wf_components.F90 
e2y_wf.F90 
e2y_kb_pp.F90
)

file(GLOB MODULE_SOURCES
  CONFIGURE_DEPENDS
  ${CMAKE_CURRENT_SOURCE_DIR}/*.F90
)

preprocess_fortran(PROCESSED_SOURCES ${OBJS_MODULE})

add_library(${MODULE_NAME}_src OBJECT ${PROCESSED_SOURCES})

target_include_directories(${MODULE_NAME}_src PRIVATE ${CMAKE_CURRENT_SOURCE_DIR})

if(WITH_IOTK)
  target_include_directories(${MODULE_NAME}_src PRIVATE ${IOTK_INCLUDE_DIR})
  target_link_libraries(${MODULE_NAME}_src PRIVATE ${IOTK_LIBRARY})
endif()

#devxlib
if(DevXlib_FOUND)
  target_link_libraries(${MODULE_NAME}_src PRIVATE DevXlib::DevXlib)
endif()



