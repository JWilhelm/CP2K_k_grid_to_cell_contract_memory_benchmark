"""Inputs of the PR 7134 v2 tests: three SCF steps (the energies of steps 2 and 3 use the density from k_grid_to_cell_contract), Gamma-centred full k grids n x n x n without symmetry
(CaO RKS and UKS with the diffuse reference basis, Si with DZVP-MOLOPT-SR-GTH) and CaO with symmetry (Monkhorst-Pack)."""
import sys, pathlib
proof = pathlib.Path(sys.argv[1])          # folder with CaO_one_scf_step.inp
out = pathlib.Path(sys.argv[2])
out.mkdir(parents=True, exist_ok=True)
cao = [l for l in proof.joinpath("CaO_one_scf_step.inp").read_text().splitlines(True) if not l.startswith("      KPOINT ")]
cao = "".join(cao).replace("MAX_SCF 1\n", "MAX_SCF 3\n")   # step 2 and 3 use the contracted density

def full_grid(n):
    return "".join(f"      KPOINT {i/n:.6f} {j/n:.6f} {k/n:.6f} 1.0\n"
                   for i in range(n) for j in range(n) for k in range(n))

def with_grid(text, n):
    return text.replace("      PARALLEL_GROUP_SIZE 0\n", "      PARALLEL_GROUP_SIZE 0\n" + full_grid(n))

si = cao
si = si.replace("    BASIS_SET_FILE_NAME /scratch/hpc-prf-dyncrys/eprop2d1_Jan/39_gw_p44/0069_qz_pbe_basis/s_block/Ca/reference.basis\n", "")
si = si.replace("/scratch/hpc-prf-dyncrys/eprop2d1_Jan/39_gw_p44/0069_qz_pbe_basis/s_block/data/BASIS_AUG_MOLOPT_GTH",
                "/scratch/hpc-prf-dyncrys/eprop2d1_Jan/39_gw_p44/0066_varrassi_gw_database/runtime_master/data/BASIS_MOLOPT").replace("CUTOFF 1200", "CUTOFF 600").replace("EPS_DEFAULT 1.0E-14", "EPS_DEFAULT 1.0E-12")
si = si.replace("ADDED_MOS 40", "ADDED_MOS 10")
i0, i1 = si.index("    &CELL"), si.index("  &END SUBSYS")
si = si[:i0] + """    &CELL
      A 0.00000000 2.71535000 2.71535000
      B 2.71535000 0.00000000 2.71535000
      C 2.71535000 2.71535000 0.00000000
      PERIODIC XYZ
    &END CELL
    &COORD
      Si 0.00000000 0.00000000 0.00000000
      Si 1.35767500 1.35767500 1.35767500
    &END COORD
    &KIND Si
      ELEMENT Si
      BASIS_SET DZVP-MOLOPT-SR-GTH-q4
      POTENTIAL GTH-PBE-q4
    &END KIND
""" + si[i1:]
for n in (1, 2, 4, 8, 12, 16, 20):
    out.joinpath(f"CaO_rks_{n}.inp").write_text(with_grid(cao, n))
    out.joinpath(f"CaO_uks_{n}.inp").write_text(with_grid(cao.replace("  &DFT\n", "  &DFT\n    UKS T\n", 1), n))
    out.joinpath(f"Si_rks_{n}.inp").write_text(with_grid(si, n))
sym = cao.replace("      SCHEME GENERAL\n      FULL_GRID ON\n      SYMMETRY OFF\n", "")
for n in (4, 8, 12, 16, 20):
    out.joinpath(f"CaO_sym_{n}.inp").write_text(sym.replace("    &KPOINTS\n", f"    &KPOINTS\n      SCHEME MONKHORST-PACK {n} {n} {n}\n      SYMMETRY ON\n"))
