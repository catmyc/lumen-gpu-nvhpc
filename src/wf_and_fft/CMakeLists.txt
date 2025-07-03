# CMakeLists.txt.in - Template for module folder

set(MODULE_NAME wf_and_fft)

# Always compiled
set(OBJS_MODULE
  fft_setup.F fft_free.F
  scatter_Bamp_using_the_gradient.F
  fft_check_size.F
  WF_free.F WF_alloc.F WF_shift_kpoint.F WF_symm_kpoint_incl.F
  scatter_Bamp_spin.F scatter_Bamp_incl.F scatter_Gamp_incl.F
  WF_spatial_inversion.F WF_load.F WF_symm.F WF_apply_symm_incl.F
  eval_R_minus_R.F scatter_Modscr.F load_cc.F
  PP_uspp_init.F PP_addus_vloc_aug.F PP_vloc_augment.F
  PP_compute_becp.F PP_becprod_calc.F PP_scatterBamp_init.F
  PP_rotate_becp.F PP_addus_rhotw_aug.F
)

# === Conditional Sources ===

# FFT_more
if(ENABLE_YPP_RT OR ENABLE_YPP_NL)
  list(APPEND OBJS_MODULE fft_1d.F)
endif()

if((ENABLE_YPP_RT AND NOT ENABLE_FFTW) OR (ENABLE_YPP_NL AND NOT ENABLE_FFTW))
  list(APPEND OBJS_MODULE fft_singleton.F)
endif()

# FFT_object
if(ENABLE_FFTW)
  list(APPEND OBJS_MODULE fft_3d_fftw.F)
elseif(ENABLE_FFTSG)
  list(APPEND OBJS_MODULE fft_3d_sg.F sgfft.F)
else()
  list(APPEND OBJS_MODULE fft_3d_qe.F fft_desc_init.F)
endif()

# WF_rot_object
if(ENABLE_SC)
  list(APPEND OBJS_MODULE WF_rotate.F)
endif()

# WF_der_objects
if(ENABLE_SC OR ENABLE_RT)
  list(APPEND OBJS_MODULE WF_derivative.F)
endif()

# FFT_gpu
if(ENABLE_CUDA)
  list(APPEND OBJS_MODULE fft_3d_cuda.F)
elseif(ENABLE_HIP)
  list(APPEND OBJS_MODULE fft_3d_hip.F)
endif()

file(GLOB MODULE_SOURCES
  CONFIGURE_DEPENDS
  ${CMAKE_CURRENT_SOURCE_DIR}/*.F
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