---
title: Database I/O Reference — Dipoles
---

# Database I/O Reference: Dipoles

How to read and access the dipole database (`ndb.dipoles`) in lumen/yambo.

**Key source files:**

| File | Role |
|------|------|
| `src/io_serial/io_DIPOLES.F` | Serial database read/write |
| `src/io_parallel/io_DIPOLES.F` | Parallel database read/write |
| `src/io/variables_DIPOLES.F` | Header variable definitions |
| `src/allocations/DIPOLE_ALLOC_global.F` | Global allocation dispatcher |
| `src/allocations/DIPOLE_ALLOC_elemental.F` | Per-array allocation |
| `src/dipoles/DIPOLE_rotate.F` | Symmetry rotation for BZ access |
| `src/dipoles/DIPOLE_IO.F` | High-level read/write orchestration |
| `src/modules/mod_DIPOLES.F` | `DIPOLE_t` type and module arrays |

---

## 1. io_control Primer

All database reads go through `io_control` + the database-specific function.
The full io_control reference is in `IO_Quick_Reference.md`; here is the subset
relevant for dipole reading.

```fortran
use IO_m,   ONLY: OP_RD, OP_RD_CL, RD, RD_CL, &
                  DUMP, VERIFY, REP, NONE, manage_action, &
                  OP_IF_START_RD_CL_IF_END
use IO_int, ONLY: io_control
```

| Parameter | Values | Meaning |
|-----------|--------|---------|
| `ACTION`  | `OP_RD_CL` | Open + read + close (single shot) |
|           | `OP_IF_START_RD_CL_IF_END` | Open on first iter, close on last |
|           | `RD` | Read section (file already open) |
|           | `RD_CL` | Read section + close |
| `SEC`     | `(/1/)` | Header section |
|           | `(/1+i_fragment/)` | Data section for k-point/spin fragment |
| `COM`     | `REP` / `NONE` | Print messages or silent |
| `MODE`    | `DUMP` / `VERIFY` | Full read or structure check only |
| `ID`      | integer | File handle |

---

## 2. Function Signature

```fortran
integer function io_DIPOLES(Dip, ID)
  type(DIPOLE_t) :: Dip     ! dipole metadata (band ranges, computed flags, etc.)
  integer        :: ID       ! file handle from io_control
```

Database file: `ndb.dipoles`

---

## 3. Section Layout

| Section | Contents |
|---------|----------|
| `SEC=1` | **Header**: band ranges, energy windows, approach, computed dipole types |
| `SEC=1+i_fragment` | **Data for one (k-point, spin) fragment** |

Fragment indexing:
```fortran
i_fragment = ik + (i_sp_pol - 1) * nXkibz
```
where `ik = 1..nXkibz` (IBZ k-points) and `i_sp_pol = 1..n_sp_pol`.

Total data sections: `nXkibz * n_sp_pol`.

---

## 4. Header Variables (from `variables_DIPOLES`)

**Source:** `src/io/variables_DIPOLES.F`

| NetCDF variable | Fortran target | Description |
|-----------------|----------------|-------------|
| `DIP band range` | `Dip%ib(2)`, `Dip%ib_lim(2)` | Active band range and limits |
| `DIP band range limits` | `Dip%db_ib(2)`, `Dip%db_ib_lim(2)` | Full database band range |
| `DIP e/h energy range` | `Dip%ehe(2)` | Electron/hole energy window (eV) |
| `RL vectors in the sum` | `Dip%ng` | Number of G-vectors |
| `[r,Vnl] included` | `Dip%Vnl_included` | Non-local commutator included? |
| `Bands ordered` | `Dip%bands_ordered` | Band ordering flag |
| `Direct v evaluation` | `Dip%force_v_g_space` | Force velocity in G-space? |
| `Approach used` | `Dip%approach` | Computation method string |
| `Dipoles computed` | `Dip%computed` | Types computed: `"P V iR M_spin ..."` |
| `Wavefunctions` | XC functional string | WF exchange-correlation |

---

## 5. Data per Fragment

For each (k-point, spin) fragment, the following NetCDF variables are read
(depending on what was computed):

