# NVIDIA GPU build with the NVIDIA HPC SDK: notes

Branch `gpu-nvhpc-fixes`, based on `develop` at `4a9a18f588` ("Fork Lumen 3.0.0"), December 2026.

Lumen was built with MPI, OpenMP and CUDA Fortran (single precision) using the NVIDIA HPC SDK, and
the test-suite was run on two NVIDIA GPUs. The branch contains the changes needed to build and the
bug fixes found with the tests. These notes give the build recipe, the fixes, the test results and
the open issues.

## Toolchain (as built and tested)

| Item | Version / choice |
|---|---|
| Compilers | NVIDIA HPC SDK 24.7: `nvfortran`, `nvc`, `nvc++` |
| MPI | HPC-X OpenMPI 4.1.7a1 bundled with the SDK (`mpif90`, `mpicc`, `mpicxx`) |
| CUDA | 12.5 bundled with the SDK (driver 555.42.06) |
| GPU code | CUDA Fortran + devicexlib; cuBLAS, cuFFT, cuSOLVER; compute capability 8.6 |
| GPUs tested | NVIDIA RTX A1000 (compute capability 8.6), GeForce RTX 4060 Ti (8.9) |
| CPU code | `-tp=x86-64-v4` (AVX-512: AMD Zen 4 and Intel Xeon), OpenMP |
| BLAS / LAPACK | `libblas` / `liblapack` of the SDK |
| Precision | single (the default); these GPUs run FP64 at 1/64 of the FP32 rate |

The executables report the build as `MPI+GPU+CUDA+CUDAF+OpenMP+SLK+SLEPC+HDF5_MPI_IO`.

## Building

Out-of-source build with `configure` and `make` (the CMake build was not tried). Below, `SRC` is
this repository, `BUILD` the build folder and `EXTLIBS` the folder where the external libraries are
installed. The `nvhpc/24.7` module of the SDK puts the compilers and the MPI wrappers in the `PATH`
and sets `NVHPC_ROOT` (`<sdk>/Linux_x86_64/24.7`).

### 1. One CUDA home

The SDK keeps the CUDA toolkit (`cuda/12.5`) and the CUDA math libraries (`math_libs/12.5`) in
separate trees; ELPA and the configure expect a single CUDA home with `include/` and `lib64/`. A
tree of symbolic links does it:

```bash
CUDA_HOME_MERGED=$EXTLIBS/cuda-12.5
mkdir -p $CUDA_HOME_MERGED/include $CUDA_HOME_MERGED/lib64
for d in bin nvvm; do ln -s $NVHPC_ROOT/cuda/12.5/$d $CUDA_HOME_MERGED/$d; done
for sub in include lib64; do
  for tree in $NVHPC_ROOT/cuda/12.5 $NVHPC_ROOT/math_libs/12.5; do
    for f in $tree/$sub/*; do
      [ -e $CUDA_HOME_MERGED/$sub/$(basename $f) ] || ln -s $f $CUDA_HOME_MERGED/$sub/
    done
  done
done
```

### 2. Configure

```bash
mkdir -p $BUILD && cd $BUILD
NVLIB=$NVHPC_ROOT/compilers/lib
$SRC/configure \
  FC=nvfortran F77=nvfortran CC=nvc CXX=nvc++ \
  MPIFC=mpif90 MPIF77=mpif90 MPICC=mpicc MPICXX=mpicxx \
  FCFLAGS="-O1 -gopt -Mnoframe -Mdalign -Mbackslash -cpp -c++libs -tp=x86-64-v4" \
  UFLAGS="-O0 -g -Mbackslash -cpp -tp=x86-64-v4" \
  CFLAGS="-O2 -tp=x86-64-v4" \
  --enable-open-mp \
  --enable-cuda-fortran --with-cuda-cc=86 --with-cuda-runtime=12.5 \
  --with-cuda-path=$CUDA_HOME_MERGED \
  --enable-par-linalg --with-elpa-libs=yes \
  --enable-slepc-linalg \
  --with-blas-libs="-L$NVLIB -lblas" --with-lapack-libs="-L$NVLIB -llapack" \
  --with-extlibs-path=$EXTLIBS
```

`--with-cuda-cc=86` generates code for compute capability 8.6, which also runs on 8.9; GPUs below
8.6 cannot run it.

### 3. Library versions

After every run of `configure`, in the build folder:

