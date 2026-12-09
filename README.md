# SynRM CM-MEC Demo Release

This repository contains a reduced demo release of a synchronous reluctance machine (SynRM) conformal-mapping magnetic equivalent circuit (CM-MEC) model.

Selected model-building stages are provided through precomputed intermediate data in this demo version, including the conformal-mapping-based slotting-effect calculation, rotor barrier-opening relative permeance calculation, individual MEC permeance calculation, and static permeance-matrix assembly. 

The complete source-code version, including the full slotting-effect and permeance-generation workflow, is planned after the associated paper is published.

## Scope

Included:

- Geometry generation for the public demo workflow.
- Rotor-position-dependent MEC solution routines.
- Air-gap flux-density postprocessing.
- Maxwell stress tensor torque calculation.
- Demo workflows for single-point flux density, torque waveform, LHS sampling, and two-parameter torque maps.
- Small demo datasets and paper-result reference data.

Provided as precomputed demo data:

- Conformal-mapping intermediate data.
- Stator slotting-effect and rotor barrier-opening relative-permeance data.
- Individual MEC permeance data and static permeance-matrix blocks.
- COMSOL validation result data. COMSOL automation scripts are planned for the complete release.

## Quick Start

Set the MATLAB Current Folder to this project root and run:

```matlab
main_synrm_cm_mec_demo
```

Select a released demo case in Section 2 of `main_synrm_cm_mec_demo.m`:

```matlab
demoCase.caseId   = "map_pp2_q3_fb3_statorslotting";
demoCase.dataSize = "small";  % "small" or "full"
```

Available case IDs:

```text
flux_pp2_i100_b45
flux_pp2_i150_b60
torque_pp2_i100_b45
torque_pp2_i150_b60
map_pp2_q3_fb3_allslotting
map_pp2_q3_fb3_statorslotting
lhs_pp2_q2
lhs_pp2_q3
lhs_pp3_q2
lhs_pp3_q3
```

For LHS and torque-map cases, `demoCase.dataSize` selects:

```text
small   Lightweight n20 data included in this repository.
full    Full released data downloaded separately from GitHub Release assets.
```

Single-point flux-density and torque-wave cases ignore `demoCase.dataSize`.

## !!! Full Demo Data !!!

**Full LHS and torque-map demo data are not included in the Git repository.**

Download this GitHub Release asset:

```text
demo_precomputed_data_full_lhs_torque_map.zip
```

Release page:

```text
https://github.com/yuanconggong-1/synrm-cm-mec/releases/tag/v0.1.0-demo
```

After downloading, extract the package so the full `.mat` files are located under:

```text
data/demo_precomputed_full
```

## Data Layout

```text
data/demo_precomputed/case_config      Case configuration files.
data/demo_precomputed/single_point     Single-point demo data.
data/demo_precomputed/lhs_runs         Small LHS demo data.
data/demo_precomputed/torque_map       Small torque-map demo data.
data/demo_precomputed_full             Full LHS and torque-map demo data.
data/paper_results                 Reference result and COMSOL validation data.
```

## Requirements

- MATLAB.

No LHS sample generation is required for the released demo workflow because the demo samples and precomputed intermediate data are loaded from stored `.mat` files.

## Citation

Citation information will be added after paper publication.

## License

License information will be added before full model release.



