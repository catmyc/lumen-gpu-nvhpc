# CMakeLists.txt.in - Template for module folder

set(MODULE_NAME interfaces_p2y)

set(OBJS_MODULE
mod_pw_data.F 
qexml.F 
qexsd_p2y.F 
qeh5_module.F
qexpt_p2y.F
atmproj_tools.F
pw_pseudo_read.F
mod_p2y.F
numrec_kinds.F
mod_numerical.F
numrec_module.F
numrec_locate.F
numrec_polint.F
numrec_polcof.F
numrec_ddpoly.F
pw_struct_module.F
num_interpolation_module.F
pw_basis_module.F
pw_wfc_module.F
pw_pseudo_module.F
pw_atoms_module.F
pw_setqf.F 
qe_pseudo_init.F
p2y_atmproj.F 
p2y_pseudo.F 
PP_PWscf_comp.F 
PP_PWscf_comp_nlcc.F 
p2y_db1.F 
p2y_wf.F 
p2y.F
)

file(GLOB MODULE_SOURCES
  CONFIGURE_DEPENDS
  ${CMAKE_CURRENT_SOURCE_DIR}/*.F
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

if(WITH_MPI)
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