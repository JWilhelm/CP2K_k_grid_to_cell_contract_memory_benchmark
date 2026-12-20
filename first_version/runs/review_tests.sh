#!/bin/bash
# Builds the final PR binary and variants with 1/4/8 GiB limits, then runs the review tests on the login node (nice).
set -u
P=<run_dir>
S=$P/0000_build_pr/source; B=$P/0000_build_pr/build
module --force purge; module load DefaultModules toolchain foss/2025b
build_copy() {  # $1 = PARAMETER value, $2 = runtime name
  sed -i "s/max_reduced_elements = [0-9]*_int_8/max_reduced_elements = $1_int_8/" $S/src/kpoint_transform.F
  nice -n 10 /opt/software/pc2/EB-SW/software/CMake/3.31.8-GCCcore-14.3.0/bin/cmake --build $B --target cp2k-bin -j 16 > $P/build_$2.out 2>&1 || { echo "BUILD FAIL $2"; exit 1; }
  rm -rf $P/runtime_$2; mkdir -p $P/runtime_$2
  cp $B/bin/cp2k.psmp $P/runtime_$2/; cp $B/src/libcp2k.so.* $P/runtime_$2/
  ln -s <run_dir> $P/runtime_$2/data
  echo "built $2 $(date +%H:%M)"
}
build_copy 134217728 cap1
build_copy 536870912 cap4
build_copy 1073741824 cap8
build_copy 268435456 pr2
cd $S && git diff --stat
run() {  # $1 runtime, $2 ranks, $3 threads, $4 input, $5 dir
  local R=$P/runtime_$1 d=$P/proof/$5; rm -rf $d; mkdir -p $d; cd $d; cp $P/proof/$4 input.inp
  ( export LD_LIBRARY_PATH=$R:${LD_LIBRARY_PATH:-} OMP_NUM_THREADS=$3 OMP_STACKSIZE=64M OPENBLAS_NUM_THREADS=1
    ulimit -v 150000000
    /usr/bin/time -v nice -n 10 mpirun -np $2 --bind-to none $R/cp2k.psmp -i input.inp -o output.out > run.log 2>&1; echo "EXIT $?" >> run.log )
  echo "ran $5 $(date +%H:%M) $(grep -h 'Maximum resident' run.log) $(grep -h 'kp_density_contract' output.out | head -1)"
}
cd $P/proof
sed 's/MAX_SCF 1$/MAX_SCF 60/' CaO_one_scf_step.inp > CaO_scf_converged.inp
sed 's/^\(\s*\)&DFT$/\1\&DFT\n\1  UKS T/' CaO_one_scf_step.inp > CaO_uks_one_scf_step.inp
grep -c "MAX_SCF 60" CaO_scf_converged.inp; grep -c "UKS T" CaO_uks_one_scf_step.inp
for r in cap1 pr2 cap4 cap8; do run $r 1 64 CaO_one_scf_step.inp sweep_${r}_1x64; done
for r in master pr2; do run $r 4 16 CaO_uks_one_scf_step.inp uks_${r}_4x16; done
for r in master pr2; do run $r 4 16 CaO_scf_converged.inp conv_${r}_4x16; done
echo "ALL DONE $(date +%H:%M)"
