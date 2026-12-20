#!/bin/bash
#SBATCH -N 1
#SBATCH --exclusive
#SBATCH --ntasks-per-node=128
#SBATCH --mem=0
#SBATCH -p normal
#SBATCH -o perf_%j.out
# perf_node.sbatch "<inputs>" "<layouts>": one full node; for every input and layout (ranks x threads) the current
# CP2K master and the new code (runtime_new) run one after the other on the same node (one SCF step); one result line per run.
T=${T:-/scratch/hpc-prf-dyncrys/eprop2d1_Jan/39_gw_p44/0069_qz_pbe_basis/s_block/pr_kptmem/v2_tests}
for inp in $1; do for l in $2; do r=${l%x*}; t=${l#*x}
  for b in master2 new; do $T/run_one.sh $b $r $t $inp; done
done; done
echo "ALL DONE $(date +%H:%M)"
