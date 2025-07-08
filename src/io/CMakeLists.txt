# CMakeLists.txt.in - Template for module folder

set(MODULE_NAME io)

set(OBJS_MODULE
ver_is_gt_or_eq.F90
io_E_SOC_map.F90
io_RIM.F90
io_RIM_W.F90
io_GROT.F90
io_QINDX.F90
io_QP_and_GF.F90
io_X.F90
io_MPA.F90
io_DB1.F90
io_WF.F90
io_KB_abinit.F90
io_KB_pwscf.F90
io_HF_and_locXC.F90
io_BS_Fxc.F90
io_NLCC_pwscf.F90
io_ATMPROJ_pwscf.F90
io_descriptors.F90
io_BSS_diago.F90
io_BSS_Haydock.F90
io_BSS_invert.F90
io_USPP_pwscf.F90
io_header.F90
io_Double_Grid.F90
io_COL_CUT.F90
io_DB1_selective_scan.F90
variables_X.F90
variables_DIPOLES.F90
variables_Overlaps.F90
io_out_of_date.F90
io_full_SYMMs.F90
io_kpts.F90
)

file(GLOB MODULE_SOURCES
  CONFIGURE_DEPENDS
  ${CMAKE_CURRENT_SOURCE_DIR}/*.F90
)

preprocess_fortran(PROCESSED_SOURCES ${OBJS_MODULE})

add_library(${MODULE_NAME}_src OBJECT ${PROCESSED_SOURCES})
set(GLOBAL_SRC_OBJECT_LIBS ${GLOBAL_SRC_OBJECT_LIBS} ${MODULE_NAME}_src CACHE INTERNAL "")

target_include_directories(${MODULE_NAME}_src PRIVATE ${CMAKE_CURRENT_SOURCE_DIR})

#devxlib
if (CMAKE_Fortran_COMPILER_ID STREQUAL "GNU")
    set(DEVXLIB_INCLUDE_DIR "/usr/lib/x86_64-linux-gnu/gfortran/gfortran/no_gpu/include" CACHE PATH "Path to libxc include directory")
elseif (CMAKE_Fortran_COMPILER_ID STREQUAL "Intel")
  set(DEVXLIB_INCLUDE_DIR "/usr/lib/x86_64-linux-gnu/intel/ifx/no_gpu/include/" CACHE PATH "Path to libxc include directory")
endif()
if(NOT DEVXLIB_INCLUDE_DIR STREQUAL "NOTFOUND")
  target_include_directories(${MODULE_NAME}_src PRIVATE ${DEVXLIB_INCLUDE_DIR})
else()
  message(WARNING "DevXlib include directory not found; some features might be disabled.")
endif()
#NetCDF
if(WITH_NETCDF)
	#find_package(NetCDF REQUIRED COMPONENTS Fortran)
  target_include_directories(${MODULE_NAME}_src PRIVATE ${NetCDF_INCLUDE_DIRS})
  target_link_libraries(${MODULE_NAME}_src PRIVATE ${NetCDF_LIBRARIES})
  target_compile_definitions(${MODULE_NAME}_src PRIVATE _NETCDF)
endif()
target_link_libraries(${MODULE_NAME}_src PRIVATE modules_src driver_src qe_pseudo)
target_include_directories(${MODULE_NAME}_src PRIVATE ${CMAKE_CURRENT_SOURCE_DIR} ${CMAKE_BINARY_DIR}/src/modules/ ${CMAKE_BINARY_DIR}/src/driver/)
