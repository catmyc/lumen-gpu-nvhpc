include(ExternalProject)

ExternalProject_Add(fftw
  PREFIX fftw
  SOURCE_DIR ${CMAKE_SOURCE_DIR}/lib/fftw
  CONFIGURE_COMMAND ./configure --prefix=<INSTALL_DIR>
  BUILD_COMMAND make
  INSTALL_COMMAND make install
  BUILD_IN_SOURCE 1
)

ExternalProject_Get_Property(fftw install_dir)
set(FFTW_INCLUDE_DIR ${install_dir}/include)
set(FFTW_LIBRARY ${install_dir}/lib/libfftw3.a)

# Make them visible globally
set(FFTW_INCLUDE_DIR ${FFTW_INCLUDE_DIR} PARENT_SCOPE)
set(FFTW_LIBRARY ${FFTW_LIBRARY} PARENT_SCOPE)
