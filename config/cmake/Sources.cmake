if(WITH_MAGMA)
  add_compile_definitions(_MAGMA)
endif()

# ELPA sources
if(WITH_ELPA)
  add_compile_definitions(_ELPA)
endif()

# Define folders in the correct compilation order
if(ENABLE_PAR_IO)
 set(IO_MODE "io_parallel")
else()
 set(IO_MODE "io_serial")
endif()

set(BASIC_COMPILE_ORDER
  driver 
  tools
  modules
  memory
  allocations
  matrices
  linear_algebra
  parallel
  parser
  communicate
  output 
  common
  timing
  Yio
  io
  ${IO_MODE}
  xc_functionals 
  interface 
  stop_and_restart
  wf_and_fft
  bz_ops
  coulomb
)


set(BASIC_OBJECT_LIBS
  driver_src 
  allocations_src 
  communicate_src 
  tools_src 
  modules_src 
  memory_src   
  matrices_src 
  linear_algebra_src 
  bz_ops_src 
  parallel_src
  parser_src
  output_src
  common_src
  timing_src
  Yio_src
  io_src 
  ${IO_MODE}_src
  xc_functionals_src 
  interface_src 
  stop_and_restart_src 
  wf_and_fft_src 
  coulomb_src
)

set(YAMBO_COMPILE_ORDER
  ${BASIC_COMPILE_ORDER}
  interpolate
  qp_control
  setup
  tddft
  dipoles
  pol_function
  qp
  acfdt
  bse
  nl_response
)

# Define libraries correct linking order
set(YAMBO_OBJECT_LIBS
  ${BASIC_OBJECT_LIBS}
  interpolate_src
  qp_control_src 
  setup_src 
  tddft_src 
  dipoles_src 
  pol_function_src 
  qp_src 
  acfdt_src 
  bse_src
  nl_response_src
  driver_yambo
)


set(YAMBO_OBJECT_LIBS_LD
  ${CMAKE_BINARY_DIR}/src/bse/libbse_src.a 
  ${CMAKE_BINARY_DIR}/src/io/libio_src.a 
  ${CMAKE_BINARY_DIR}/src/${IO_MODE}/lib${IO_MODE}_src.a 
  ${CMAKE_BINARY_DIR}/src/pol_function/libpol_function_src.a 
  ${CMAKE_BINARY_DIR}/src/dipoles/libdipoles_src.a 
  ${CMAKE_BINARY_DIR}/src/tddft/libtddft_src.a 
  ${CMAKE_BINARY_DIR}/src/setup/libsetup_src.a 
  ${CMAKE_BINARY_DIR}/src/qp_control/libqp_control_src.a 
  ${CMAKE_BINARY_DIR}/src/interpolate/libinterpolate_src.a 
  ${CMAKE_BINARY_DIR}/src/coulomb/libcoulomb_src.a 
)


# Define folders in the correct compilation order
set(2Y_COMPILE_ORDER
 ${BASIC_COMPILE_ORDER}
  interpolate
  qp_control
  setup
)
# Define object libraries in the correct linking order
set(2Y_OBJECT_LIBS
  ${BASIC_OBJECT_LIBS}
  #driver_src 
  interpolate_src
  qp_control_src
  setup_src 
)

# Define folders in the correct compilation order
set(YPP_COMPILE_ORDER
    YPPmodules
    interface 
    qp
    plotting 
    k-points 
    symmetries 
    bits 
    electrons 
    dipoles   
    excitons
    post_bse
)

# Define object libraries in the correct linking order
set(YPP_LIBS_LD
    YPPmodules_ypp
    interface_ypp
    qp_ypp
    plotting_ypp
    k-points_ypp 
    symmetries_ypp 
    bits_ypp
    electrons_ypp 
    dipoles_ypp
    excitons_ypp
    post_bse_ypp
)


# === Libraries ===
set(YAMBO_INTERNAL_LIBS
  ${CMAKE_BINARY_DIR}/lib/qe_pseudo/libqe_pseudo.a
  ${CMAKE_BINARY_DIR}/lib/slatec/libslatec.a
  ${CMAKE_BINARY_DIR}/lib/math77/libmath77.a
)

set(YAMBO_EXTERNAL_LIBS
	${LA_LIBRARIES}
	${FFTW_LIBRARIES}
	${NetCDF_LIBRARIES}
	#${NETCDF_FORTRAN_LIBRARIES}
	#${NETCDF_C_LIBRARIES}
	${HDF5_LIBRARIES}
	${LIBXC_LIBRARIES}
)

set(2Y_EXTERNAL_LIBS
   -L${CMAKE_SOURCE_DIR}/lib/
   -lint_modules -l_Y_bz_ops -l_Y_stop_and_restart -l_Y_interface -l_Y_setup
   -l_Y_io_parallel -l_Y_io -l_Y_Yio -l_Y_timing -l_Y_common -l_Y_output 
   -l_Y_parser -l_Y_parallel -l_Y_linear_algebra -l_Y_matrices -l_Y_modules 
   -l_Y_communicate -l_Y_allocations -l_Y_memory -l_Y_tools -l_Y_driver
)
