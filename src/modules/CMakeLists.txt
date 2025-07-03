# CMakeLists.txt.in - Template for module folder

set(MODULE_NAME modules)

set(OBJS_MODULE
mod_pars.F
mod_stderr.F
mod_parallel.F
mod_parallel_interface.F
mod_com_interfcs.F
mod_descriptors.F
mod_com.F
mod_IO.F
mod_IO_interfaces.F
mod_pars.F
mod_units.F
mod_lexical_sort.F
mod_stderr.F
mod_openmp.F
mod_memory.F
mod_parallel.F
mod_parallel_interface.F
mod_matrix.F
mod_SLK.F
mod_linear_algebra.F
mod_wrapper.F
mod_wrapper_omp.F
mod_drivers.F
mod_FFT.F
mod_LIVE_t.F
mod_logo.F
mod_cutoff_ws.F
mod_descriptors.F
mod_com.F
mod_com_interfcs.F
mod_timing.F
mod_R_lattice.F
mod_electrons.F
mod_wave_func.F
mod_OUTPUT.F
mod_xc_functionals.F
mod_global_XC.F
mod_matrix_operate.F
mod_D_lattice.F
mod_frequency.F
mod_vec_operate.F
mod_X.F
mod_DIPOLES.F
mod_functions.F
mod_zeros.F
mod_atom_proj.F
mod_pseudo.F
mod_QP.F
mod_MPA.F
mod_cusolverdn_y.F
mod_gpu.F
mod_collision_el.F
mod_collision_ext.F
mod_ALLOC.F
mod_BS.F
mod_BS_solvers.F
mod_QP_CTL.F
mod_TDDFT.F
mod_ACFDT.F
mod_MAGNONS.F
mod_DICHROISM.F
mod_PHOTOLUM.F
mod_IO.F
mod_IO_interfaces.F
mod_COLL_interfaces.F
mod_POL_FIT.F
mod_hamiltonian.F
mod_debug.F
mod_interfaces.F
mod_interpolate_tools.F
mod_interpolate.F
SET_logicals.F
SET_defaults.F
)

file(GLOB MODULE_SOURCES
  CONFIGURE_DEPENDS
  ${CMAKE_CURRENT_SOURCE_DIR}/*.F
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
  find_package(NetCDF REQUIRED COMPONENTS Fortran)
  target_include_directories(${MODULE_NAME}_src PRIVATE ${NetCDF_INCLUDE_DIRS})
  target_link_libraries(${MODULE_NAME}_src PRIVATE ${NetCDF_LIBRARIES})
  target_compile_definitions(${MODULE_NAME}_src PRIVATE _NETCDF)
endif()