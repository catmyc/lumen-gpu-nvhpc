# ====== Libraries Options ==========
option(WITH_IOTK         "Enable IOTK support" ON)
option(WITH_SLEPC        "Enable SLEPc support" OFF)
option(WITH_PETSC        "Enable SLEPc support" OFF)
option(WITH_LIBXC        "Enable LibXC support" ON)
option(WITH_NETCDF       "Enable NETCDF support" ON)
option(WITH_DEVXLIB      "Enable DEVXLIB support" ON)
option(WITH_ETSF_IO      "Enable ETSF_IO support" OFF)
option(WITH_FFTQE        "Enable FFTQE backend for FFTs" OFF)
option(WITH_FFTSG        "Enable FFTSG backend for FFTs" OFF)
option(WITH_FFTW         "Enable FFTW backend for FFTs" ON)  # default to FFTW if nothing else
option(WITH_FFTMORE         "Enable FFTW backend for FFTs" OFF)  # default to FFTW if nothing else
option(WITH_HDF5         "Enable HDF5" ON)  
option(WITH_MKL          "Link with Intel MKL" ON)
option(WITH_SYSTEM_LIBS  "Link with system-level libraries (m, pthread, curl...)" ON)


# ========= Executables Options ========== 
option(BUILD_YAMBO       "COMPILE YAMBO" ON)
option(BUILD_YPP       "COMPILE YPP" OFF)
option(BUILD_P2Y       "COMPILE P2Y" OFF)
option(BUILD_A2Y       "COMPILE A2Y" OFF)
option(BUILD_C2Y       "COMPILE C2Y" OFF)

# Automatically construct EXECUTABLE_TARGETS based on enabled components
set(EXECUTABLE_TARGETS "")

if(BUILD_YAMBO)
  list(APPEND EXECUTABLE_TARGETS yambo)
endif()
if(BUILD_P2Y)
  list(APPEND EXECUTABLE_TARGETS p2y)
endif()
if(BUILD_A2Y)
  list(APPEND EXECUTABLE_TARGETS a2y)
endif()
if(BUILD_C2Y)
  list(APPEND EXECUTABLE_TARGETS c2y)
endif()
if(BUILD_YPP)
  list(APPEND EXECUTABLE_TARGETS ypp)
endif()

# Export it as a cached string for visibility
set(EXECUTABLE_TARGETS "${EXECUTABLE_TARGETS}" CACHE STRING "Executable targets to link optional deps to")


# ========= Compilation options ========== 
option(ENABLE_MPI    "Enable MPI support" OFF)
option(ENABLE_OPENMP "Enable _OPENMP" OFF)
option(ENABLE_PAR_IO "Enable PAR_IO support" OFF)
option(ENABLE_GPU    "Enable GPU support" OFF)
#option(ENABLE_FFTW   "Enable _FFTW"   ON)
#option(ENABLE_FFTSG  "Enable _FFTSG"  OFF)
option(ENABLE_CUDA   "Enable _CUDA"   OFF)
option(ENABLE_HIP    "Enable _HIP"    OFF)
option(ENABLE_DOUBLE "Enable _DOUBLE (double precision compilation)" OFF)

# ========= Additional conditional compilation options ==========
option(WITH_SCALAPACK "Enable SCALAPACK support" OFF)
option(WITH_QED       "Enable QED support" OFF)
option(ENABLE_PGI     "Enable PGI compiler specific code" OFF)
option(ENABLE_OPENACC "Enable OpenACC GPU support" OFF)
option(ENABLE_OPENMP_GPU "Enable OpenMP GPU support" OFF)
option(ENABLE_MKLGPU  "Enable MKL GPU support" OFF)

# ========= Projects Options ========== 
option(Y_RT      "Enable RT support" ON)
option(Y_ELPH      "Enable ELPH support" OFF)
option(Y_NL      "Enable NL support" OFF)
option(ENABLE_SC     "Enable _SC"     OFF)
option(ENABLE_RT     "Enable _RT"     OFF)
option(ENABLE_YPP_RT "Enable _YPP_RT" OFF)
option(ENABLE_YPP_NL "Enable _YPP_NL" OFF)


if(ENABLE_YPP_RT)
  add_definitions(-D_YPP_RT)
endif()
if(ENABLE_YPP_NL)
  add_definitions(-D_YPP_NL)
endif()
if(ENABLE_SC)
  add_definitions(-D_SC)
endif()
if(ENABLE_RT)
  add_definitions(-D_RT)
endif()
