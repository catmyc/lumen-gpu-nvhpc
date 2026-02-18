---
title: Real-Time Observables and Field Theory
---

# Real-Time Observables and Field Implementation in Lumen

This document describes the theoretical implementation of real-time (RT) observables, Hamiltonian building, and external field application in `lumen`.

## 1. Trace Operators and Observables Evaluation

The expectation value of an operator $\hat{O}$ at time $t$ is computed using the density matrix $\hat{\rho}(t) = -i \hat{G}^<(t)$:
$$\langle \hat{O} \rangle(t) = \text{Tr}[\hat{\rho}(t) \hat{O}] = -i \text{Tr}[\hat{G}^<(t) \hat{O}]$$
In `lumen`, this is implemented in the `RT_average_operator` routine:
```fortran
VALUE_tmp(i_cmp) = VALUE_tmp(i_cmp) - cI * Vstar_dot_V_omp(RT_bands2, Hk(:,:,i_cmp), G(:,:,ik,i_sp_pol)) * RTibz%weights(ik)
```
where `Hk` is the matrix representation of $\hat{O}$ in the basis of the unperturbed Hamiltonian $H_0$.

## 2. Polarization and Current

### 2.1 Current ($\mathbf{j}(t)$)
The current is computed as:
$$\mathbf{j}(t) = \frac{1}{\Omega} \text{Tr}[\hat{\rho}(t) \hat{\mathbf{v}}]$$
where $\Omega$ is the unit cell volume (`DL_vol`) and $\hat{\mathbf{v}}$ is the velocity operator.
In the velocity gauge, the diamagnetic contribution is included:
$$\mathbf{j}(t) = \mathbf{j}_{para}(t) + \frac{n_e}{c} \mathbf{A}(t)$$
where $n_e$ is `nel_effect` (effective number of electrons) and $c$ is `SPEED_OF_LIGHT`.

### 2.2 Polarization ($\mathbf{P}(t)$)
- **Length Gauge**: Computed directly from the dipole matrix elements $\hat{\mathbf{r}}$:
  $$\mathbf{P}(t) = \frac{1}{\Omega} \text{Tr}[\hat{\rho}(t) \hat{\mathbf{r}}] = \frac{1}{\Omega} \sum_{k,v,c} 2 \text{Im}[ \rho_{cv}(k,t) \mathbf{r}_{vc}(k) ]$$
