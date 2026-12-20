#!/bin/bash
# Medium k-meshes on the login node (Jan, 19 Dec: up to 12x12x12, 32 cores, <= ~100 GB), current master vs the new
# code, alternating so both see the same node load. No new run starts after 06:00 (day share from 07:00).
T=/scratch/hpc-prf-dyncrys/eprop2d1_Jan/39_gw_p44/0069_qz_pbe_basis/s_block/pr_kptmem/v2_tests; cd $T
for inp in Si_rks_12 CaO_rks_8 CaO_uks_8 CaO_sym_8 CaO_rks_12; do
  for l in "1 32" "4 8"; do set -- $l
    for b in master2 new; do
      h=$(date +%H); [ $h -ge 6 ] && [ $h -lt 22 ] && { echo "STOP 06:00 $(date +%H:%M)" >> login_perf.log; exit; }
      ./run_one.sh $b $1 $2 $inp 100 >> login_perf.log
    done
  done
done
echo "ALL DONE $(date +%H:%M)" >> login_perf.log
