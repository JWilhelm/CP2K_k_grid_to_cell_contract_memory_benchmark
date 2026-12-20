#!/bin/bash
# v8 correctness (4x6 for all inputs; 1x24 and 24x1 for the spin and symmetry cases), then CaO 1x1x1 timing
# (current master against v5..v8, two rounds), then the memory test
T=/scratch/hpc-prf-dyncrys/eprop2d1_Jan/39_gw_p44/0069_qz_pbe_basis/s_block/pr_kptmem/v2_tests; cd $T
echo "=== v8 start $(date +%H:%M)" >> correctness_login.log
for inp in Si_rks_1 Si_rks_2 Si_rks_4 Si_rks_8 CaO_rks_2 CaO_rks_4 CaO_uks_2 CaO_uks_4 CaO_sym_4 CaO_sym_8; do ./run_one.sh v8 4 6 $inp >> correctness_login.log; done
for l in "1 24" "24 1"; do set -- $l; for inp in CaO_uks_2 CaO_uks_4 CaO_sym_4; do ./run_one.sh v8 $1 $2 $inp >> correctness_login.log; done; done
for r in 1 2; do for b in master2 v5 v6b v7 v8; do ./run_one.sh $b 4 6 CaO_rks_1 >> timing_k1.log; done; done
./mem_login_body.sh
