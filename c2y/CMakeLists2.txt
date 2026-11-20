# CMakeLists.txt.in - Template for module folder

set(MODULE_NAME interfaces_c2y)

set(OBJS_MODULE
c2y.F90 
c2y_db1.F90 
c2y_wf.F90 
c2y_file_name.F90 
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


# === External Libraries ===
find_package(OpenMP REQUIRED)
target_link_libraries(${MODULE_NAME}_src PRIVATE OpenMP::OpenMP_C)

if(ENABLE_MPI)
  target_link_libraries(${MODULE_NAME}_src PRIVATE MPI::MPI_Fortran)
endif()

if(WITH_NETCDF)
  target_include_directories(${MODULE_NAME}_src PRIVATE ${NetCDF_INCLUDE_DIRS})
  target_link_libraries(${MODULE_NAME}_src PRIVATE ${NetCDF_LIBRARIES})
  target_compile_definitions(${MODULE_NAME}_src PRIVATE _NETCDF)
endif()

if(WITH_IOTK)
  target_include_directories(${MODULE_NAME}_src PRIVATE ${IOTK_INCLUDE_DIR})
  target_link_libraries(${MODULE_NAME}_src PRIVATE ${IOTK_LIBRARY})
endif()

if(WITH_HDF5)
  target_include_directories(${MODULE_NAME}_src PRIVATE ${HDF5_INCLUDE_DIRS})
  target_link_libraries(${MODULE_NAME}_src PRIVATE ${HDF5_LIBRARIES} ${HDF5_HL_LIBRARIES})
endif()

if(LIBXC_FOUND_BY_PACKAGE)
  target_include_directories(${MODULE_NAME}_src PRIVATE ${LIBXC_INCLUDE_DIR})
  target_link_libraries(${MODULE_NAME}_src PRIVATE Libxc::Libxc)
else()
  target_include_directories(${MODULE_NAME}_src PRIVATE ${LIBXC_INCLUDE_DIR})
  target_link_libraries(${MODULE_NAME}_src PRIVATE ${2Y_OBJECT_LIBS} ${LIBXC_LIBRARY})
endif()

target_compile_definitions(c2y PRIVATE ${PRECISION_DEFINITION})
