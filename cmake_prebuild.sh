#!/bin/bash

# CMake Pre-build Configuration Script
# This script sets up all necessary environment variables and CMake options
# for building the Lumen/Yambo project

# Set build directory
BUILD_DIR="build"

# Compiler settings
export CMAKE_Fortran_COMPILER=gfortran
export CMAKE_C_COMPILER=gcc
export CMAKE_CXX_COMPILER=g++

# Fortran preprocessor settings
export CMAKE_Fortran_PREPROCESSOR=${CMAKE_Fortran_COMPILER}
export CMAKE_Fortran_PREPROCESSOR_FLAGS="-E"

# Build type (Debug, Release, RelWithDebInfo, MinSizeRel)
CMAKE_BUILD_TYPE="Release"

# Feature flags
ENABLE_MPI=ON
ENABLE_OPENMP=ON
ENABLE_HDF5=ON
ENABLE_NETCDF=ON
ENABLE_LIBXC=ON
ENABLE_PAR_IO=ON
ENABLE_DOUBLE=OFF
WITH_FFTW=ON
WITH_FFTMORE=OFF
WITH_FFTQE=OFF

# Optional features (set to OFF if not needed)
ENABLE_GPU=OFF
ENABLE_CUDA=OFF
ENABLE_HIP=OFF
ENABLE_SLEPC=OFF
ENABLE_PETSC=OFF
ENABLE_ETSF_IO=OFF
WITH_SCALAPACK=OFF
WITH_QED=OFF
ENABLE_PGI=OFF
ENABLE_OPENACC=OFF
ENABLE_OPENMP_GPU=OFF
ENABLE_MKLGPU=OFF

# Create build directory if it doesn't exist
if [ ! -d "$BUILD_DIR" ]; then
    mkdir -p "$BUILD_DIR"
fi

# Clean build directory (uncomment if you want to start fresh)
# rm -rf ${BUILD_DIR}/*

#Defined according to variable names in Find*.cmake files.
# NETCDF_DIR=/opt/netcdf
# HDF5_DIR=/opt/hdf5
# MPI_DIR=/opt/mpi

# Run CMake with all options
cmake -B ${BUILD_DIR} \
    -DCMAKE_BUILD_TYPE=${CMAKE_BUILD_TYPE} \
    -DCMAKE_Fortran_COMPILER=${CMAKE_Fortran_COMPILER} \
    -DCMAKE_C_COMPILER=${CMAKE_C_COMPILER} \
    -DCMAKE_CXX_COMPILER=${CMAKE_CXX_COMPILER} \
    -DCMAKE_Fortran_PREPROCESSOR=${CMAKE_Fortran_PREPROCESSOR} \
    -DCMAKE_Fortran_PREPROCESSOR_FLAGS="${CMAKE_Fortran_PREPROCESSOR_FLAGS}" \
    # -DCMAKE_PREFIX_PATH="${NETCDF_DIR};${HDF5_DIR};${MPI_DIR}" \
    # -DNetCDF_DIR=${NETCDF_DIR} \
    # -DHDF5_ROOT=${HDF5_DIR} \
    # -DMPI_HOME=${MPI_DIR} \
    -DENABLE_MPI=${ENABLE_MPI} \
    -DENABLE_OPENMP=${ENABLE_OPENMP} \
    -DENABLE_HDF5=${ENABLE_HDF5} \
    -DENABLE_NETCDF=${ENABLE_NETCDF} \
    -DENABLE_LIBXC=${ENABLE_LIBXC} \
    -DENABLE_PAR_IO=${ENABLE_PAR_IO} \
    -DENABLE_DOUBLE=${ENABLE_DOUBLE} \
    -DWITH_FFTW=${WITH_FFTW} \
    -DWITH_FFTMORE=${WITH_FFTMORE} \    
    -DWITH_FFTQE=${WITH_FFTQE} \
    -DENABLE_GPU=${ENABLE_GPU} \
    -DENABLE_CUDA=${ENABLE_CUDA} \
    -DENABLE_HIP=${ENABLE_HIP} \
    -DENABLE_SLEPC=${ENABLE_SLEPC} \
    -DENABLE_PETSC=${ENABLE_PETSC} \
    -DENABLE_ETSF_IO=${ENABLE_ETSF_IO} \
    -DWITH_SCALAPACK=${WITH_SCALAPACK} \
    -DWITH_QED=${WITH_QED} \
    -DENABLE_PGI=${ENABLE_PGI} \
    -DENABLE_OPENACC=${ENABLE_OPENACC} \
    -DENABLE_OPENMP_GPU=${ENABLE_OPENMP_GPU} \
    -DENABLE_MKLGPU=${ENABLE_MKLGPU} \
    .

echo "CMake configuration completed. Build directory: ${BUILD_DIR}"
echo "To build the project, run: make -C ${BUILD_DIR}"