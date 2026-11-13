# CMakeLists.txt.in - Template for module folder

set(MODULE_NAME interfaces_a2y)

set(OBJS_MODULE
netcdf_data.F90
a2y.F90 
a2y_db1.F90 
a2y_wf.F90 
a2y_kb_pp.F90
)

file(GLOB MODULE_SOURCES
  CONFIGURE_DEPENDS
  ${CMAKE_CURRENT_SOURCE_DIR}/*.F90
)

preprocess_fortran(PROCESSED_SOURCES ${OBJS_MODULE})

add_library(${MODULE_NAME}_src OBJECT ${PROCESSED_SOURCES})

target_include_directories(${MODULE_NAME}_src PRIVATE ${CMAKE_CURRENT_SOURCE_DIR})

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

target_compile_definitions(a2y PRIVATE ${PRECISION_DEFINITION})
