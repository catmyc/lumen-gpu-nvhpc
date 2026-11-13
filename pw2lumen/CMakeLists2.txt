# CMakeLists.txt.in - Template for module folder

set(MODULE_NAME interfaces_p2y)

set(OBJS_MODULE
mod_pw_data.F90 
qexml.F90 
qexsd_p2y.F90 
qeh5_module.F90
qexpt_p2y.F90
atmproj_tools.F90
pw_pseudo_read.F90
mod_p2y.F90
numrec_kinds.F90
mod_numerical.F90
numrec_module.F90
numrec_locate.F90
numrec_polint.F90
numrec_polcof.F90
numrec_ddpoly.F90
pw_struct_module.F90
num_interpolation_module.F90
pw_basis_module.F90
pw_wfc_module.F90
pw_pseudo_module.F90
pw_atoms_module.F90
pw_setqf.F90 
qe_pseudo_init.F90
p2y_atmproj.F90 
p2y_pseudo.F90 
PP_PWscf_comp.F90 
PP_PWscf_comp_nlcc.F90 
p2y_db1.F90 
p2y_wf.F90 
p2y.F90
)

file(GLOB MODULE_SOURCES
  CONFIGURE_DEPENDS
  ${CMAKE_CURRENT_SOURCE_DIR}/*.F90
)

preprocess_fortran(PROCESSED_SOURCES ${OBJS_MODULE})

add_library(${MODULE_NAME}_src OBJECT ${PROCESSED_SOURCES})

target_include_directories(${MODULE_NAME}_src PRIVATE ${CMAKE_CURRENT_SOURCE_DIR})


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

target_compile_definitions(${MODULE_NAME}_src PRIVATE ${PRECISION_DEFINITION})
