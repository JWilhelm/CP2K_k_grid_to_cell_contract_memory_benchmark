# Memory of the per-thread copies in CP2K's k_grid_to_cell_contract

Inputs, outputs and scripts for the CP2K pull request "k-points: limit the memory of the per-thread copies in k_grid_to_cell_contract".

## Test case

CaO (rocksalt, 2 atoms), uncontracted Ca basis (`Ca/reference.basis`) and aug-TZVP-MOLOPT-GTH for O (`data/BASIS_AUG_MOLOPT_GTH`), GTH pseudopotentials (`data/POTENTIAL_UZH`), PBE, `4x4x4` k-points, one SCF step. Input: `runs/CaO_one_scf_step.inp`.

Run on one Noctua 2 node (2 x AMD EPYC, 128 cores, 503 GB), GCC 14 / OpenMPI 5 / single-threaded OpenBLAS (`OPENBLAS_NUM_THREADS=1`), both binaries built from the same CP2K source: the current CP2K master and the same source with the change of `kpoint_transform_worker_cap.diff`. Script: `runs/run_proof_blas1.sh <master|pr> <MPI ranks> <OpenMP threads>`; the peak memory is the "Maximum resident set size" of the largest MPI process from `/usr/bin/time -v` (`run.log`), the time is the CP2K timer `kp_density_contract` (`output.out`).

## Results

| MPI ranks x threads | peak memory, current CP2K master | peak memory, this PR | kp_density_contract, master | kp_density_contract, PR | total energy (Ha), both |
|---|---|---|---|---|---|
| 4 x 16 | 26.6 GiB | 13.3 GiB | 11.3 s | 3.2 s | -53.18917656490484 |
| 1 x 64 | 86.7 GiB | 28.3 GiB | 19.1 s | 2.5 s | -53.18917656490483 |

Outputs: `runs/blas1_<master|pr>_<ranks>x<threads>/`. With a limit of 100 GB of virtual memory per process the current CP2K master stops at 1 x 64 with `Error allocating 65153269760 bytes` in `kpoint_transform.F` (`runs/master_1x64_limit100GB/`).
