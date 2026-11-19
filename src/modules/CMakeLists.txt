# CMakeLists.txt.in - Template for module folder

set(MODULE_NAME modules)

# Parser modules (always included)
set(mods_parser
    mod_com.F90
    mod_com_interfcs.F90
    mod_descriptors.F90
    mod_drivers.F90
    mod_electrons.F90
    mod_lexical_sort.F90
    mod_memory.F90
    mod_openmp.F90
    mod_OUTPUT.F90
    mod_parallel.F90
    mod_pars.F90
    mod_R_lattice.F90
    mod_stderr.F90
    mod_units.F90
)

# GPU-specific base objects
set(DEV_objects_BASE "")
if(ENABLE_OPENACC)
    list(APPEND DEV_objects_BASE mod_cudafor.F90 mod_cufft.F90)
elseif(ENABLE_OPENMP_GPU)
    if(ENABLE_MKLGPU)
        list(APPEND DEV_objects_BASE mod_mklfft_gpu.F90)
    elseif(ENABLE_HIP)
        list(APPEND DEV_objects_BASE mod_hip.F90 mod_hipfft.F90)
    endif()
endif()

# Device objects (always included if GPU is enabled)
set(DEV_objects "")
if(ENABLE_GPU)
    list(APPEND DEV_objects mod_cusolverdn_y.F90 mod_gpu.F90)
else()
    # Always include these modules even when GPU is disabled, as other modules depend on them
    # These modules have conditional compilation and provide dummy implementations when GPU is off
    list(APPEND DEV_objects mod_cusolverdn_y.F90 mod_gpu.F90)
endif()

# Memory modules
set(mod_memory
    ${DEV_objects_BASE}
    ${DEV_objects}
    mod_FFT.F90
    mod_wave_func.F90
    mod_LIVE_t.F90
)

# Matrix modules
set(mod_matrices
    mod_BS.F90
    mod_BS_solvers.F90
    mod_collision_el.F90
    mod_DIPOLES.F90
    mod_D_lattice.F90
    mod_frequency.F90
    mod_functions.F90
    mod_interfaces.F90
    mod_matrix.F90
    mod_matrix_operate.F90
    mod_parallel_interface.F90
    mod_QP.F90
    mod_SLK.F90
    mod_TDDFT.F90
    mod_timing.F90
    mod_X.F90
)

set(OBJS_MODULE
${mods_parser}
${mod_memory}
${mod_matrices}
mod_zeros.F90
mod_PHOTOLUM.F90
mod_vec_operate.F90
mod_IO.F90
mod_IO_interfaces.F90
mod_xc_functionals.F90
mod_global_XC.F90
mod_pseudo.F90
mod_smearing.F90
mod_MPA.F90
mod_nl_resp.F90
mod_atom_proj.F90
mod_POL_FIT.F90
mod_ACFDT.F90
mod_QP_CTL.F90
)

file(GLOB MODULE_SOURCES
  CONFIGURE_DEPENDS
  ${CMAKE_CURRENT_SOURCE_DIR}/*.F90
)


#Libxc headers, before preprocess
if(WITH_LIBXC)
  # 1. Standard include mechanism for compilation
  include_directories(${LIBXC_INCLUDE_DIR})

  # 2. Inject Libxc into Yambo's custom preprocessor tracking variable
  list(APPEND YAMBO_INCLUDE_DIRS "${LIBXC_INCLUDE_DIR}")
endif()



preprocess_fortran(PROCESSED_SOURCES ${OBJS_MODULE})

add_library(${MODULE_NAME}_src OBJECT ${PROCESSED_SOURCES})
set(GLOBAL_SRC_OBJECT_LIBS ${GLOBAL_SRC_OBJECT_LIBS} ${MODULE_NAME}_src CACHE INTERNAL "")

target_include_directories(${MODULE_NAME}_src PRIVATE ${CMAKE_CURRENT_SOURCE_DIR} ${CMAKE_BINARY_DIR}/src/driver ${DEVXLIB_INCLUDE_DIR})
# Link to driver_objs to access c_driver.mod
target_sources(${MODULE_NAME}_src PRIVATE $<TARGET_OBJECTS:driver_src>)
target_link_libraries(${MODULE_NAME}_src PRIVATE qe_pseudo driver_src)
target_compile_definitions(${MODULE_NAME}_src PRIVATE ${EXECUTABLE_NAMES} _FORTRAN_US _C_US ${PRECISION_DEFINITION})
#NetCDF
if(WITH_NETCDF AND NetCDF_FOUND)
	#find_package(NetCDF REQUIRED COMPONENTS Fortran)
  target_include_directories(${MODULE_NAME}_src PRIVATE ${NetCDF_INCLUDE_DIRS})
  target_link_libraries(${MODULE_NAME}_src PRIVATE ${NetCDF_LIBRARIES})
  target_compile_definitions(${MODULE_NAME}_src PRIVATE _NETCDF)
endif()
