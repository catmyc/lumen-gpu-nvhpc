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
# All executables are configured by default: "make core", "make rt-project", ...
# (or "make <executable>") choose what to compile. tdberry and floquet are skipped
# in single precision, e2y when ETSF_IO is not found (see CMakeLists.txt)
option(BUILD_LUMEN         "Compile lumen.x" ON)
option(BUILD_LUMEN_PP      "Compile lumen_pp.x" ON)
option(BUILD_PW2LUMEN      "Compile pw2lumen.x" ON)
option(BUILD_ABINIT2LUMEN  "Compile abinit2lumen.x" ON)
option(BUILD_E2Y           "Compile e2y (needs ETSF_IO)" ON)
option(BUILD_C2Y           "Compile c2y (not available in the CMake build)" OFF)

option(BUILD_ELPH          "Compile elph.x" ON)
option(BUILD_ELPH_PP       "Compile elph_pp.x" ON)

option(BUILD_SCF           "Compile scf.x" ON)
option(BUILD_SCF_PP        "Compile scf_pp.x" ON)

option(BUILD_TDRHO         "Compile tdrho.x" ON)
option(BUILD_TDRHO_PP      "Compile tdrho_pp.x" ON)

option(BUILD_TDBERRY       "Compile tdberry.x (needs ENABLE_DOUBLE)" ON)
option(BUILD_TDBERRY_PP    "Compile tdberry_pp.x (needs ENABLE_DOUBLE)" ON)

option(BUILD_FLOQUET       "Compile floquet.x (needs ENABLE_DOUBLE)" ON)
option(BUILD_FLOQUET_PP    "Compile floquet_pp.x (needs ENABLE_DOUBLE)" ON)
