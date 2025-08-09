# How to Compile and Test the lumen Executable with CMake
This guide describes the steps to compile the `yambo`, `p2y`, `a2y`, and `c2y` executables using the CMake-based build system for Lumen.

✅ Step-by-Step Compilation Instructions
0️⃣ Prepare the Source Directory

##Before compiling:

```bash
./configure --enable-dp
```

This prepares the source tree and generates necessary header files. Always run it in a clean source tree, especially if switching from the old Make-based build.

## 1 Create and Enter the Build Directory
```bash
mkdir -p build
cd build
```
## 2 Configure the Project with CMake

A minimal example:

```bash
cmake -DCMAKE_Fortran_COMPILER=mpif90 -DCMAKE_C_COMPILER=mpicc -DQE_FFTW_VENDOR=Internal ../
```
You can add more options here to specify library paths and features (see below).

## 3 Compile
```bash
make -j8 VERBOSE=1
```
This builds all selected executables in parallel.

### Common CMake Options (Used in Step 2)
You can pass the following options to cmake to configure external libraries and features:

```bash
Copy
Edit
-DNETCDF_ROOT=/opt/netcdf
-DHDF5_ROOT=/opt/hdf5
-DIOTK_ROOT=/opt/iotk
-DFFTW_ROOT=/opt/fftw
-DLIBXC_ROOT=/opt/libxc
-DDEVXLIB_ROOT=$YAMBO_LIBS/no_gpu
-DBLAS_blas_LIBRARY=/usr/lib/libblas.a
-DLAPACK_lapack_LIBRARY=/usr/lib/liblapack.a
```
See `config/cmake/compile_cmake.sh_example` for a working full example.

### CMake Structure Overview
Main CMake file: `CMakeLists.txt` in the root folder.

It includes configuration files in `config/cmake/*`.cmake which help set up paths, flags, and dependencies.

Each executable (`yambo`, `ypp`, `a2y`, etc.) has its own folder and `CMakeLists.txt`.

Source directories like `src/bse/` also contain a `CMakeLists.txt` with file lists and extra build rules.

### Warnings & Best Practices
Always start from a clean source tree. Mixing Makefile and CMake builds may result in corrupted .mod or .a files.

Always use a new build/ directory when reconfiguring to avoid stale cache or conflicting binaries.

CMake needs proper handling of preprocessor flags. These are automatically managed based on the enabled options.

### Non-Standard and Internal Libraries
Some libraries are included directly in the source and are not auto-detected:

`math77, qe_pseudo, slatec` (always required)

`intla` (optional, previously called local, now used in special cases)

**Special Case: ldiago Library**
The ldiago library is external but usually recompiled by Yambo.

At present, CMake does not support compiling ldiago internally.

You must build it using autotools and link it manually:
```bash
export YAMBO_LIBS=/path/to/external/libs
cmake -DDEVXLIB_ROOT=$YAMBO_LIBS/no_gpu ...
```
The required file is:

```bash
$YAMBO_LIBS/no_gpu/lib/libydiago.a
```

Dependencies:

Required: ScaLAPACK + BLACS
Optional: ELPA

### Compilation Feature Options
Here are some of the CMake options you can toggle when configuring:

Option	Description	Default

```bash
-DWITH_DOUBLE_PRECISION=ON	Use double precision	ON
-DENABLE_YPP_RT=ON	Enable YPP real-time features	OFF
-DENABLE_YPP_NL=ON	Enable YPP nonlinear optics	OFF
-DENABLE_FFTW=ON	Use FFTW instead of internal FFT	ON
-DENABLE_FFTSG=ON	Use legacy FFTSG (alternative)	OFF
-DENABLE_SC=ON	Enable Sternheimer approach	OFF
-DENABLE_RT=ON	Enable real-time propagation	OFF
-DENABLE_CUDA=ON	Enable CUDA GPU support	OFF
-DENABLE_HIP=ON	Enable AMD HIP GPU support	OFF
```

### Need Help or Want to contribute?
Open an issue on the official GitLab or contact the maintainers. If you're transitioning from Makefile-based builds, expect minor differences in library handling and modularity.
