#!/usr/bin/env python3
"""
Milestone 2 Runner & EDA Playground Bundle Builder.

Reuses M1's frozen asm_and_sim.py (read-only import) and verified M1 leaf RTL
(decoder.v, alu_int.v, alu_fp.v, dmem.v, ece447_defs.vh) without modifying M1.
"""

from __future__ import annotations

import json
import re
import shutil
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent  # M2_.../outputs
PROJ = ROOT.parent.parent
M1_RTL = PROJ / "M1_Specification_and_Scalar_Baseline" / "outputs" / "rtl"
M1_SCRIPTS = PROJ / "M1_Specification_and_Scalar_Baseline" / "outputs" / "scripts"
M2_RTL = ROOT / "rtl"
M2_TB = ROOT / "tb"
M2_PROG = ROOT / "programs"
M2_SIM = ROOT / "simulation"

sys.path.insert(0, str(M1_SCRIPTS))
from asm_and_sim import assemble, f32_to_bits, run_iss, u32  # noqa: E402

REUSED_M1_FILES = ["decoder.v", "alu_int.v", "alu_fp.v", "dmem.v"]
NEW_M2_FILES = [
    "imem_dual.v",
    "regfile_int_dual.v",
    "regfile_fp_dual.v",
    "alu_fp_pipe.v",
    "lsu_pipe.v",
    "pair_hazard_and_issue.v",
    "superscalar_cpu_m2.v",
]


def sanitize_ascii(text: str) -> str:
    text = text.replace("\r\n", "\n").replace("\r", "\n")
    return (
        text.replace("\u2014", "--")
        .replace("\u2013", "-")
        .replace("\u2192", "->")
        .replace("\u00a0", " ")
    )


def strip_include(text: str, hdr: str) -> str:
    return re.sub(rf'^\s*`include\s+"{re.escape(hdr)}"\s*\r?$', "", text, flags=re.MULTILINE)


