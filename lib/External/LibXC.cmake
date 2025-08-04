include(ExternalProject)

ExternalProject_Add(libxc
  PREFIX libxc
  SOURCE_DIR ${CMAKE_SOURCE_DIR}/lib/libxc
  CONFIGURE_COMMAND ./configure --prefix=<INSTALL_DIR> CC=${CMAKE_C_COMPILER} FC=${CMAKE_Fortran_COMPILER}
  BUILD_COMMAND make -j
  INSTALL_COMMAND make install
  BUILD_IN_SOURCE 1
)

ExternalProject_Get_Property(libxc install_dir)
set(LIBXC_LIBRARY ${install_dir}/lib/libxc.a PARENT_SCOPE)
set(LIBXC_INCLUDE_DIR ${install_dir}/include PARENT_SCOPE)

# Make them visible globally
set(LIBXC_LIBRARY ${LIBXC_LIBRARY} PARENT_SCOPE)
set(LIBXC_INCLUDE_DIR ${LIBXC_INCLUDE_DIR} PARENT_SCOPE)