#!/bin/bash
# After login_perf.sh ends: PR table cases with v8 only, paired with the current master, then 24x1 pairs; one run at a time.
# Waits with pgrep -f (no -u: the user lookup failed on n2login4 at 01:20-01:45 and ended the earlier wait loops).
T=/scratch/hpc-prf-dyncrys/eprop2d1_Jan/39_gw_p44/0069_qz_pbe_basis/s_block/pr_kptmem/v2_tests; cd $T
while ps -eo args | grep -q '^/bin/bash ./login_per[f].sh'; do sleep 30; done
for c in "CaO_rks_8 1 32 master2 100" "CaO_rks_8 1 32 v8 100" "CaO_rks_8 4 8 master2 100" "CaO_rks_8 4 8 v8 100" \
         "CaO_uks_8 1 32 v8 100" "CaO_rks_12 4 8 v8 100" "CaO_rks_2 24 1 master2 0" "CaO_rks_2 24 1 v8 0"; do
  set -- $c; h=$(date +%H); [ $h -ge 6 ] && [ $h -lt 22 ] && { echo "STOP 06:00" >> login_seq2.log; exit; }
  if [ $5 = 0 ]; then ./run_one.sh $4 $2 $3 $1 >> login_seq2.log; else ./run_one.sh $4 $2 $3 $1 $5 >> login_seq2.log; fi
done
echo "ALL DONE $(date +%H:%M)" >> login_seq2.log
