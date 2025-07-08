# CMakeLists.txt.in - Template for module folder

set(MODULE_NAME modules)

set(OBJS_MODULE
mod_pars.F90
mod_stderr.F90
mod_parallel.F90
mod_parallel_interface.F90
mod_com_interfcs.F90
mod_descriptors.F90
mod_com.F90
mod_IO.F90
mod_IO_interfaces.F90
mod_pars.F90
mod_units.F90
mod_lexical_sort.F90
mod_stderr.F90
mod_openmp.F90
mod_memory.F90
mod_parallel.F90
mod_parallel_interface.F90
mod_matrix.F90
mod_SLK.F90
mod_linear_algebra.F90
mod_wrapper.F90
mod_wrapper_omp.F90
mod_drivers.F90
mod_FFT.F90
mod_LIVE_t.F90
mod_logo.F90
mod_cutoff_ws.F90
mod_descriptors.F90
mod_com.F90
mod_com_interfcs.F90
mod_timing.F90
mod_R_lattice.F90
mod_electrons.F90
mod_wave_func.F90
mod_OUTPUT.F90
mod_xc_functionals.F90
mod_global_XC.F90
mod_matrix_operate.F90
mod_D_lattice.F90
mod_frequency.F90
mod_vec_operate.F90
mod_X.F90
mod_DIPOLES.F90
mod_functions.F90
mod_zeros.F90
mod_atom_proj.F90
mod_pseudo.F90
mod_QP.F90
mod_MPA.F90
mod_cusolverdn_y.F90
mod_gpu.F90
mod_collision_el.F90
mod_collision_ext.F90
mod_ALLOC.F90
mod_BS.F90
mod_BS_solvers.F90
mod_QP_CTL.F90
mod_TDDFT.F90
mod_ACFDT.F90
mod_MAGNONS.F90
mod_DICHROISM.F90
mod_PHOTOLUM.F90
mod_IO.F90
mod_IO_interfaces.F90
mod_COLL_interfaces.F90
mod_POL_FIT.F90
mod_hamiltonian.F90
mod_debug.F90
mod_interfaces.F90
mod_interpolate_tools.F90
mod_interpolate.F90
SET_logicals.F90
SET_defaults.F90
)

file(GLOB MODULE_SOURCES
  CONFIGURE_DEPENDS
  ${CMAKE_CURRENT_SOURCE_DIR}/*.F90
)

preprocess_fortran(PROCESSED_SOURCES ${OBJS_MODULE})

add_library(${MODULE_NAME}_src OBJECT ${PROCESSED_SOURCES})
set(GLOBAL_SRC_OBJECT_LIBS ${GLOBAL_SRC_OBJECT_LIBS} ${MODULE_NAME}_src CACHE INTERNAL "")

target_include_directories(${MODULE_NAME}_src PRIVATE ${CMAKE_CURRENT_SOURCE_DIR} ${CMAKE_BINARY_DIR}/src/driver)
# Link to driver_objs to access c_driver.mod
target_sources(${MODULE_NAME}_src PRIVATE $<TARGET_OBJECTS:driver_src>)
target_link_libraries(${MODULE_NAME}_src PRIVATE qe_pseudo driver_src)
target_compile_definitions(${MODULE_NAME}_src PRIVATE ${EXECUTABLE_NAMES} _FORTRAN_US _C_US)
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
if(WITH_NETCDF AND NetCDF_FOUND)
	#find_package(NetCDF REQUIRED COMPONENTS Fortran)
  target_include_directories(${MODULE_NAME}_src PRIVATE ${NetCDF_INCLUDE_DIRS})
  target_link_libraries(${MODULE_NAME}_src PRIVATE ${NetCDF_LIBRARIES})
  target_compile_definitions(${MODULE_NAME}_src PRIVATE _NETCDF)
endif()
