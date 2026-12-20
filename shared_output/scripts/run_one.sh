#!/bin/bash
# run_one.sh <runtime: master2|new|v<N>> <ranks> <threads> <input name without .inp> [memory limit of the whole run in GB]
# One CP2K run in runs/<input>_<runtime>_<ranks>x<threads>[_vm<GB>]; prints one result line:
# peak RSS of the largest process, time of kp_density_contract (max over ranks), total energy, exit code.
set -u
P=/scratch/hpc-prf-dyncrys/eprop2d1_Jan/39_gw_p44/0069_qz_pbe_basis/s_block/pr_kptmem
module --force purge >/dev/null 2>&1; module load DefaultModules toolchain foss/2025b >/dev/null 2>&1
R=$(readlink -f $P/runtime_$1); RV=${R##*runtime_}; VM=${5:-0}   # runtime_new links to the current version
d=$P/v2_tests/runs/$4_${RV}_$2x$3$([ "$VM" != 0 ] && echo _mem$VM); rm -rf $d; mkdir -p $d; cd $d
cp $P/v2_tests/inputs/$4.inp input.inp
export LD_LIBRARY_PATH=$R:/opt/software/pc2/SPACK/spack/opt/spack/linux-zen3/netlib-scalapack-2.2.3-jieakgcigjwzmxrdlqahlujkqpeqcbed/lib64:${LD_LIBRARY_PATH:-}
export OMP_NUM_THREADS=$3 OMP_STACKSIZE=64M OPENBLAS_NUM_THREADS=1
# The limit is a cgroup of the user (systemd-run): the whole run is killed when its resident memory exceeds it
# systemd-run itself must not see the module libraries (OpenSSL version clash); CP2K gets them back inside the cgroup
CG=""; [ "$VM" != 0 ] && CG="env -u LD_LIBRARY_PATH systemd-run --user --scope --quiet -p MemoryMax=${VM}G -p MemorySwapMax=0 env LD_LIBRARY_PATH=$LD_LIBRARY_PATH"
$CG /usr/bin/time -v nice -n 10 mpirun -np $2 --bind-to none --mca pml ob1 --mca btl self,vader --mca osc ^ucx \
  $R/cp2k.psmp -i input.inp -o output.out > run.log 2>&1
echo "EXIT $?" >> run.log
printf "%-14s %-8s %6s %4s  RSS %7.1f GB  contract %8s s  transform %8s s  total %8s s  E %s  %s\n" $4 $RV $2x$3 $VM \
  $(echo "$(grep -h 'Maximum resident' run.log | awk '{print $NF}') / 1048576" | bc -l) \
  "$(grep -h ' kp_density_contract ' output.out | awk '{print $6}' | head -1)" \
  "$(grep -h ' kpoint_density_transform ' output.out | awk '{print $6}' | head -1)" \
  "$(grep -h ' CP2K    ' output.out | awk '{print $6}' | tail -1)" \
  "$(grep -h 'Total FORCE_EVAL' output.out | awk '{print $NF}' | tail -1)" "$(grep -h EXIT run.log)"
