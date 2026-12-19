#!/bin/bash
# run_proof.sh <master|pr> <ranks> <threads>: CaO, one SCF step, k mesh 4x4x4, login node, virtual memory capped per process
set -u
P=<run_dir>
module --force purge; module load DefaultModules toolchain foss/2025b
R=$P/runtime_$1; d=$P/proof/blas1_$1_$2x$3; rm -rf $d; mkdir -p $d; cd $d; cp ../CaO_one_scf_step.inp input.inp
export LD_LIBRARY_PATH=$R:$LD_LIBRARY_PATH OMP_NUM_THREADS=$3 OMP_STACKSIZE=64M OPENBLAS_NUM_THREADS=1
ulimit -v ${VLIMIT_KB:-100000000}
/usr/bin/time -v nice -n 10 mpirun -np $2 --bind-to none $R/cp2k.psmp -i input.inp -o output.out > run.log 2>&1
echo "EXIT $?" >> run.log
