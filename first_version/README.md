This folder holds the tests of the first version of the pull request, which limited the number of threads in `k_grid_to_cell_contract`; it was replaced after the review by the version in `../shared_output/`.

# Memory of the per-thread copies in CP2K's k_grid_to_cell_contract

Inputs, outputs and scripts for the CP2K pull request "k-points: limit the memory of the per-thread copies in k_grid_to_cell_contract".

## Test case

CaO (rocksalt, 2 atoms), uncontracted Ca basis (`../Ca/reference.basis`) and aug-TZVP-MOLOPT-GTH for O (`../data/BASIS_AUG_MOLOPT_GTH`), GTH pseudopotentials (`../data/POTENTIAL_UZH`), PBE, `4x4x4` k-points. Inputs in `runs/`:

- `CaO_one_scf_step.inp`: one SCF step.
- `CaO_scf_converged.inp`: the same with `MAX_SCF 60`, runs to convergence (14 steps).
- `CaO_uks_one_scf_step.inp`: the same as the first with `UKS T` (two spins), one SCF step.

## How the runs were done

All runs use 64 OpenMP threads in total (4 MPI ranks x 16 threads or 1 MPI rank x 64 threads) on one Noctua 2 node with 128 cores (2 x AMD EPYC, 503 GB), GCC 14 / OpenMPI 5 / single-threaded OpenBLAS (`OPENBLAS_NUM_THREADS=1`).

Both binaries are built from revision af7e0f2 of the current CP2K master: one unchanged, one with the change of `kpoint_transform_worker_cap.diff`.

- Peak memory: "Maximum resident set size" of the largest MPI process from `/usr/bin/time -v` (`run.log`), given in GiB (kbytes / 1024²).
- Time: the CP2K timer `kp_density_contract`, which calls `k_grid_to_cell_contract` (`output.out`).
- Every run has a limit on the virtual memory per process (`ulimit -v`): 100 GB for the run that fails (`runs/master_1x64_limit100GB/`), 150 GB for all other runs. This limits the virtual memory, the tables show the resident memory.

Scripts:

- `runs/run_proof_blas1.sh <master|pr> <MPI ranks> <OpenMP threads>`: one SCF step with one of the two binaries.
- `runs/review_tests.sh`: builds the binary of the pull request (2 GiB limit) and variants with limits of 1, 4 and 8 GiB, then runs the comparison of the limits, the test with two spins and the SCF to convergence.

## One SCF step: current CP2K master and the pull request

| MPI ranks x threads | peak memory, current CP2K master | peak memory, this PR | kp_density_contract, current CP2K master | kp_density_contract, this PR | total energy (Ha), both |
|---|---|---|---|---|---|
| 4 x 16 | 26.6 GiB | 13.3 GiB | 11.3 s | 3.2 s | -53.18917656490484 |
| 1 x 64 | 86.7 GiB | 28.3 GiB | 19.1 s | 2.5 s | -53.18917656490483 |

Outputs: `runs/blas1_<master|pr>_<ranks>x<threads>/`. The two energies of each line are identical in all printed digits. The `blas1_pr_*` runs were done with the first version of the change, which did not yet count the sum for the zero cell image in the limit; `runs/sweep_pr2_1x64/` repeats 1 x 64 with the final version (next section).

With a limit of 100 GB of virtual memory per process the current CP2K master stops at 1 x 64 with `Error allocating 65153269760 bytes` in `kpoint_transform.F` (`runs/master_1x64_limit100GB/`): 64 copies of 0.95 GiB.

## Why 2 GiB: comparison of the limits

One SCF step on 1 MPI rank x 64 threads. One copy of the largest blocks is 0.95 GiB, so the limit sets the number of threads that sum these blocks.

| limit | threads for the largest blocks | kp_density_contract | peak memory | folder |
|---|---|---|---|---|
| 1 GiB | 1 | 3.6 s | 28.3 GiB | `runs/sweep_cap1_1x64/` |
| 2 GiB (this PR) | 2 | 2.4 s | 28.3 GiB | `runs/sweep_pr2_1x64/` |
| 4 GiB | 4 | 2.5 s | 29.7 GiB | `runs/sweep_cap4_1x64/` |
| 8 GiB | 8 | 3.1 s | 33.5 GiB | `runs/sweep_cap8_1x64/` |
| none (current CP2K master) | 64 | 19.1 s | 86.7 GiB | `runs/blas1_master_1x64/` |

2 GiB is the fastest and needs no more memory than 1 GiB. All five runs give the same total energy, -53.18917656490483 Ha. With 64 threads every thread handles a single k-point per matrix product, and the serial sum over the 64 copies at the end reads 61 GiB of memory; fewer, larger copies remove both.

## Two spins (UKS), one SCF step, 4 x 16

| | peak memory | kp_density_contract | total energy (Ha) | folder |
|---|---|---|---|---|
| current CP2K master | 48.2 GiB | 20.4 s | -53.18917656490483 | `runs/uks_master_4x16/` |
| this PR | 19.7 GiB | 8.2 s | -53.18917656490483 | `runs/uks_pr2_4x16/` |

## SCF to convergence (14 steps), 4 x 16

| | peak memory | kp_density_contract, sum of all steps | final total energy (Ha) | folder |
|---|---|---|---|---|
| current CP2K master | 26.6 GiB | 128.7 s | -52.92437496469172 | `runs/conv_master_4x16/` |
| this PR | 13.4 GiB | 35.9 s | -52.92437496469194 | `runs/conv_pr2_4x16/` |

The pull request changes the order of the summation, so the results agree to round-off and not bit by bit: the energy printed in each of the 14 SCF steps is the same in all 10 printed digits, and the final energies differ by 2e-13 Ha.

## Not changed

`k_grid_to_cell_contract` has a second transformation with FFTs (`RSKP_TRANSFORM FFT`, not the default). The pull request changes only the default transformation with matrix products (`RSKP_TRANSFORM GEMM`).
