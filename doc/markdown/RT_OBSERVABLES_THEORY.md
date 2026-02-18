---
title: Real-Time Observables and Field Theory
---

# Real-Time Observables and Field Implementation in Lumen

This document provides a detailed technical reference for the real-time (RT) implementation in `lumen`, covering observables, Hamiltonian construction, field application, and normalization conventions.

## 1. Trace Operators and Averages

All physical observables $\langle \hat{O} \rangle(t)$ are evaluated using the density matrix $\hat{\rho}(t) = -i \hat{G}^<(t,t)$:
$$\langle \hat{O} \rangle(t) = \text{Tr}[\hat{\rho}(t) \hat{O}] = -i \sum_{k \in IBZ} w_k \sum_{\sigma, n, m} G^<_{nm}(k,\sigma,t) O_{mn}(k,\sigma)$$

### 1.1 K-point Normalization
The summation over k-points is performed over the Irreducible Brillouin Zone (IBZ). The weights $w_k$ (`RTibz%weights`) are normalized such that:
$$\sum_{k \in IBZ} w_k = 1, \quad w_k = \frac{N_{star}(k)}{N_k}$$
where $N_{star}(k)$ is the degeneracy of the k-point and $N_k$ is the total number of points in the full BZ.
**Normalization of Eigenvectors**: For excitonic wavefunctions or other eigenvectors $A_k$, the normalization condition follows:
$$\sum_{k \in IBZ} N_{star}(k) |A_k|^2 = N_k \implies \sum_{k \in IBZ} w_k |A_k|^2 = 1$$

## 2. Polarization and Current

### 2.1 Current ($\mathbf{j}(t)$)
The current density is computed as:
$$\mathbf{j}(t) = \frac{1}{\Omega} \text{Tr}[\hat{\rho}(t) \hat{\mathbf{v}}]$$
- **Volume ($\Omega$)**: Unit cell volume (`DL_vol`).
- **Velocity Operator ($\hat{\mathbf{v}}$)**: In the velocity gauge, $\hat{\mathbf{v}} = \hat{\mathbf{p}} + \frac{1}{c} \mathbf{A}(t)$.
- **Implementation**:
  - Paramagnetic term: $\text{Tr}[\hat{\rho} \hat{\mathbf{p}}]$ using `-DIP_v`.
  - Diamagnetic term: $\frac{n_e}{c} \mathbf{A}(t)$ with prefactor `nel_effect / (2 * SPEED_OF_LIGHT)`. The factor of 2 accounts for spin-doubling in closed-shell systems.

### 2.2 Polarization ($\mathbf{P}(t)$)
- **Length Gauge**: $\mathbf{P}(t) = \frac{1}{\Omega} \text{Tr}[\hat{\rho}(t) \hat{\mathbf{r}}]$ using dipoles `cI * DIP_iR`.
- **Velocity Gauge**: Integrated current $\mathbf{P}(t) = \int_0^t \mathbf{j}(t') dt'$.

## 3. Energy and Entropy

### 3.1 Electronic Energy
Decomposed into:
- **Kinetic**: $-i \text{Tr} [ \frac{\hat{\mathbf{p}}^2}{2} \Delta\hat{G}^< ]$.
- **Potential**: $\text{Tr} [ (\hat{V}_{ion} + \hat{V}_{Hxc}) \Delta\hat{\rho} ]$.
The final output is converted from Hartree to eV using `HA2EV`.

### 3.2 Entropy and Temperature
Entropy $S(t)$ uses the occupation $n_{nk}$:
$$S(t) = - \sum_{nk} w_k [n \ln(n/s) + (s-n) \ln(1-n/s)]$$
where $s$ is the `spin_occ` (typically 2). Thermodynamic temperature is $T = (\partial S / \partial E)^{-1}$, converted to Kelvin via `HA2KEL`.

## 4. Spin and Magnetic Systems

Lumen supports:
- **Non-magnetic**: `n_sp_pol=1`, `spin_occ=2`.
- **Magnetic (Collinear)**: `n_sp_pol=2`, `spin_occ=1`. Spin-up/down density matrices are evolved independently.
- **Spin-Orbit (Non-collinear)**: `n_spinor=2`. Density matrix is a $2 \times 2$ spinor matrix.
- **Magnetization**:
  - Spin: $\mathbf{M}_s = \frac{1}{\Omega} \text{Tr}[\hat{\rho} \hat{\mathbf{\sigma}}]$.
  - Orbital: Local and itinerant contributions via `DIP_orbital`.

## 5. Collisions and Real-Time Evolution

### 5.1 Equation of Motion
The density matrix is propagated via:
$$i \hbar \partial_t \hat{\rho}(t) = [\hat{H}(t), \hat{\rho}(t)] + i \hat{I}_{coll}[\hat{\rho}(t)]$$
- **Varying Potentials**: $H(t)$ is updated every sub-step with self-consistent $V_H[\Delta\rho]$ and $V_{xc}[\rho]$.
- **Collisions**: The scattering integral $\hat{I}_{coll}$ handles relaxation (electron-phonon, electron-electron) via lifetimes computed in the scattering sub-steps.

### 5.2 Time-Resolved ARPES (TR-ARPES)
TR-ARPES is evaluated by propagating the two-time Green's function $G^<(t,t')$ using the GKBA:
$$G^<(t,t') \approx - G^r(t,t') \rho(t')$$
where $G^r(t,t')$ is the retarded propagator. The ARPES signal is the Fourier transform of $G^<(t,t')$ over the relative time $t-t'$.

## 6. External Fields and Prefactors

### 6.1 Field Application
- **Velocity Gauge**: $H_{int} = \frac{1}{c} \mathbf{A}(t) \cdot \hat{\mathbf{p}}$.
- **Length Gauge**: $H_{int} = \mathbf{E}(t) \cdot \hat{\mathbf{r}}$.
- **SOC Correction**: $\frac{1}{4c^2} \sigma \cdot (\mathbf{E} \times \hat{\mathbf{p}})$ (prefactor 0.25).

### 6.2 Shape and Intensity
Field shapes (GAUSS, SIN, etc.) are normalized such that the peak intensity $I$ corresponds to $E_0 = \sqrt{4\pi I / c}$. Conversion to a.u. uses `AU2KWCMm2`.

| Constant | Symbol | Value (a.u.) |
|----------|--------|--------------|
| Speed of Light | $c$ | 137.035999 |
| Hartree to eV | | 27.211383 |
| Time to fs | | 0.024188 |
| Bohr to Angstrom | | 0.529177 |