| NetCDF variable | Module array | Condition |
|-----------------|-------------|-----------|
| `DIP_iR_k_XXXX_spin_X` | `DIP_iR` | Always (position dipoles) |
| `DIP_P_k_XXXX_spin_X` | `DIP_P` | Always (momentum dipoles) |
| `DIP_v_k_XXXX_spin_X` | `DIP_v` | Always (velocity dipoles) |
| `DIP_spin_k_XXXX_spin_X` | `DIP_spin` | If `M_spin` computed |
| `DIP_orbital_RT_k_XXXX_spin_X` | `DIP_orbital(:,...,1)` | If `M_orbRT` computed |
| `DIP_orbital_CD_k_XXXX_spin_X` | `DIP_orbital(:,...,1)` | If `M_orbCD` computed |
| `DIP_itinerant_k_XXXX_spin_X` | `DIP_orbital(:,...,2)` | If `M_it` computed |
| `DIP_P_spinor_k_XXXX` | `DIP_P_spinor` | If `P_spinor` computed (_RT only) |
| `P_square_k_XXXX_spin_X` | `P_square` | If `P2` computed |

---

## 6. DIPOLE_t Band Bounds

The `DIPOLE_t` type defines four band indices that control array allocation:

```fortran
type DIPOLE_t
  integer :: ib(2)        ! [1] = lowest band,    [2] = highest band
  integer :: ib_lim(2)    ! [1] = top valence,    [2] = bottom conduction
  integer :: db_ib(2)     ! database band range
  integer :: db_ib_lim(2) ! database band limits
  ...
end type
```

| Field | Meaning | Example (58-band system, 52 valence) |
|-------|---------|--------------------------------------|
| `Dip%ib(1)` | Lowest valence band | 1 |
| `Dip%ib(2)` | Highest conduction band | 58 |
| `Dip%ib_lim(1)` | Top valence band (VBM) | 52 |
| `Dip%ib_lim(2)` | Bottom conduction band (CBM) | 53 |

These define which transitions are stored: valence bands `ib(1):ib_lim(1)`,
conduction bands `ib_lim(2):ib(2)`.

---

## 7. Dipole Array Allocation

**Source:** `src/allocations/DIPOLE_ALLOC_global.F`, `src/allocations/DIPOLE_ALLOC_elemental.F`

The global allocator calls:
```fortran
call DIPOLE_ALLOC_elemental('DIP_v', (/3, D%ib_lim(2), D%ib(2), D%ib(1), D%ib_lim(1), NK/))
```

Which expands to:
```fortran
YAMBO_ALLOC(DIP_v, (3, D%ib_lim(2):D%ib(2), D%ib(1):D%ib_lim(1), NK, n_sp_pol))
```

### 7.1 DIP_v Memory Layout

```
DIP_v( 1:3,  ib_lim(2):ib(2),  ib(1):ib_lim(1),  1:NK_ibz,  1:n_sp_pol )
        ↑          ↑                   ↑               ↑           ↑
    Cartesian   conduction          valence          k-points     spin
     x,y,z     (CBM:top_c)       (bot_v:VBM)        (IBZ)
```

With the example bounds above:
```
DIP_v(1:3, 53:58, 1:52, 1:NK_ibz, 1:n_sp_pol)
```

### 7.2 Convention

```
DIP_v(a, ic, iv, ik, i_sp) = < iv, k | v_a | ic, k >
```

- `a`: Cartesian direction (1=x, 2=y, 3=z)
- `ic`: Conduction band index (absolute, `ib_lim(2):ib(2)`)
- `iv`: Valence band index (absolute, `ib(1):ib_lim(1)`)
- `ik`: IBZ k-point index
- `i_sp`: Spin polarization

**Band indices are absolute.** No offset needed.

### 7.3 All Dipole Arrays