def build_tests() -> list[dict]:
    arr_init = [float(i + 1) * 0.5 for i in range(64)]
    arr_dmem = {i: f32_to_bits(v) for i, v in enumerate(arr_init)}
    arr_dmem[200] = f32_to_bits(2.5)

    return [
        {
            "name": "m2_t1_dual_int_alu",
            "desc": "Independent Int ALU pairs (expects dual_issue_cycles > 0)",
            "init_dmem": {},
            "trace_pa": 0, "trace_pb": 0, "run_unit": 0, "trace_unit": 0,
            "assert_dual": 1, "assert_pb_faster": 0, "assert_war": 0, "assert_waw": 0, "assert_struct": 0,
            "asm": """
                ADDI R1, R0, 10
                ADDI R2, R0, 20
                ADDI R3, R0, 30
                ADDI R4, R0, 40
                ADD  R5, R1, R2
                SUB  R6, R3, R4
                AND  R7, R1, R2
                OR   R8, R3, R4
                MUL  R9, R1, R2
                XOR  R10, R3, R4
                SLLI R11, R1, 2
                SRLI R12, R4, 1
                HALT
            """,
        },
        {
            "name": "m2_t2_pair_hazards",
            "desc": "Intra-pair RAW, WAR, WAW, and structural conflicts (2x FP, 2x LSU)",
            "init_dmem": {0: f32_to_bits(1.5), 1: f32_to_bits(2.0), 2: 77, 3: 88},
            "trace_pa": 0, "trace_pb": 0, "run_unit": 0, "trace_unit": 0,
            "assert_dual": 0, "assert_pb_faster": 0, "assert_war": 1, "assert_waw": 1, "assert_struct": 1,
            "asm": """
                ADDI R1, R0, 5
                ADDI R2, R1, 3         # RAW with I0 (R1)
                ADD  R3, R2, R1        # reads R2 (WAR if next writes R2)
                ADDI R2, R0, 99        # WAR with I2 (R2)
                ADDI R4, R0, 11        # WAW with next (R4)
                ADDI R4, R0, 22        # WAW with I4 (R4)
                ADDI R10, R0, 0
                LW   R5, 8(R10)        # LSU struct conflict with next LW
                LW   R6, 12(R10)       # LSU struct conflict
                FLW  F0, 0(R10)        # FP data
                FLW  F1, 4(R10)
                FADD F2, F0, F1        # FPU struct conflict with next FMUL
                FMUL F3, F0, F1        # FPU struct conflict
                HALT
            """,
        },
        {
            "name": "m2_t3_policy_ab_mixed",
            "desc": "Mixed FP(3c)+Int(1c)+WAW: proves Policy B < Policy A cycles & CSV trace",
            "init_dmem": {0: f32_to_bits(1.5), 1: f32_to_bits(2.25), 2: f32_to_bits(3.0), 3: f32_to_bits(9.5)},
            "trace_pa": 1, "trace_pb": 1, "run_unit": 0, "trace_unit": 0,
            "assert_dual": 1, "assert_pb_faster": 1, "assert_war": 0, "assert_waw": 1, "assert_struct": 0,
            "asm": """
                ADDI R1, R0, 10
                ADDI R2, R0, 4
                ADDI R10, R0, 0
                FLW  F0, 0(R10)
                FLW  F1, 4(R10)
                FLW  F2, 8(R10)
                FADD F3, F0, F1        # older, 3-cycle FP
                ADD  R3, R1, R2        # younger independent, 1-cycle Int
                SUB  R4, R1, R2        # younger independent, 1-cycle Int
                MUL  R5, R3, R4        # 14 * 6 = 84
                FMUL F5, F3, F2        # RAW on F3 -> 11.25
                FADD F6, F0, F1        # writes F6 -> 3.75
                FLW  F6, 12(R10)       # WAW on F6 -> 9.5
                FSW  F5, 16(R10)
                FSW  F6, 20(R10)
                HALT
            """,
        },
        {
            "name": "m2_t4_sheet4_q1_dep12",
            "desc": "Official Sheet 4 Q1 12-instr dependency test (PA, PB, and UNIT_LATENCY_MODE=1)",
            "init_dmem": {
                200: 10, 201: 6, 202: 3, 203: 5, 204: 20,
                205: f32_to_bits(2.5), 206: f32_to_bits(4.0), 207: f32_to_bits(1.5),
            },
            "trace_pa": 0, "trace_pb": 0, "run_unit": 1, "trace_unit": 1,
            "assert_dual": 1, "assert_pb_faster": 0, "assert_war": 0, "assert_waw": 0, "assert_struct": 0,
            "asm": """
                ADDI R13, R0, 800
                LW   R1,  0(R13)
                LW   R4,  4(R13)
                LW   R7,  8(R13)
                LW   R9,  12(R13)
                LW   R14, 16(R13)
                FLW  F7,  20(R13)
                FLW  F11, 24(R13)
                FLW  F14, 28(R13)
                ADD  R4,  R4,  R7      # I1
                FADD F5,  F14, F11     # I2
                MULI R2,  R4,  2       # I3
                ADDI R5,  R2,  -3      # I4  (course R0)
                FADD F10, F5,  F7      # I5
                ADDI R3,  R4,  -5      # I6
                ADD  R15, R3,  R1      # I7
                FMUL F12, F10, F5      # I8
                ADD  R10, R15, R9      # I9  (course R16)
                ADD  R6,  R10, R9      # I10
                ADDI R8,  R14, 8       # I11
                ADDI R12, R8,  -1      # I12 (course R20)
                HALT
            """,
        },
        {
            "name": "m2_t5_branches_and_flush",
            "desc": "Branches, JMP, shadow-slot poison & HALT flush under dual-issue",
            "init_dmem": {},
            "trace_pa": 0, "trace_pb": 0, "run_unit": 0, "trace_unit": 0,
            "assert_dual": 1, "assert_pb_faster": 0, "assert_war": 0, "assert_waw": 0, "assert_struct": 0,
            "asm": """
                ADDI R1, R0, 5
                ADDI R2, R0, 5
                ADDI R3, R0, -2
                BEQ  R1, R2, L_EQ
                HALT
                ADDI R10, R0, 999
            L_EQ:
                ADDI R4, R0, 1
                BEQ  R1, R3, L_BAD
                ADDI R5, R0, 2
                BNE  R1, R3, L_NE
                ADDI R11, R0, 888
            L_NE:
                BGEZ R3, L_BAD
                BGEZ R1, L_GE
                ADDI R13, R0, 666
            L_GE:
                BLT  R3, R1, L_LT
                ADDI R14, R0, 555
            L_LT:
                BLT  R1, R3, L_BAD
                JMP  L_DONE
                ADDI R15, R0, 444
            L_BAD:
                ADDI R9, R0, 1234
            L_DONE:
                ADDI R6, R0, 42
                HALT
            """,
        },
        {
            "name": "m2_t6_bubble_sort_lec",
            "desc": "Official Lecture 4 Slides 20-25 Bubble-Sort (unrenamed R3, 8 elems)",
            "init_dmem": {0: 42, 1: 7, 2: 19, 3: 3, 4: 88, 5: 12, 6: 55, 7: 1},
            "trace_pa": 0, "trace_pb": 0, "run_unit": 0, "trace_unit": 0,
            "assert_dual": 1, "assert_pb_faster": 0, "assert_war": 0, "assert_waw": 0, "assert_struct": 0,
            "asm": """
                ADDI R10, R0, 7
            OUTER:
                ADDI R6, R0, 0
                ADDI R4, R0, 7
                ADDI R7, R0, 0
            L2:
                ADDI R3, R7, 0
                LW   R8, 0(R3)
                ADDI R3, R3, 4
                LW   R9, 0(R3)
                BLT  R8, R9, L3
                BEQ  R8, R9, L3
                ADDI R3, R7, 0
                SW   R9, 0(R3)
                ADDI R3, R3, 4
                SW   R8, 0(R3)
                ADDI R5, R5, 1
            L3:
                ADDI R6, R6, 1
                ADDI R7, R7, 4
                BLT  R6, R4, L2
                ADDI R10, R10, -1
                BNE  R10, R0, OUTER
                HALT
            """,
        },
        {
            "name": "m2_t7_array64_plain",
            "desc": "Official 64-elem FP Array Loop (plain)",
            "init_dmem": arr_dmem,
            "trace_pa": 0, "trace_pb": 0, "run_unit": 0, "trace_unit": 0,
            "assert_dual": 0, "assert_pb_faster": 0, "assert_war": 0, "assert_waw": 0, "assert_struct": 0,
            "asm": """
                ADDI R2, R0, 800
                FLW  F2, 0(R2)
                ADDI R1, R0, 252
            LOOP:
                FLW  F0, 0(R1)
                FADD F4, F0, F2
                FSW  F4, 0(R1)
                ADDI R1, R1, -4
                BGEZ R1, LOOP
                HALT
            """,
        },
        {
            "name": "m2_t8_array64_unroll2",
            "desc": "Official 64-elem FP Array Loop (unrolled x2, renamed)",
            "init_dmem": arr_dmem,
            "trace_pa": 0, "trace_pb": 0, "run_unit": 0, "trace_unit": 0,
            "assert_dual": 1, "assert_pb_faster": 0, "assert_war": 0, "assert_waw": 0, "assert_struct": 0,
            "asm": """
                ADDI R2, R0, 800
                FLW  F2, 0(R2)
                ADDI R1, R0, 252
            LOOP:
                FLW  F0, 0(R1)
                FLW  F6, -4(R1)
                FADD F4, F0, F2
                FADD F8, F6, F2
                FSW  F4, 0(R1)
                FSW  F8, -4(R1)
                ADDI R1, R1, -8
                BGEZ R1, LOOP
                HALT
            """,
        },
        {
            "name": "m2_t9_array64_unroll4",
            "desc": "Official 64-elem FP Array Loop (unrolled x4, renamed F0..F15)",
            "init_dmem": arr_dmem,
            "trace_pa": 0, "trace_pb": 0, "run_unit": 0, "trace_unit": 0,
            "assert_dual": 1, "assert_pb_faster": 0, "assert_war": 0, "assert_waw": 0, "assert_struct": 0,
            "asm": """
                ADDI R2, R0, 800
                FLW  F2, 0(R2)
                ADDI R1, R0, 252
            LOOP:
                FLW  F0, 0(R1)
                FLW  F6, -4(R1)
                FLW  F10, -8(R1)
                FLW  F14, -12(R1)
                FADD F4, F0, F2
                FADD F8, F6, F2
                FADD F12, F10, F2
                FADD F15, F14, F2
                FSW  F4, 0(R1)
                FSW  F8, -4(R1)
                FSW  F12, -8(R1)
                FSW  F15, -12(R1)
                ADDI R1, R1, -16
                BGEZ R1, LOOP
                HALT
            """,
        },
    ]


