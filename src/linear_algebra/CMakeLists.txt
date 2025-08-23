# CMakeLists.txt.in - Template for module folder

set(MODULE_NAME linear_algebra)

# Conditional objects based on SCALAPACK support
if(WITH_SCALAPACK)
    set(SLK_objects
        SLK_test.F90
        SLK_ORTHO_group.F90
        SLK_ORTHO_init.F90
        SLK_setup.F90
        PARALLEL_inversion.F90
        PARALLEL_HERMITIAN_diagonalization.F90
        PARALLEL_lin_system.F90
        PARALLEL_M_by_M.F90
        PARALLEL_M_by_V.F90
        SLK_tools.F90
    )
endif()

# Conditional objects based on SLEPC support
if(WITH_SLEPC)
    set(SLEPC_objects
        MATRIX_slepc.F90
    )
endif()

# Conditional objects based on GPU and PGI compiler support
if(ENABLE_GPU AND ENABLE_PGI)
    set(GPU_objects
        SERIAL_lin_system_gpu.F90
    )
endif()

set(OBJS_MODULE
mod_wrapper.F90
mod_wrapper_omp.F90
mod_linear_algebra.F90
LINEAR_ALGEBRA_driver.F90
SERIAL_SVD.F90
SERIAL_inversion.F90
SERIAL_diagonalization.F90
SERIAL_HERMITIAN_diagonalization.F90
SERIAL_lin_system.F90
${SLK_objects}
${SLEPC_objects}
${GPU_objects}
)

file(GLOB MODULE_SOURCES
  CONFIGURE_DEPENDS
  ${CMAKE_CURRENT_SOURCE_DIR}/*.F90
)

preprocess_fortran(PROCESSED_SOURCES ${OBJS_MODULE})

add_library(${MODULE_NAME}_src OBJECT ${PROCESSED_SOURCES})
set(GLOBAL_SRC_OBJECT_LIBS ${GLOBAL_SRC_OBJECT_LIBS} ${MODULE_NAME}_src CACHE INTERNAL "")

target_include_directories(${MODULE_NAME}_src PRIVATE ${CMAKE_CURRENT_SOURCE_DIR})
target_link_libraries(${MODULE_NAME}_src PRIVATE modules_src driver_src)

target_include_directories(${MODULE_NAME}_src PRIVATE ${CMAKE_CURRENT_SOURCE_DIR} ${CMAKE_BINARY_DIR}/src/modules/ ${CMAKE_BINARY_DIR}/src/driver/)
target_include_directories(${MODULE_NAME}_src PRIVATE ${DEVXLIB_INCLUDE_DIR})