| Array | Shape | Type | Condition |
|-------|-------|------|-----------|
| `DIP_iR` | `(3, ic, iv, NK, n_sp_pol)` | complex | Always |
| `DIP_P` | `(3, ic, iv, NK, n_sp_pol)` | complex | Always |
| `DIP_v` | `(3, ic, iv, NK, n_sp_pol)` | complex | Always |
| `DIP_spin` | `(3, ic, iv, NK, n_sp_pol, 3)` | complex | `M_spin` |
| `DIP_orbital` | `(3, ic, iv, NK, n_sp_pol, 1 or 2)` | complex | `M_orbRT`/`M_orbCD`/`M_it` |
| `DIP_P_spinor` | `(3, n_spinor, n_spinor, ic, iv, NK)` | complex | `P_spinor` (_RT) |
| `P_square` | `(ic, iv, NK, n_sp_pol)` | complex | `P2` |

All `ic` and `iv` ranges use the same absolute bounds from `DIPOLE_t`.

---

## 8. Accessing Dipoles — DIPOLE_rotate

**Source:** `src/dipoles/DIPOLE_rotate.F`

Dipole arrays are stored on the **IBZ** with one symmetry representative per k-star.
To get the dipole at an arbitrary BZ k-point, use `DIPOLE_rotate`:

```fortran
subroutine DIPOLE_rotate(ic, iv, ik_bz, i_sp_pol, what, kpt, dipole)
  integer,       intent(in)  :: ic        ! conduction band (absolute index)
  integer,       intent(in)  :: iv        ! valence band (absolute index)
  integer,       intent(in)  :: ik_bz     ! k-point in FULL BZ
  integer,       intent(in)  :: i_sp_pol  ! spin polarization
  character(*),  intent(in)  :: what      ! 'DIP_v', 'DIP_P', 'DIP_iR', 'DIP_S', 'DIP_L'
  type(bz_samp), intent(in)  :: kpt       ! k-point grid structure
  complex(SP),   intent(out) :: dipole(3) ! rotated dipole (3 Cartesian components)
```

### 8.1 What It Does Internally

```fortran
! 1. Map BZ → IBZ
ik = kpt%sstar(ik_bz, 1)          ! IBZ k-point
is = kpt%sstar(ik_bz, 2)          ! symmetry operation index

! 2. Map IBZ → memory slot (for parallel distribution)
ik_mem = PAR_K_scheme%ibz_index(ik)

! 3. Get symmetry rotation matrix
tmp_sop = dl_sop(:,:,is)

! 4. Load unrotated dipole from IBZ storage
DIP_in = DIP_v(:, ic, iv, ik_mem, i_sp_pol)

! 5. Apply point-group rotation
dipole = matmul(tmp_sop, DIP_in)

! 6. Apply time-reversal conjugation if needed
if (S_contains_TR(is)) dipole = conjg(dipole)
```

### 8.2 Special Cases

- **Spin dipoles (`DIP_S`)**: Pseudo-vector treatment. Multiplied by determinant of
  rotation matrix; sign-reversed under time reversal.
- **Orbital dipoles (`DIP_L`)**: Same pseudo-vector treatment as spin.
- **Velocity/momentum/position (`DIP_v`, `DIP_P`, `DIP_iR`)**: Regular vector rotation
  + time-reversal conjugation.

### 8.3 Usage Example

```fortran
complex(SP) :: dip_cv(3)

! Get <iv|v_a|ic> at BZ k-point, with symmetry rotation applied
call DIPOLE_rotate(ic, iv, ik_bz, 1, 'DIP_v', k, dip_cv)
! dip_cv(a) = <iv, k_bz | v_a | ic, k_bz>

! For absorption (need <c|v|v>):
absorption_dipole = conjg(dip_cv)
```

---

## 9. Reading Pattern — DIPOLE_IO

**Source:** `src/dipoles/DIPOLE_IO.F`

Dipoles are typically loaded once at initialization. The reading sequence is:

### 9.1 Header Verification

```fortran
call io_control(ACTION=OP_RD_CL, COM=REP, SEC=(/1/), MODE=VERIFY, ID=ID)
io_err = io_DIPOLES(Dip, ID)
```

### 9.2 Fragment Loop (all k-points and spins)