def generate_vh_and_hex() -> dict:
    M2_PROG.mkdir(parents=True, exist_ok=True)
    M2_TB.mkdir(parents=True, exist_ok=True)
    tests = build_tests()
    summary = {}
    vh = [
        "// Auto-generated by M2 outputs/scripts/run_m2.py -- DO NOT EDIT MANUALLY",
        "",
    ]

    for idx, t in enumerate(tests, start=1):
        name = t["name"]
        words = assemble(t["asm"])
        gold = run_iss(words, t["init_dmem"], max_steps=10000)

        with (M2_PROG / f"{name}.hex").open("w", encoding="utf-8", newline="\n") as f:
            for w in words:
                f.write(f"{u32(w):08X}\n")

        summary[name] = {
            "imem_words": len(words),
            "instr_retired": gold["instr_retired"],
            "branches": gold["branches"],
            "taken_branches": gold["taken_branches"],
        }

        vh.append(f"task run_{name};")
        vh.append("    begin")
        vh.append(f'        $display("\\n=== [{idx}/{len(tests)}] {name}: {t["desc"]} ===");')
        vh.append("        clear_all_mems;")
        # put_i / put_d (tb_superscalar_m2.v) load the word into all three DUTs
        for widx, w in enumerate(words):
            vh.append(f"        put_i({widx}, 32'h{w:08X});")
        for widx, w in sorted(t["init_dmem"].items()):
            vh.append(f"        put_d({widx}, 32'h{u32(w):08X});")

        vh.append("        errs = 0;")
        vh.append(f"        run_pa(4000, {t['trace_pa']});")
        vh.append(f"        run_pb(4000, {t['trace_pb']});")
        vh.append('        print_metrics("PA", pa_cyc, pa_ret, pa_dual, pa_single, pa_sd, pa_ss, pa_sb, pa_si, pa_war, pa_waw, pa_a0, pa_a1, pa_fp, pa_lsu);')
        vh.append('        print_metrics("PB", pb_cyc, pb_ret, pb_dual, pb_single, pb_sd, pb_ss, pb_sb, pb_si, pb_war, pb_waw, pb_a0, pb_a1, pb_fp, pb_lsu);')
        vh.append(f'        check_eq("PA retired", pa_ret, {gold["instr_retired"]});')
        vh.append(f'        check_eq("PB retired", pb_ret, {gold["instr_retired"]});')

        # chk_r / chk_f / chk_m check Policy A AND Policy B (same checks as before,
        # one short call instead of two long check_eq lines)
        for r in range(16):
            vh.append(f'        chk_r({r}, 32\'h{gold["irf"][r]:08X});')
        for r in range(16):
            if gold["frf"][r] != 0 or name in ("m2_t2_pair_hazards", "m2_t3_policy_ab_mixed", "m2_t4_sheet4_q1_dep12"):
                vh.append(f'        chk_f({r}, 32\'h{gold["frf"][r]:08X});')
        check_addrs = sorted(set(t["init_dmem"].keys()) | set(gold["dmem_nonzero"].keys()))
        for a in check_addrs:
            ev = gold["dmem_nonzero"].get(a, 0)
            if a < 64 or name not in ("m2_t7_array64_plain", "m2_t8_array64_unroll2", "m2_t9_array64_unroll4"):
                vh.append(f'        chk_m({a}, 32\'h{ev:08X});')

        if t["run_unit"]:
            vh.append(f"        run_unit(4000, {t['trace_unit']});")
            vh.append('        print_metrics("UN", u_cyc, u_ret, u_dual, u_single, u_sd, u_ss, u_sb, u_si, u_war, u_waw, u_a0, u_a1, u_fp, u_lsu);')
            vh.append(f'        check_eq("UN retired", u_ret, {gold["instr_retired"]});')
            for r in range(16):
                vh.append(f'        chk_ur({r}, 32\'h{gold["irf"][r]:08X});')
            for r in range(16):
                if gold["frf"][r] != 0:
                    vh.append(f'        chk_uf({r}, 32\'h{gold["frf"][r]:08X});')

        if t["assert_dual"]:
            vh.append('        if (pb_dual == 0) begin $display("  [FAIL] expected pb_dual > 0"); errs = errs + 1; end')
        if t["assert_pb_faster"]:
            vh.append('        if (!(pb_cyc < pa_cyc)) begin $display("  [FAIL] expected PB cycles (%0d) < PA cycles (%0d)", pb_cyc, pa_cyc); errs = errs + 1; end')
            vh.append('        if (pa_si == 0) begin $display("  [FAIL] expected PA stall_inorder_comp > 0"); errs = errs + 1; end')
        if t["assert_war"]:
            vh.append('        if (pa_war == 0) begin $display("  [FAIL] expected war_detected_count > 0"); errs = errs + 1; end')
        if t["assert_waw"]:
            vh.append('        if (pb_waw == 0) begin $display("  [FAIL] expected waw_stall_count > 0"); errs = errs + 1; end')
        if t["assert_struct"]:
            vh.append('        if (pa_ss == 0) begin $display("  [FAIL] expected stall_structural > 0"); errs = errs + 1; end')

        vh.append(f'        finish_test("{name}");')
        vh.append("    end")
        vh.append("endtask")
        vh.append("")

    vh.append("task run_all_m2_tests;")
    vh.append("    begin")
    for t in tests:
        vh.append(f"        run_{t['name']};")
    vh.append("    end")
    vh.append("endtask")
    vh.append("")

    with (M2_TB / "m2_generated_tests.vh").open("w", encoding="utf-8", newline="\n") as f:
        f.write("\n".join(vh))
    with (M2_PROG / "m2_golden_summary.json").open("w", encoding="utf-8", newline="\n") as f:
        json.dump(summary, f, indent=2)
    return summary


