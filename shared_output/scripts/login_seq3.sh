#!/bin/bash
# After login_seq2.sh: CaO_uks_8 4x8 with the current master and v8, whole run limited to 100 GB (the earlier master run was
# stopped by hand at 23:53, so it does not show whether it fits). No new run after 06:00.
T=/scratch/hpc-prf-dyncrys/eprop2d1_Jan/39_gw_p44/0069_qz_pbe_basis/s_block/pr_kptmem/v2_tests; cd $T
while ps -eo args | grep -q '^/bin/bash ./login_seq[2].sh'; do sleep 30; done
for b in master2 v8; do
  h=$(date +%H); [ $h -ge 6 ] && [ $h -lt 22 ] && { echo 'STOP 06:00' >> login_seq3.log; exit; }
  rm -rf runs/CaO_uks_8_${b}_4x8_mem100; ./run_one.sh $b 4 8 CaO_uks_8 100 >> login_seq3.log
done
echo "ALL DONE $(date +%H:%M)" >> login_seq3.log