```fortran
IO_ACTION = OP_IF_START_RD_CL_IF_END

do i_sp_pol = 1, n_sp_pol
  do ik = 1, Xk%nibz
    i_fragment = ik + (i_sp_pol - 1) * Xk%nibz

    if (.not. PAR_K_scheme%IND_ibz%element_1D(ik)) cycle   ! parallel skip

    IO_ACT_NOW = manage_action(IO_ACTION, i_fragment, 1, Xk%nibz * n_sp_pol)
    call io_control(ACTION=IO_ACT_NOW, COM=REP, SEC=(/1+i_fragment/), ID=ID)
    io_err = io_DIPOLES(Dip, ID)
  enddo
enddo
```

`manage_action` returns:
- `OP_RD` on the first fragment (opens the file)
- `RD` on intermediate fragments
- `RD_CL` on the last fragment (closes the file)

### 9.3 In Practice

By the time physics routines (optics, Raman, BSE, etc.) run, dipoles are
already loaded into `DIP_v`, `DIP_P`, `DIP_iR`. You just call `DIPOLE_rotate`
or index the arrays directly (if you already have the IBZ k-point and memory slot).

---

## 10. Common Pitfalls

1. **Dipoles are stored on IBZ, not BZ**: Never index `DIP_v` with a BZ k-point
   directly. Use `DIPOLE_rotate` to handle the IBZ mapping and symmetry rotation.

2. **Band indices are absolute**: `DIP_v(:, ic, iv, ...)` uses the same band
   numbering as the electronic structure. No offset or remapping needed.

3. **`DIP_v` stores `<v|v_a|c>`**: The bra is the valence band, the ket is the
   conduction band. For light absorption you typically need `conjg(DIP_v)` = `<c|v_a|v>`.

4. **Conduction is the 2nd index, valence is the 3rd**: This can be confusing.
   `DIP_v(a, ic, iv, ik, sp)` — conduction comes before valence in the array layout.

5. **Parallel memory mapping**: In parallel runs, `ik_mem = PAR_K_scheme%ibz_index(ik)`
   maps the IBZ index to a local memory slot. `DIPOLE_rotate` handles this automatically.

6. **`VERIFY` vs `DUMP` mode**: Use `VERIFY` to check compatibility without loading
   data. Use `DUMP` to actually read/write variables.

---

## 11. Data Flow

```
  DIPOLE_IO.F
       │
       ├── io_control(ACTION=OP_RD_CL, SEC=(/1/), MODE=VERIFY)
       │   io_DIPOLES(Dip, ID)
       │     → reads: Dip%ib, Dip%ib_lim, Dip%computed, Dip%approach, ...
       │     → calls: DIPOLE_ALLOC_global(Dip, NK)
       │                → allocates DIP_v, DIP_P, DIP_iR, ...
       │
       ├── Loop over fragments:
       │   io_control(ACTION=IO_ACT_NOW, SEC=(/1+i_fragment/))
       │   io_DIPOLES(Dip, ID)
       │     → reads: DIP_v(:,:,:,ik,sp), DIP_P(:,:,:,ik,sp), ...
       │
       ▼
  Physics routines (optics, Raman, BSE, ...)
       │
       └── DIPOLE_rotate(ic, iv, ik_bz, sp, 'DIP_v', k, dipole)
             → IBZ lookup: kpt%sstar(ik_bz, 1)
             → memory slot: PAR_K_scheme%ibz_index(ik)
             → rotation: matmul(dl_sop(:,:,is), DIP_v(:,ic,iv,ik_mem,sp))
             → time-reversal: conjg if needed
             → output: dipole(1:3)
```

---

## 12. Required Imports

```fortran
! For direct array access:
use DIPOLES, ONLY: DIP_v, DIP_P, DIP_iR, DIPOLE_t

! For reading the database:
use IO_m,    ONLY: OP_RD_CL, OP_IF_START_RD_CL_IF_END, REP, VERIFY, DUMP, manage_action
use IO_int,  ONLY: io_control

! For symmetry-rotated access at BZ k-points:
! (just call the subroutine, no module needed)
call DIPOLE_rotate(ic, iv, ik_bz, i_sp_pol, 'DIP_v', k, dipole_out)
```
