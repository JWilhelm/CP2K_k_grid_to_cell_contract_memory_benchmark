#!/bin/bash
# Memory-limit test on the Noctua login node (24 cores): each case runs with the current CP2K master and with new
# without a limit, then both again with the same memory limit for the whole run (cgroup, systemd-run):
# 1.3 x the peak RSS of new + 2 GB. new must pass; the master needs more memory with many threads.
cd /scratch/hpc-prf-dyncrys/eprop2d1_Jan/39_gw_p44/0069_qz_pbe_basis/s_block/pr_kptmem/v2_tests
for c in "1 24 CaO_rks_4" "1 24 CaO_uks_4" "1 24 CaO_rks_8" "1 24 CaO_uks_8"; do
  set -- $c
  for rt in master2 new; do ./run_one.sh $rt $1 $2 $3; done | tee -a mem_login.log > last.txt
  rss=$(awk '$2=="v8"{print $6}' last.txt)
  lim=$(python3 -c "import math;print(math.ceil(1.3*$rss+2))")
  for rt in master2 new; do ./run_one.sh $rt $1 $2 $3 $lim; done >> mem_login.log
done
echo "DONE $(date +%H:%M)" >> mem_login.log