- **Velocity Gauge**: Computed as the time integral of the current:
  $$\mathbf{P}(t) = \int_0^t \mathbf{j}(t') dt'$$

## 3. Spin and Magnetic Systems

Lumen supports various spin configurations through the parameters `n_spin` and `n_sp_pol`:
- **Collinear Spin**: `n_sp_pol=2`, `n_spin=2`. Independent propagation of spin-up and spin-down density matrices.
- **Non-Collinear Spin**: `n_sp_pol=1`, `n_spin=2`, `n_spinor=2`. Density matrix is a $2 \times 2$ matrix in spinor space.

### 3.1 Magnetization
The magnetization is evaluated using spin and orbital dipole operators:
- **Spin Magnetization**: $\mathbf{M}_s(t) = \frac{1}{\Omega} \text{Tr}[\hat{\rho}(t) \hat{\mathbf{\sigma}}]$
- **Orbital Magnetization**: Local and itinerant contributions are computed using `DIP_orbital`.
In `RT_current_AND_polarization.F`, these are projected if `l_project_spin_dipoles` is enabled.

## 4. Energy and Entropy

### 4.1 Energy Components
The total energy variation $\Delta E(t)$ relative to the equilibrium state is decomposed into:
- **Kinetic Energy**: $\Delta E_{kin} = -i \text{Tr} \{ \frac{\hat{\mathbf{p}}^2}{2} \Delta\hat{G}^< \}$
- **Ionic Potential**: $\Delta E_{ion} = \text{Tr} \{ \hat{V}_{ion} \Delta\hat{\rho} \}$
- **Hartree Energy**: $E_H[\rho] = \frac{1}{2} \int \frac{\rho(\mathbf{r})\rho(\mathbf{r}')}{|\mathbf{r}-\mathbf{r}'|} d\mathbf{r}d\mathbf{r}'$
- **Exchange-Correlation (XC) Energy**: $E_{xc}[\rho]$

The variation $\Delta E$ is evaluated in `RT_energy_components` using the linear and non-linear contributions from the Hartree and XC potentials.

### 4.2 Entropy
The entropy $S(t)$ is computed from the time-dependent occupations $n_{nk}(t)$:
$$S(t) = - \sum_{nk} [n_{nk} \ln n_{nk} + (1-n_{nk}) \ln (1-n_{nk})]$$
It is implemented in `RT_entropy.F`, where electron and hole channels are treated separately to derive an effective temperature $T$ from the relation $\frac{1}{T} = \frac{\partial S}{\partial E}$.

## 5. Collision Terms and Scattering

Collisions are incorporated into the Equation of Motion (EOM) as a scattering integral $I^<$:
$$i \partial_t \hat{G}^< + [\hat{H}_0 + \hat{\Sigma}_s, \hat{G}^<] = \hat{I}^<$$
Implementation details:
- **HXC Collisions**: Electron-electron correlations via Hartree-Exchange-Correlation self-energies. Evaluated in `COLLISIONS_HXC.F`.
- **Electron-Phonon Scattering**: Iterative time evolution of scattering rates.
- **Momentum Collisions**: Scattering due to electron-photon interactions (QED).

The collisions can be loaded from existing databases or computed on-the-fly from the BSE kernel if `COLLISIONS_from_BSE` is set.

## 6. Time Evolution and Varying Potentials

Real-time propagation is performed using different integrators (Euler, Exponential, Inversion) with multi-step approaches (RK2, HEUN, RK4).

### 6.1 Time-Dependent Hamiltonian
At each time step, the Hamiltonian is updated to account for varying potentials:
$$\hat{H}(t) = \hat{H}_0 + \hat{V}_H[\Delta\rho(t)] + \hat{V}_{xc}[\rho(t)] + \hat{V}_{ext}(t)$$
The `RT_Integrator` routine coordinates:
1.  **Density Matrix Propagation**: `RT_Glesser_evolve`
2.  **Potential Update**: `RT_Hamiltonian` updates $V_H$ and $V_{xc}$ based on the new density.
3.  **Field Propagation**: `RT_propagate_fields` updates the external field.

## 7. Time-Resolved ARPES (TR-ARPES)

TR-ARPES is reconstructed from the density matrix using the **Generalized Kadanoff-Baym Ansatz (GKBA)**.
The two-time lesser Green's function $G^<(t,t')$ is built for $t > t'$ as:
$$G^<(t,t') = -G^r(t,t') \rho(t')$$
where the retarded Green's function $G^r(t,t')$ is propagated using the time-dependent Hamiltonian $H(\tau)$:
$$G^r(t,t') = \theta(t-t') \exp\left(-i \int_{t'}^t H(\tau) d\tau\right)$$
The TR-ARPES signal is then obtained by a Fourier transform with respect to the relative time $t-t'$ around a center-of-mass time $T_{cm}$.

## 8. External Field Implementation

### 8.1 Hamiltonian Building
The time-dependent Hamiltonian is:
$$\hat{H}(t) = \hat{H}_0 + \hat{V}_{Hxc}[\rho(t)] + \hat{V}_{ext}(t)$$
where $\hat{V}_{ext}(t)$ depends on the chosen gauge:
- **Length Gauge**: $\hat{V}_{ext}(t) = \mathbf{E}(t) \cdot \hat{\mathbf{r}}$
- **Velocity Gauge**: $\hat{V}_{ext}(t) = \frac{1}{c} \mathbf{A}(t) \cdot \hat{\mathbf{p}} + \frac{1}{2c^2} \mathbf{A}^2(t)$

### 8.2 Field Shapes and Normalization
The external vector potential is defined as:
$$\mathbf{A}(t) = -\frac{c}{\omega} E_0 \mathbf{a}(t)$$
The field strength $E_0$ is derived from the intensity $I$ (in $kW/cm^2$):
$$E_0 = \sqrt{\frac{4\pi I}{c}}$$
Common shapes for $\mathbf{a}(t)$ include:
- **SIN**: $\sin(\omega t)$
- **GAUSS**: $\exp(-(t-t_0)^2/2\sigma^2)$
- **QSSIN**: $\exp(-(t-t_0)^2/2\sigma^2) \sin(\omega t)$
- **DELTA**: Impulsive $\delta(t-t_0)$ field.

## 9. Constants and Units

| Constant | Symbol | Value/Source |
|----------|--------|--------------|
| Speed of Light | $c$ | `SPEED_OF_LIGHT` (~137.036 au) |
| Unit Cell Volume | $\Omega$ | `DL_vol` |
| BZ Weights | $w_k$ | `RTibz%weights` |
| Hartree to eV | | `HA2EV` (~27.2114 eV) |
| Time to fs | | `AUT2FS` (~0.024188 fs) |
| Intensity to au | | `AU2KWCMm2` ($6.436 \times 10^{12}$) |
