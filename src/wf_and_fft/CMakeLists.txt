# CMakeLists.txt.in - Template for module folder

set(MODULE_NAME wf_and_fft)

# Always compiled
set(OBJS_MODULE
  fft_setup.F90
  fft_free.F90
  scatter_Bamp_using_the_gradient.F90
  fft_check_size.F90
  WF_free.F90
  WF_alloc.F90
  WF_shift_kpoint.F90
  WF_symm_kpoint_incl.F90
  scatter_Bamp_spin.F90
  scatter_Bamp_incl.F90
  scatter_Gamp_incl.F90
  WF_spatial_inversion.F90
  WF_load.F90
  WF_symm.F90
  WF_apply_symm_incl.F90
  eval_R_minus_R.F90 
  scatter_Modscr.F90 
  load_cc.F90
  PP_uspp_init.F90
  PP_addus_vloc_aug.F90
  PP_vloc_augment.F90
  PP_compute_becp.F90
  PP_becprod_calc.F90
  PP_scatterBamp_init.F90
  PP_rotate_becp.F90
  PP_addus_rhotw_aug.F90
)

# === Conditional Sources ===

# FFT_more
if(ENABLE_YPP_RT OR ENABLE_YPP_NL)
  list(APPEND OBJS_MODULE fft_1d.F90)
endif()

if((ENABLE_YPP_RT AND NOT ENABLE_FFTW) OR (ENABLE_YPP_NL AND NOT ENABLE_FFTW))
  list(APPEND OBJS_MODULE fft_singleton.F90)
endif()

# FFT_object
if(ENABLE_FFTW)
  list(APPEND OBJS_MODULE fft_3d_fftw.F90)
elseif(ENABLE_FFTSG)
  list(APPEND OBJS_MODULE fft_3d_sg.F90 sgfft.F90)
else()
  list(APPEND OBJS_MODULE fft_3d_qe.F90 fft_desc_init.F90)
endif()

# WF_rot_object
if(ENABLE_SC)
  list(APPEND OBJS_MODULE WF_rotate.F90)
endif()

# WF_der_objects
if(ENABLE_SC OR ENABLE_RT)
  list(APPEND OBJS_MODULE WF_derivative.F90)
endif()

# FFT_gpu
if(ENABLE_CUDA)
  list(APPEND OBJS_MODULE fft_3d_cuda.F90)
elseif(ENABLE_HIP)
  list(APPEND OBJS_MODULE fft_3d_hip.F90)
endif()

file(GLOB MODULE_SOURCES
  CONFIGURE_DEPENDS
  ${CMAKE_CURRENT_SOURCE_DIR}/*.F90
)

# === Build object lib ===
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
target_include_directories(${MODULE_NAME}_src PRIVATE ${DEVXLIB_INCLUDE_DIR})
target_link_libraries(${MODULE_NAME}_src PRIVATE modules_src parser_src qe_pseudo driver_src)
target_include_directories(${MODULE_NAME}_src PRIVATE ${CMAKE_CURRENT_SOURCE_DIR} ${CMAKE_BINARY_DIR}/src/modules/ ${CMAKE_BINARY_DIR}/src/parser/  ${CMAKE_BINARY_DIR}/src/modules/ ${CMAKE_BINARY_DIR}/src/driver/)
