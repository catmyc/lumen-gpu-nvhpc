include(ExternalProject)

ExternalProject_Add(netcdf
  PREFIX netcdf
  SOURCE_DIR ${CMAKE_SOURCE_DIR}/lib/netcdf
  CONFIGURE_COMMAND ./configure --prefix=<INSTALL_DIR> CC=${CMAKE_C_COMPILER} FC=${CMAKE_Fortran_COMPILER}
  BUILD_COMMAND make -j
  INSTALL_COMMAND make install
  BUILD_IN_SOURCE 1
)

ExternalProject_Get_Property(netcdf install_dir)
set(NETCDF_LIBRARY ${install_dir}/lib/libnetcdf.a PARENT_SCOPE)
set(NETCDF_INCLUDE_DIR ${install_dir}/include PARENT_SCOPE)

# Make them visible globally
set(NETCDF_LIBRARY ${NETCDF_LIBRARY} PARENT_SCOPE)
set(NETCDF_INCLUDE_DIR ${NETCDF_INCLUDE_DIR} PARENT_SCOPE)