```bash
sed -i -e 's/^version_petsc=.*/version_petsc=3.22.2/' -e 's/^version_slepc=.*/version_slepc=3.22.2/' \
       -e 's/^version_elpa=.*/version_elpa=2026.02.002/' $BUILD/lib/archive/package.list
```

* PETSc and SLEPc 3.22.2 instead of 3.24.x: from 3.23 they need Fortran 2018 pointer
  initialisation in declarations, which nvfortran 24.7 does not support ("Fortran compiler does not
  support the F2018 standard allowing initializing pointers in the declaration"). Lumen supports
  both (`PETSC_VERSION_LT(3,23,0)` branches).
* ELPA 2026.02.002 instead of 2025.06.002: with 2025.06.002 the GPU coupling BSE diagonalization
  gave NaN spectra with 2 MPI ranks. 2026.02.002 is the version `LDIAGO_driver.F90` was adapted to
  in commit `bd207aceee`. Both versions have the bug of Known issue 1.

The source defaults in `lib/archive/package.list` are left unchanged, since other compilers can use
the newer versions.

### 4. Compile

```bash
cd $BUILD
make -j12 ext-libs int-libs   # external and internal libraries
# run the configure of step 2 again (and step 3): it finds the libraries just built, ELPA in particular
make -j12 all                 # executables, about 10 minutes
```

The library recipes create their `*.stamp` files even when a step fails: after a failed library
build, delete `$BUILD/lib/<lib>/*.stamp` (and the unpacked source folder) before trying again.

Download note: the GitLab archive URLs of Ldiago, devicexlib and libxc answered HTTP 429 (rate
limit) during this build. Tarballs made with `git clone --depth 1 --branch <tag>`, put in
`$BUILD/lib/archive/` under the expected names, work.

Libraries built (all by the Lumen build system):

| Library | Version | Notes |
|---|---|---|
| HDF5 | 1.14.6 | parallel (MPI-IO) |
| NetCDF-C / NetCDF-Fortran | 4.9.3 / 4.6.2 | on parallel HDF5 |
| libxc | 7.0.0 | |
| FFTW3 | 3.3.10 | CPU FFTs; the GPU FFTs use cuFFT |
| IOTK | y1.2.2 | |
| ScaLAPACK | 2.2.2 | |
| ELPA | 2026.02.002 | NVIDIA GPU kernels (sm_86), used through Ldiago for the BSE diagonalization |
| Ldiago | 0.5.1 | |
| PETSc / SLEPc | 3.22.2 / 3.22.2 | complex, single precision |
| devicexlib | 0.9.0 | CUDA Fortran |

Not enabled: ChASE, MAGMA, yambopy.

## Running

* Start the executables with `mpirun`, also for a single rank (`mpirun -np 1 lumen.x ...`).
  Started directly, the HPC-X OpenMPI of the SDK fails in `MPI_Init` or hangs.
* With OpenMP threads, use `mpirun --bind-to none` and `OMP_NUM_THREADS`: by default OpenMPI binds
  each rank to one core (for 2 ranks or fewer), which puts all the threads of a rank on that core.
* Select the GPU with `CUDA_VISIBLE_DEVICES`. Several ranks may share one GPU (the tests ran 2 ranks
  per GPU). The report shows `GPU support : yes (CUDA-Fortran)`, `GPU devices : yes` and
  `MPI tasks / GPU`.
* On nodes that also have a GPU below compute capability 8.6 (for example a T1000 display card,
  7.5), make sure only the supported GPU is visible. Slurm's `--gres` does this; with
  `CUDA_DEVICE_ORDER=PCI_BUS_ID` the visible index can point to the other card.
* The coupling BSE diagonalization (`BSEmod="coupling"`, `BSSmod="d"`) runs on the CPU when there
  is more than one MPI rank (Known issue 1); with one rank it runs on the GPU. The log then says
  `ELPA GPU coupling solver unreliable with more than one MPI task. Using the CPU version.`

## Changes in this branch

### Build recipes (`lib/*/Makefile.loc`)

1. `lib/elpa/Makefile.loc`:
   * `-Mnomain` is filtered out of the ELPA `FCFLAGS`. With it, ELPA's configure cannot link its test
     programs ("Could not compile an MPI Fortran program", `undefined reference to main`).
   * The `-Wl,...` words are dropped from the ELPA `LIBS`. libtool does not recognise nvfortran
     behind `mpif90` and passes them without the `-Wl,` prefix, so the link of the ELPA programs
     fails with `nvfortran-Error-Unknown switch: --enable-new-dtags`. The MPI wrapper adds these
     flags anyway.
2. `lib/petsc/Makefile.loc`: `CXX=$(cxx)` instead of `CXX=$(cc)`. The C compiler `nvc` cannot
   compile C++, and PETSc's configure failed.
3. `lib/petsc/Makefile.loc`, `lib/slepc/Makefile.loc`: the line `LIBPATH=... #-${gpu_support}`
   ended with a comment, so make kept the blank before it. PETSc was configured with
   `--prefix=".../single "` and the installation failed. The comment is on its own line now.

### Bug fixes in the sources

Found with the test-suite and `compute-sanitizer`. The first five are in the GPU (CUDA Fortran) code paths.

| File | Symptom | Cause and fix |
|---|---|---|
| `src/wf_and_fft/WF_symm_kpoint_g.F90` | `elph.x` crashed in `WF_phases` (`copyout Memcpy ... FAILED: 700 (an illegal memory access)`), hBN/EXCPH-qe `03_`/`23_excph_lifetimes(_tdip)` | The GPU branch copied `spin_sop_d(:,:,isymm)`, which is allocated on the device only for `n_spinor==2` (`build_spin_sop` returns before the GPU allocation otherwise). Now it is copied only for `n_spinor==2`, as in the CPU branch. |
| `src/wf_and_fft/WF_symm_kpoint_g.F90` | Symmetry analysis wrong and very slow: `lumen_pp.x` irreps gave every state `A_1`, also the degenerate `E` ones (LiF/GW-OPTICS `02_elec_irreps_ypp`), and `WF_phases` needed about an hour instead of 0.4 s on CPU. The same WF phases are used by `elph.x` for the excitons in the star of Q (`EXC_WF_symm_qpoint`) | The routine rotated the wave-functions on the device only, but its caller (`WF_phase_matrices`) takes the overlaps from the host copy, which stayed unrotated: phase matrices of the identity for every symmetry. Also, two host loops read and wrote device arrays one element at a time (one host-device transfer per element). Now the rotated bands are copied back to the host, the table of rotated G-vectors is built in a CUF kernel, and `ic_max` is found with the host copy of `wf_igk`. LiF `02_elec_irreps_ypp`: `WF_phases` takes 14 s and the irreps match the reference at all 5 k-points. |
| `src/wf_and_fft/WF_symm_kpoint_g_tmp.F90` | Performance only: `DIPOLE_overlaps` (overlap/covariant dipoles: `lumen.x` `nlresp` second harmonic and shift current, `tdberry.x`) slow, growing with k-points x G-vectors. LiF/GW-OPTICS `15_SHG` and `16_SC` spent 702 s each in it | The same element-by-element host loops as above; same change. The results were right: here the rotated wave-functions stay on the device, where the overlaps are computed. Now 9 s. |
| `tdberry/collisions_nl/OSCLL_eval.F90` | `tdberry.x` with `NLCorrelation="LSEX"`/`"LHF"`: random results, different at every run (hBN/NL `15_linear_lsex_coll`: carriers 1e-3 ... 1 at the first steps instead of 1e-13) | `scatter_Bamp_gpu` fills only the device copy of `rhotw`, and the oscillators were built from the uninitialised host copy. Now `rhotw` is copied from device to host after the call. |
| `src/bse/LDIAGO_driver.F90` | Coupling BSE diagonalization wrong with more than one MPI rank: hBN/GW-OPTICS `04_BSE_CPL`, `05_BSE_cpl`, hBN/NL `10_bse`, `10_tdhf` (eps off by 0.7 % with 2 ranks and 11 % with 4, NaN with ELPA 2025.06.002) | ELPA bug, see Known issue 1. The coupling solver (`BSE_Solver_Elpa`) runs on CPU when there is more than one MPI task; with one task it stays on GPU. `gpu_str` is also reset at every call: it keeps its value between calls (initialised in the declaration), so a CPU call after a GPU one still asked ELPA for the GPU. |
| `scf_pp/sc/SC_electrons_driver.F90` | `scf_pp.x -s b` (and the other SC plots) segfault in `WF_load` | The band and k ranges `NB`, `NK` were passed to `WF_load` without being set. Now they are set as in `lumen_pp/electrons/electrons_driver.F90`. |

## Tests

The test-suite (lumen-tests, branch `develop`, databases from lumen-code.org) was run with the Perl
driver in precompiled mode. Each run used 2 MPI ranks x 2 OpenMP threads, both ranks on one GPU
(RTX A1000 or RTX 4060 Ti):

```bash
cd lumen-tests
./perltest_lumen.pl -compdir $BUILD -skip_yambopy -no_net -keys all \
    -mpirun "mpirun --bind-to none" -np 2 -nt 2 -tests "hBN/GW-OPTICS all;"   # -def_par: one layout
```

Every test compares output columns with the reference files within the suite's tolerances. "All"
layouts: each input is run with every MPI parallel layout the driver generates (about 10). "1"
layout: `-def_par`. The sets with a single result ran with the first executables (ELPA
2025.06.002, without the source fixes), and the fixes change only the code paths listed above. The
sets that use those paths were run again with the fixed executables.

| Executables | Test set | Layouts | Result |
|---|---|---|---|
| pw2lumen.x | He/Pw2Lumen | 1 | 2 passed |
| lumen.x, lumen_pp.x | hBN/GW-OPTICS | all | 354 passed, 20 failed (`04_BSE_CPL`, `05_BSE_cpl`: coupling BSE); with the `LDIAGO_driver` fix these inputs: 30 passed |
| lumen.x, lumen_pp.x | Si_bulk/GW-OPTICS | all | 270 passed |
| lumen.x, lumen_pp.x | LiF/GW-OPTICS | 1 | final executables: 26 passed, 1 failed (`13_exc_irreps_ypp`, Known issue 4), 2 skipped (ChASE not built) |
| tdrho.x, tdrho_pp.x | Si_bulk/RT, AlAs/RT, hBN/RT | all | 188, 104 and 379 passed |
| tdberry.x, tdberry_pp.x | hBN/NL/small | 1 | final executables: 51 passed. Before the fixes: 47 passed, 4 failed (`10_bse`, `10_tdhf`: coupling BSE; `15_linear_lsex_coll`, `16_linear_lhf_coll`: `OSCLL_eval`) |
| floquet.x | AlAs/FL, hBN/FL | 1 | 1 + 2 passed |
| scf.x | hBN/SC, Si_bulk/SC | 1 | 21 + 18 passed |
| elph.x, elph_pp.x | Al_bulk/ELPH | 1 | 2 passed |
| elph.x, elph_pp.x | hBN/EXCPH-qe | 1 | with the `WF_symm_kpoint_g` fixes: 21 passed. Before: 15 passed, 4 failed (crash) |

Checks outside the test-suite:

* **abinit2lumen.x** (no Abinit-interface set in the downloaded suite): the LiF inputs of the suite
  (`LiF/GW-OPTICS/DFT_abi`) were run with Abinit 10.6.5 and converted with `abinit2lumen.x`. The
  set-up matches the suite's Abinit reference exactly (gap 8.918865 eV, Fermi level -2.238253 eV),
  and the IP and RPA (local fields) spectra of `07_RPA_no_LF` and `08_RPA_LF` agree with the Quantum
  ESPRESSO reference within 0.1 %. Remarks on the suite: `REFERENCE_abi` comes from Yambo 5.3.0 and
  differs from the Quantum ESPRESSO reference by 2-17 %; `DFT_abi/02_nscf` sets `prtkbff` twice,
  which Abinit 10.6 rejects; `DFT_abi/output` comes from older `.psp` pseudopotentials.
* **floquet_pp.x, scf_pp.x** (no ypp inputs in the FL and SC sets): the hBN band interpolation is
  identical to that of `lumen_pp.x`, and the DOS from `floquet_pp.x` is identical too.
* **Coupling BSE** (hBN `04_BSE_CPL` input, eps compared with the reference): with 1, 2 and 4 MPI
  ranks within 0.04 % (before the `LDIAGO_driver` fix: 0.01 %, 0.67 % and 11 %).

## Known issues

1. **ELPA GPU one-stage skew-symmetric solver** (ELPA 2025.06.002 and 2026.02.002, single
   precision): with more than one MPI task the eigenvectors are wrong for some sizes. ELPA's own test
   reproduces it. Build `test/Fortran/test_skewsymmetric.F90` with `elpa_solver_1stage` instead of
   `elpa_solver_2stage` (line 377) for NVIDIA GPU, single precision; then
   `mpirun -np 2 ./validate 250 250 16` gives "Error Residual (complex arithmetic)" of about 5,
   against 1e-5 with one task, on CPU, or with the two-stage solver. It is also wrong for n=255
   and 256 with block 16, and fine for n=96, 100 and 400. The Hermitian one-stage GPU solver (used for
   the TDA BSE) is not affected. `test/Fortran/test.F90`, complex single precision with random
   matrices, gives residuals of 1-5e-4 and orthogonality errors of about 1e-6 with 1 and 2 tasks
   (n = 250-512), like the CPU solver. Worked around in `LDIAGO_driver.F90`, so large coupling BSE
   matrices with several ranks are slower; `BSSmod="s"` (SLEPc) is an alternative. Worth reporting
   to the ELPA developers.
2. `ELPA_API_VERSION` is not defined when Lumen's Fortran sources are compiled. ELPA defines it in
   `elpa/elpa_version.h`, which they do not include, so `#if ELPA_API_VERSION < 20260202`
   (`LDIAGO_driver.F90`) and `#if !defined _GPU || (ELPA_API_VERSION >= 20260202)`
   (`K_diago_driver.F90`) take the old-version branch. On GPU, ELPA solver 1 is used also for the
   TDA problem, where 2026.02.002 would allow solver 2. Performance only.
3. `scf_pp.x -v` (SC mean potential plot) does not work. `v2plot` is allocated both in
   `SC_electrons_driver.F90` and in `SC_mean_potential.F90` ("array already allocated"). Without
   that error the output is NaN and the run ends with heap corruption at `YAMBO_FREE(V_mean)` in
   `SC_mean_potential.F90`. Not fixed.
4. LiF/GW-OPTICS `13_exc_irreps_ypp` (exciton irreps) fails at one point. Two multiplets 0.2 meV
   apart, E_u (2 states, 13.77861 eV) and T_2u (3 states, 13.77882 eV), form one 5-fold group
   `E_u;T_2u` in the reference. Here the group is split 3+2 and both parts are reported as "partial
   space"; the other 14 groups are identical. `lumen_pp.x` splits a group where the summed
   representation-matrix elements between two excitons are below 10 classes x `Symm_thresh`
   (0.0075) = 0.075. The E_u-T_2u values here are 0.06-0.12: single-precision noise at the threshold
   (degenerate triplets of the same run are split by up to 0.3 meV). The result is the same with 1
   and 2 MPI ranks, and the BSE solver used here passes ELPA's tests (issue 1). This looks like a
   numerically fragile test rather than a GPU error.
5. The symmetry routines fixed above still issue a few small GPU operations per band and symmetry:
   `WF_phases` of the LiF irreps test takes 14 s on GPU, against 0.4 s in the CPU reference. This is
   fine at these sizes.
6. Not tested: ChASE (not built), the yambopy inputs, and the QED/PL/MAGNETIC projects (no data in
   the downloaded suite). Also not tested: the CMake build, and the OpenACC or OpenMP-offload GPU
   builds. The CUF kernels added in `WF_symm_kpoint_g(_tmp).F90` have only the CUDA Fortran
   directive, so in those builds the loops stay on the host as before.

## Test-suite tips

* The test string needs a `;` (or a `0`): otherwise the driver takes it as a single folder path,
  and `-tests "He/Pw2Lumen all"` selects nothing. Write `-tests "He/Pw2Lumen all;"`.
* `-keys all`: without it, only the folders without a project marker (P2L, RT, NL, FL, SC, ELPH,
  ...) are run. `-host <name>` uses the `ROBOTS/<name>` configuration; otherwise the driver looks for
  `ROBOTS/<hostname>`.
* Each run takes a robot slot: a `ROBOT_Nr_<n>` lock file and a copy of the executables
  (0.44 GB here) in `bin-precompiled-R<n>-<branch>`. Both stay after the run; delete them by hand.
* Do not clean with the driver's `-c` option: it deletes every untracked file of the suite,
  including the downloaded databases.
* The driver compiles `scripts/find_the_diff/find_the_diff_R<n>` the first time slot n is used.
  Drivers started at the same moment in one folder can collide there ("Missing find_the_diff_R4
  executable"). Start them some seconds apart, or copy an existing `find_the_diff_R<m>` to the
  missing name.
