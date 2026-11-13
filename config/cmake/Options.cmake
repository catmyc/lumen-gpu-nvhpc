# ====== Libraries Options ==========
option(WITH_IOTK         "Enable IOTK support" ON)
option(WITH_SLEPC        "Enable SLEPc support" OFF)
option(WITH_PETSC        "Enable SLEPc support" OFF)
option(WITH_LIBXC        "Enable LibXC support" ON)
option(WITH_NETCDF       "Enable NETCDF support" ON)
option(WITH_DEVXLIB      "Enable DEVXLIB support" ON)
option(WITH_ETSF_IO      "Enable ETSF_IO support" OFF)
option(WITH_SCALAPACK    "Enable SCALAPACK support" OFF)
option(WITH_FFTQE        "Enable FFTQE backend for FFTs" OFF)
option(WITH_FFTSG        "Enable FFTSG backend for FFTs" OFF)
option(WITH_FFTW         "Enable FFTW backend for FFTs" ON)   # default to FFTW if nothing else
option(WITH_FFTMORE      "Enable FFTW backend for FFTs" OFF)  # default to FFTW if nothing else
option(WITH_HDF5         "Enable HDF5" ON)  
option(WITH_MKL          "Link with Intel MKL" ON)
option(WITH_SYSTEM_LIBS  "Link with system-level libraries (m, pthread, curl...)" ON)

# ========= Compilation options ========== 
option(ENABLE_MPI    "Enable MPI support" ON)
option(ENABLE_OPENMP "Enable _OPENMP" ON)
option(ENABLE_PAR_IO "Enable PAR_IO support" ON)
#option(ENABLE_FFTW   "Enable _FFTW"   ON)
#option(ENABLE_FFTSG  "Enable _FFTSG"  OFF)
option(ENABLE_DOUBLE "Enable _DOUBLE (double precision compilation)" OFF)

# ========= GPU compilation options ==========
option(ENABLE_GPU    "Enable GPU support" OFF)
option(ENABLE_CUDA   "Enable _CUDA"   OFF)
option(ENABLE_PGI     "Enable PGI compiler specific code" OFF)
option(ENABLE_OPENACC "Enable OpenACC GPU support" OFF)
option(ENABLE_OPENMP_GPU "Enable OpenMP GPU support" OFF)
option(ENABLE_MKLGPU  "Enable MKL GPU support" OFF)
option(ENABLE_HIP    "Enable _HIP"    OFF)


# ========= Executables Options ========== 
option(BUILD_YAMBO     "COMPILE YAMBO" ON)
option(BUILD_YPP       "COMPILE YPP" OFF)
option(BUILD_P2Y       "COMPILE P2Y" OFF)
option(BUILD_A2Y       "COMPILE A2Y" OFF)
option(BUILD_C2Y       "COMPILE C2Y" OFF)
option(BUILD_E2Y       "COMPILE E2Y" OFF)

option(BUILD_YAMBO_PH  "COMPILE YAMBO_PH" OFF)
option(BUILD_YPP_PH    "COMPILE YPP_PH" OFF)

option(BUILD_YAMBO_SC  "COMPILE YAMBO_SC" OFF)
option(BUILD_YPP_SC    "COMPILE YPP_SC" OFF)

option(BUILD_YAMBO_RT  "COMPILE YAMBO_RT" OFF)
option(BUILD_YPP_RT    "COMPILE YPP_RT" OFF)

option(BUILD_YAMBO_NL  "COMPILE YAMBO_NL" OFF)
option(BUILD_YPP_NL    "COMPILE YPP_NL" OFF)

option(BUILD_YAMBO_FL  "COMPILE YAMBO_FL" OFF)
option(BUILD_YPP_FL    "COMPILE YPP_FL" OFF)

# Automatically construct EXECUTABLE_TARGETS based on enabled components
set(EXECUTABLE_TARGETS "")

if(BUILD_YAMBO)
  list(APPEND EXECUTABLE_TARGETS lumen.x)
endif()
if(BUILD_YPP)
  list(APPEND EXECUTABLE_TARGETS lumen_pp.x)
endif()

if(BUILD_P2Y)
  list(APPEND EXECUTABLE_TARGETS pw2lumen.x)
endif()
if(BUILD_A2Y)
  list(APPEND EXECUTABLE_TARGETS abinit2lumen.x)
endif()
if(BUILD_C2Y)
  list(APPEND EXECUTABLE_TARGETS c2y)
endif()
if(BUILD_E2Y)
  list(APPEND EXECUTABLE_TARGETS e2y)
endif()

if(BUILD_YAMBO_PH)
  list(APPEND EXECUTABLE_TARGETS elph.x)
endif()
if(BUILD_YPP_PH)
  list(APPEND EXECUTABLE_TARGETS elph_pp.x)
endif()

if(BUILD_YAMBO_SC)
  list(APPEND EXECUTABLE_TARGETS scf.x)
endif()
if(BUILD_YPP_SC)
  list(APPEND EXECUTABLE_TARGETS scf_pp.x)
endif()

if(BUILD_YAMBO_RT)
  list(APPEND EXECUTABLE_TARGETS tdrho.x)
endif()
if(BUILD_YPP_RT)
  list(APPEND EXECUTABLE_TARGETS tdrho_pp.x)
endif()

if(BUILD_YAMBO_NL)
  list(APPEND EXECUTABLE_TARGETS tdberry.x)
endif()
if(BUILD_YPP_NL)
  list(APPEND EXECUTABLE_TARGETS tdberry_pp.x)
endif()

if(BUILD_YAMBO_FL)
  list(APPEND EXECUTABLE_TARGETS floquet.x)
endif()
if(BUILD_YPP_FL)
  list(APPEND EXECUTABLE_TARGETS floquet_pp.x)
endif()

# Export it as a cached string for visibility
set(EXECUTABLE_TARGETS "${EXECUTABLE_TARGETS}" CACHE STRING "Executable targets to link optional deps to")