def build_eda_bundles() -> None:
    M2_SIM.mkdir(parents=True, exist_ok=True)
    defs = (M1_RTL / "ece447_defs.vh").read_text(encoding="utf-8")
    parts = [
        "// ============================================================================",
        "// EDA PLAYGROUND DESIGN BUNDLE -- Milestone 2 Dual-Issue (Policies A & B)",
        "// Paste into design.sv (Icarus Verilog 12.0, -Wall -g2012, Open EPWave)",
        "// Reuses M1 decoder, alu_int, alu_fp, dmem unchanged.",
        "// ============================================================================",
        defs,
        "",
    ]
    for fn in REUSED_M1_FILES:
        src = strip_include((M1_RTL / fn).read_text(encoding="utf-8"), "ece447_defs.vh")
        parts.append(f"\n// --- M1 reused: {fn} ---\n{src}")
    for fn in NEW_M2_FILES:
        src = strip_include((M2_RTL / fn).read_text(encoding="utf-8"), "ece447_defs.vh")
        parts.append(f"\n// --- M2 new: {fn} ---\n{src}")

    with (M2_SIM / "eda_playground_m2_design.v").open("w", encoding="utf-8", newline="\n") as f:
        f.write(sanitize_ascii("\n".join(parts)))

    tb_src = (M2_TB / "tb_superscalar_m2.v").read_text(encoding="utf-8")
    vh_src = (M2_TB / "m2_generated_tests.vh").read_text(encoding="utf-8")
    tb_out = re.sub(
        r'^\s*`include\s+"m2_generated_tests\.vh"\s*\r?$',
        lambda _m: vh_src,
        tb_src,
        flags=re.MULTILINE,
    )
    header = (
        "// ============================================================================\n"
        "// EDA PLAYGROUND TESTBENCH BUNDLE -- Milestone 2 Self-Checking TB\n"
        "// Paste into testbench.sv (Icarus Verilog 12.0, -Wall -g2012)\n"
        "// ============================================================================\n"
    )
    with (M2_SIM / "eda_playground_m2_testbench.v").open("w", encoding="utf-8", newline="\n") as f:
        f.write(sanitize_ascii(header + tb_out))
    print(f"[BUNDLE OK] {M2_SIM / 'eda_playground_m2_design.v'}")
    print(f"[BUNDLE OK] {M2_SIM / 'eda_playground_m2_testbench.v'}")


