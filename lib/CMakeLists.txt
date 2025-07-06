# lib/CMakeLists.txt

cmake_minimum_required(VERSION 3.16)

# set(MKL_LINK 
#   "-Wl,--start-group \
#   ${MKLROOT}/lib/intel64/libmkl_intel_lp64.a \
#   ${MKLROOT}/lib/intel64/libmkl_sequential.a \
#   ${MKLROOT}/lib/intel64/libmkl_core.a \
#   ${MKLROOT}/lib/intel64/libmkl_blacs_openmpi_lp64.a \
#   ${MKLROOT}/lib/intel64/libmkl_scalapack_lp64.a \
#   -Wl,--end-group -lpthread -lm"
# )
# # --- Configuration step: run configure in top-level source dir ---
# # This target ensures ./configure is run once before building any libraries
# add_custom_target(configure_lumen ALL
#   COMMAND ${CMAKE_COMMAND} -E echo "Running configure script in top-level directory"
#   COMMAND ${CMAKE_SOURCE_DIR}/configure
#           --includedir='${CMAKE_SOURCE_DIR}/lib/ydiago/Ydiago-0.4.0/src' 
#           --with-extlibs-path='/usr/lib/x86_64-linux-gnu' 
#           --enable-keep-extlibs 
#           --enable-time-profile=no 
#           --enable-hdf5-p2y-support 
#           --enable-iotk 
#           --enable-hdf5-p2y-support 
#           --with-scalapack-libs="${MKL_LINK}" 
#           --with-blacs-libs="${MKL_LINK}" 
#           --with-netcdf-libs='-L/usr/lib/x86_64-linux-gnu -lnetcdf' 
#           --with-netcdff-libs='-L/usr/lib/x86_64-linux-gnu -lnetcdff' 
#           --with-netcdf-include='/usr/include' 
#           --with-netcdff-include='/usr/include' 
#           --with-libxc-libdir='/usr/lib/x86_64-linux-gnu/' 
#           --with-libxc-includedir='/usr/include/' 
#           #CC=${CMAKE_C_COMPILER} 
#           #FC=${CMAKE_Fortran_COMPILER} #mpifort does not work, default (-DGFortran) does work. 
#   WORKING_DIRECTORY ${CMAKE_SOURCE_DIR}
#   COMMENT "Configuring Lumen external libraries"
# )

# --- Sub-libraries: use add_custom_target to call make in each subfolder ---
# Add other libraries here as needed

# External projects
include(${CMAKE_CURRENT_SOURCE_DIR}/Options.cmake)

if(WITH_BUILTIN_ELPA)
  include(${CMAKE_CURRENT_SOURCE_DIR}/External/ELPA.cmake)
endif()

if(WITH_BUILTIN_HDF5)
  include(${CMAKE_CURRENT_SOURCE_DIR}/External/HDF5.cmake)
endif()

if(WITH_BUILTIN_NETCDF)
  include(${CMAKE_SOURCE_DIR}/lib/External/NetCDF.cmake)
endif()

if(WITH_BUILTIN_LIBXC)
  include(${CMAKE_SOURCE_DIR}/lib/External/LibXC.cmake)
endif()
if(WITH_BUILTIN_LDIAGO)
  include(${CMAKE_SOURCE_DIR}/lib/External/Ldiago.cmake)
endif()

if(WITH_BUILTIN_IOTK)
  include(${CMAKE_CURRENT_SOURCE_DIR}/External/iotk.cmake)
  add_subdirectory(iotk)
endif()

# Internal libraries
if(WITH_QE_PSEUDO)
  add_subdirectory(${CMAKE_SOURCE_DIR}/lib/qe_pseudo)
endif()
 
#add_subdirectory(${CMAKE_SOURCE_DIR}/lib/slatec)
#add_subdirectory(${CMAKE_SOURCE_DIR}/lib/math77)