def main() -> int:
    summary = generate_vh_and_hex()
    print(f"Assembled and golden-ISS-verified {len(summary)} M2 test programs:")
    for k, v in summary.items():
        print(f"  [GOLDEN OK] {k:26s} | {v['imem_words']:2d} words | {v['instr_retired']:3d} retired | br={v['branches']:3d} (taken={v['taken_branches']:2d})")
    build_eda_bundles()

    iv = shutil.which("iverilog")
    vvp = shutil.which("vvp")
    if not (iv and vvp):
        print("\n[SIM NOT RUN] Icarus Verilog not installed locally.")
        print("  Run the generated M2 bundles on EDA Playground (Icarus Verilog 12.0, -Wall -g2012).")
        return 0

    vvp_out = M2_SIM / "m2_sim.vvp"
    cmd = [
        iv, "-g2005", "-Wall",
        "-I", str(M1_RTL), "-I", str(M2_RTL), "-I", str(M2_TB),
        "-o", str(vvp_out),
        *[str(M1_RTL / f) for f in REUSED_M1_FILES],
        *[str(M2_RTL / f) for f in NEW_M2_FILES],
        str(M2_TB / "tb_superscalar_m2.v"),
    ]
    comp = subprocess.run(cmd, capture_output=True, text=True)
    if comp.returncode != 0:
        print(comp.stderr)
        return comp.returncode
    run = subprocess.run([vvp, str(vvp_out)], cwd=str(M2_SIM), capture_output=True, text=True)
    print(run.stdout)
    (M2_SIM / "m2_sim_results.log").write_text(run.stdout + run.stderr, encoding="utf-8")
    return run.returncode


if __name__ == "__main__":
    raise SystemExit(main())
