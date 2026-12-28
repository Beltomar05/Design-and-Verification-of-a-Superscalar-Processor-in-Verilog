#!/usr/bin/env python3
"""
Assemble and golden-ISS-verify all official ECE447 course-sheet benchmarks
using the verified M1 assembler/ISS (read-only import from asm_and_sim.py).

Outputs under SHARED_Mandatory_Test_Programs/benchmarks/:
  - sheet4_q1_dep12.hex
  - sheet4_q2_rename8_before.hex
  - sheet4_q2_rename8_after.hex
  - policy_b_mixed_latency.hex
  - bubble_sort_lec_unrenamed.hex
  - bubble_sort_lec_renamed.hex
  - array64_plain.hex
  - array64_unroll2.hex
  - array64_unroll4.hex
  - benchmarks_golden.json
"""

from __future__ import annotations

import json
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent  # SHARED_Mandatory_Test_Programs
M1_SCRIPTS = ROOT.parent / "M1_Specification_and_Scalar_Baseline" / "outputs" / "scripts"
sys.path.insert(0, str(M1_SCRIPTS))

from asm_and_sim import assemble, f32_to_bits, bits_to_f32, run_iss, s32, u32  # noqa: E402

OUT_DIR = ROOT / "benchmarks"


def write_hex(path: Path, words: list[int]) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    with path.open("w", encoding="utf-8", newline="\n") as f:
        for w in words:
            f.write(f"{u32(w):08X}\n")


def init_dmem_for_regs_prefix(init_int: dict[int, int], init_fp: dict[int, float]) -> tuple[str, dict[int, int]]:
    """Generate clean LW/FLW prologue using R15=0 as base pointer (dmem words 0..63 reserved for arrays -> use 200..)."""
    dmem: dict[int, int] = {}
    lines: list[str] = ["ADDI R15, R0, 800  # prologue base ptr (byte 800 = word 200)"]
    offset = 0
    for r, val in sorted(init_int.items()):
        widx = 200 + (offset // 4)
        dmem[widx] = u32(val)
        lines.append(f"LW   R{r}, {offset}(R15)")
        offset += 4
    for fidx, fval in sorted(init_fp.items()):
        widx = 200 + (offset // 4)
        dmem[widx] = f32_to_bits(fval)
        lines.append(f"FLW  F{fidx}, {offset}(R15)")
        offset += 4
    return "\n".join(lines), dmem


def build_all() -> dict:
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    results: dict = {}

    # ------------------------------------------------------------------
    # 1. Sheet 4 Q1 — 12-instruction dependency test (bijective mapping)
    #    Int: R0->R5, R16->R10, R20->R12; R1,R2,R3,R4,R6,R7,R8,R9,R14,R15 unchanged
    #    FP:  R5->F5, R10->F10, R12->F12, R14(fp)->F14, R11(fp)->F11, R7(fp)->F7
    #    (R15 temporarily freed for prologue only if needed; here R15 IS used in Q1 I7->I9,
    #     so use ADDI R13, R0, 800 because R13 is completely unused in Q1!)
    # ------------------------------------------------------------------
    q1_dmem: dict[int, int] = {}
    q1_init_int = {1: 10, 4: 6, 7: 3, 9: 5, 14: 20}
    q1_init_fp = {7: 2.5, 11: 4.0, 14: 1.5}
    q1_pro = ["ADDI R13, R0, 800"]
    off = 0
    for r, v in sorted(q1_init_int.items()):
        q1_dmem[200 + off // 4] = u32(v)
        q1_pro.append(f"LW   R{r}, {off}(R13)")
        off += 4
    for fr, fv in sorted(q1_init_fp.items()):
        q1_dmem[200 + off // 4] = f32_to_bits(fv)
        q1_pro.append(f"FLW  F{fr}, {off}(R13)")
        off += 4
    q1_body = """
        ADD  R4,  R4,  R7      # I1:  R4  <- R4 + R7        (6+3=9)
        FADD F5,  F14, F11     # I2:  F5  <- F14 f+ F11     (1.5+4.0=5.5)   [course R5]
        MULI R2,  R4,  2       # I3:  R2  <- R4 * 2         (9*2=18)
        ADDI R5,  R2,  -3      # I4:  R5  <- R2 - 3         (18-3=15)       [course R0]
        FADD F10, F5,  F7      # I5:  F10 <- F5 f+ F7       (5.5+2.5=8.0)   [course R10]
        ADDI R3,  R4,  -5      # I6:  R3  <- R4 - 5         (9-5=4)
        ADD  R15, R3,  R1      # I7:  R15 <- R3 + R1        (4+10=14)
        FMUL F12, F10, F5      # I8:  F12 <- F10 f* F5      (8.0*5.5=44.0)  [course R12]
        ADD  R10, R15, R9      # I9:  R10 <- R15 + R9       (14+5=19)       [course R16]
        ADD  R6,  R10, R9      # I10: R6  <- R10 + R9       (19+5=24)
        ADDI R8,  R14, 8       # I11: R8  <- R14 + 8        (20+8=28)
        ADDI R12, R8,  -1      # I12: R12 <- R8 - 1         (28-1=27)       [course R20]
        HALT
    """
    q1_words = assemble("\n".join(q1_pro) + "\n" + q1_body)
    q1_gold = run_iss(q1_words, q1_dmem)
    assert q1_gold["irf"][4] == 9 and q1_gold["irf"][2] == 18 and q1_gold["irf"][5] == 15
    assert q1_gold["irf"][3] == 4 and q1_gold["irf"][15] == 14 and q1_gold["irf"][10] == 19
    assert q1_gold["irf"][6] == 24 and q1_gold["irf"][8] == 28 and q1_gold["irf"][12] == 27
    assert q1_gold["frf"][5] == f32_to_bits(5.5)
    assert q1_gold["frf"][10] == f32_to_bits(8.0)
    assert q1_gold["frf"][12] == f32_to_bits(44.0)
    write_hex(OUT_DIR / "sheet4_q1_dep12.hex", q1_words)
    results["sheet4_q1_dep12"] = {
        "imem_words": len(q1_words),
        "instr_retired": q1_gold["instr_retired"],
        "init_int": q1_init_int,
        "init_fp": q1_init_fp,
        "final_irf": {f"R{r}": q1_gold["irf"][r] for r in (1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 12, 14, 15)},
        "final_frf_float": {f"F{r}": bits_to_f32(q1_gold["frf"][r]) for r in (5, 7, 10, 11, 12, 14)},
        "final_frf_hex": {f"F{r}": f"0x{q1_gold['frf'][r]:08X}" for r in (5, 7, 10, 11, 12, 14)},
    }

    # ------------------------------------------------------------------
    # 2. Sheet 4 Q2 — 8-instruction renaming test (before & after)
    #    Course writable R0 mapped to R4 (unused in Q2). R13, R14 kept verbatim!
    # ------------------------------------------------------------------
    q2_init_int = {1: 4, 2: 10, 3: 5, 4: 100, 10: 20}  # R4 represents course writable R0
    q2_pro, q2_dmem = init_dmem_for_regs_prefix(q2_init_int, {})
    q2_before = """
        ADDI R5,  R1,  3       # I1: R5  <- R1 + 3       (7)
        ADDI R7,  R5,  1       # I2: R7  <- R5 + 1       (8)
        ADD  R8,  R4,  R7      # I3: R8  <- R4 + R7      (108)  [reads course R0=R4]
        MULI R7,  R3,  2       # I4: R7  <- R3 * 2       (10)   [WAW I2, WAR I3]
        ADDI R11, R1,  7       # I5: R11 <- R1 + 7       (11)
        ADD  R12, R11, R10     # I6: R12 <- R11 + R10    (31)
        ADD  R6,  R12, R7      # I7: R6  <- R12 + R7     (41)   [reads I4's R7]
        ADDI R4,  R2,  66      # I8: R4  <- R2 + 66      (76)   [writes course R0=R4, WAR I3]
        HALT
    """
    q2_after = """
        ADDI R5,  R1,  3       # I1: R5  <- R1 + 3       (7)
        ADDI R7,  R5,  1       # I2: R7  <- R5 + 1       (8)
        ADD  R8,  R4,  R7      # I3: R8  <- R4 + R7      (108)  [reads course R0=R4]
        MULI R13, R3,  2       # I4: R13 <- R3 * 2       (10)   [R7 renamed to R13]
        ADDI R11, R1,  7       # I5: R11 <- R1 + 7       (11)
        ADD  R12, R11, R10     # I6: R12 <- R11 + R10    (31)
        ADD  R6,  R12, R13     # I7: R6  <- R12 + R13    (41)   [reads renamed R13]
        ADDI R14, R2,  66      # I8: R14 <- R2 + 66      (76)   [course R0 renamed to R14]
        HALT
    """
    q2b_words = assemble(q2_pro + "\n" + q2_before)
    q2a_words = assemble(q2_pro + "\n" + q2_after)
    q2b_gold = run_iss(q2b_words, q2_dmem)
    q2a_gold = run_iss(q2a_words, q2_dmem)
    # Semantic equivalence check across logical destinations
    assert q2b_gold["irf"][5] == q2a_gold["irf"][5] == 7
    assert q2b_gold["irf"][8] == q2a_gold["irf"][8] == 108
    assert q2b_gold["irf"][7] == q2a_gold["irf"][13] == 10   # latest R7
    assert q2a_gold["irf"][7] == 8                           # older R7 preserved in renamed version
    assert q2b_gold["irf"][11] == q2a_gold["irf"][11] == 11
    assert q2b_gold["irf"][12] == q2a_gold["irf"][12] == 31
    assert q2b_gold["irf"][6] == q2a_gold["irf"][6] == 41
    assert q2b_gold["irf"][4] == q2a_gold["irf"][14] == 76   # latest course R0
    write_hex(OUT_DIR / "sheet4_q2_rename8_before.hex", q2b_words)
    write_hex(OUT_DIR / "sheet4_q2_rename8_after.hex", q2a_words)
    results["sheet4_q2_rename8"] = {
        "imem_words_before": len(q2b_words),
        "imem_words_after": len(q2a_words),
        "instr_retired": q2b_gold["instr_retired"],
        "init_int": q2_init_int,
        "before_final_irf": {f"R{r}": q2b_gold["irf"][r] for r in (4, 5, 6, 7, 8, 11, 12)},
        "after_final_irf": {f"R{r}": q2a_gold["irf"][r] for r in (4, 5, 6, 7, 8, 11, 12, 13, 14)},
    }

    # ------------------------------------------------------------------
    # 3. Dedicated Policy B Mixed-Latency Test (FP 3-cyc + Int 1-cyc + LSU 2-cyc)
    # ------------------------------------------------------------------
    pb_dmem = {0: f32_to_bits(1.5), 1: f32_to_bits(2.25), 2: f32_to_bits(3.0), 3: f32_to_bits(9.5)}
    pb_asm = """
        ADDI R1, R0, 10
        ADDI R2, R0, 4
        ADDI R10, R0, 0
        FLW  F0, 0(R10)        # F0 = 1.5
        FLW  F1, 4(R10)        # F1 = 2.25
        FLW  F2, 8(R10)        # F2 = 3.0
        FADD F3, F0, F1        # older, 3-cycle FP ALU -> 3.75
        ADD  R3, R1, R2        # younger independent, 1-cycle Int ALU -> 14 (completes BEFORE FADD under Policy B!)
        SUB  R4, R1, R2        # younger independent, 1-cycle Int ALU -> 6  (completes BEFORE FADD under Policy B!)
        MUL  R5, R3, R4        # 14 * 6 = 84
        FMUL F5, F3, F2        # depends on F3 (RAW) -> 11.25
        FADD F6, F0, F1        # writes F6 (3.75) -> WAW with next FLW F6
        FLW  F6, 12(R10)       # overwrites F6 with 9.5 (Policy B must protect WAW!)
        FSW  F5, 16(R10)       # word 4 = 11.25
        FSW  F6, 20(R10)       # word 5 = 9.5
        HALT
    """
    pb_words = assemble(pb_asm)
    pb_gold = run_iss(pb_words, pb_dmem)
    assert pb_gold["irf"][3] == 14 and pb_gold["irf"][4] == 6 and pb_gold["irf"][5] == 84
    assert pb_gold["frf"][3] == f32_to_bits(3.75)
    assert pb_gold["frf"][5] == f32_to_bits(11.25)
    assert pb_gold["frf"][6] == f32_to_bits(9.5)
    write_hex(OUT_DIR / "policy_b_mixed_latency.hex", pb_words)
    results["policy_b_mixed_latency"] = {
        "imem_words": len(pb_words),
        "instr_retired": pb_gold["instr_retired"],
        "final_irf": {f"R{r}": pb_gold["irf"][r] for r in (1, 2, 3, 4, 5, 10)},
        "final_frf_float": {f"F{r}": bits_to_f32(pb_gold["frf"][r]) for r in (0, 1, 2, 3, 5, 6)},
    }

    # ------------------------------------------------------------------
    # 4. Bubble-Sort Benchmark (4-SuperScalar Processors.pdf Slides 20-25)
    #    8-element array: [42, 7, 19, 3, 88, 12, 55, 1]
    # ------------------------------------------------------------------
    bs_init_vals = [42, 7, 19, 3, 88, 12, 55, 1]
    bs_dmem = {i: v for i, v in enumerate(bs_init_vals)}
    bs_unrenamed = """
        ADDI R10, R0, 7        # outer pass counter (N-1 = 7)
    OUTER:
        ADDI R6, R0, 0         # r6 = i
        ADDI R4, R0, 7         # r4 = last
        ADDI R7, R0, 0         # r7 = &a[0]
    L2:
        ADDI R3, R7, 0         # BB1 I1: move r3, r7
        LW   R8, 0(R3)         # BB1 I2: load r8, (r3)      [a[i]]
        ADDI R3, R3, 4         # BB1 I3: add  r3, r3, #4    [WAW I1, WAR I2]
        LW   R9, 0(R3)         # BB1 I4: load r9, (r3)      [a[i+1]]
        BLT  R8, R9, L3        # BB1 I5: ble  r8, r9, L3 (part 1: <)
        BEQ  R8, R9, L3        # BB1 I5: ble  r8, r9, L3 (part 2: ==)
        ADDI R3, R7, 0         # BB2 I1: move r3, r7
        SW   R9, 0(R3)         # BB2 I2: store r9, (r3)     [a[i] := r9]
        ADDI R3, R3, 4         # BB2 I3: add  r3, r3, #4
        SW   R8, 0(R3)         # BB2 I4: store r8, (r3)     [a[i+1] := r8]
        ADDI R5, R5, 1         # BB2 I5: change++
    L3:
        ADDI R6, R6, 1         # BB3 I1: i++
        ADDI R7, R7, 4         # BB3 I2: r7 := r7 + 4
        BLT  R6, R4, L2        # BB3 I3: blt r6, r4, L2
        ADDI R10, R10, -1      # outer--
        BNE  R10, R0, OUTER
        HALT
    """
    bs_renamed = """
        ADDI R10, R0, 7        # outer pass counter (N-1 = 7)
    OUTER:
        ADDI R6, R0, 0         # r6 = i
        ADDI R4, R0, 7         # r4 = last
        ADDI R7, R0, 0         # r7 = &a[0]
    L2:
        ADDI R1, R7, 0         # BB1 I1 (Slide 25): move r1, r7
        LW   R8, 0(R1)         # BB1 I2 (Slide 25): load r8, (r1)
        ADDI R2, R1, 4         # BB1 I3 (Slide 25): add  r2, r1, #4  (no WAW/WAR on r3!)
        LW   R9, 0(R2)         # BB1 I4 (Slide 25): load r9, (r2)
        BLT  R8, R9, L3        # BB1 I5: ble r8, r9, L3 (part 1)
        BEQ  R8, R9, L3        # BB1 I5: ble r8, r9, L3 (part 2)
        ADDI R3, R7, 0         # BB2 I1: move r3, r7
        SW   R9, 0(R3)         # BB2 I2: store r9, (r3)
        ADDI R3, R3, 4         # BB2 I3: add r3, r3, #4
        SW   R8, 0(R3)         # BB2 I4: store r8, (r3)
        ADDI R5, R5, 1         # BB2 I5: change++
    L3:
        ADDI R6, R6, 1         # BB3 I1: i++
        ADDI R7, R7, 4         # BB3 I2: r7 := r7 + 4
        BLT  R6, R4, L2        # BB3 I3: blt r6, r4, L2
        ADDI R10, R10, -1      # outer--
        BNE  R10, R0, OUTER
        HALT
    """
    bsu_words = assemble(bs_unrenamed)
    bsr_words = assemble(bs_renamed)
    bsu_gold = run_iss(bsu_words, bs_dmem, max_steps=10000)
    bsr_gold = run_iss(bsr_words, bs_dmem, max_steps=10000)
    sorted_u = [bsu_gold["dmem_nonzero"][i] for i in range(8)]
    sorted_r = [bsr_gold["dmem_nonzero"][i] for i in range(8)]
    assert sorted_u == sorted_r == sorted(bs_init_vals)
    assert bsu_gold["irf"][5] == bsr_gold["irf"][5]  # identical swap count (inversions = 18)
    write_hex(OUT_DIR / "bubble_sort_lec_unrenamed.hex", bsu_words)
    write_hex(OUT_DIR / "bubble_sort_lec_renamed.hex", bsr_words)
    results["bubble_sort_lec"] = {
        "init_array": bs_init_vals,
        "sorted_array": sorted_u,
        "swap_count_r5": bsu_gold["irf"][5],
        "imem_words": len(bsu_words),
        "instr_retired": bsu_gold["instr_retired"],
        "branches": bsu_gold["branches"],
        "taken_branches": bsu_gold["taken_branches"],
    }

    # ------------------------------------------------------------------
    # 5. Array Loop Benchmark — 64 FP elements: plain, unrolled x2, unrolled x4
    #    Downward traversal matching VLIW lecture & Sheet 4 Q4 (BGEZ R1, LOOP)
    #    NOTE: In unrolled x4, F16 does not exist in F0..F15, so F15 replaces F16!
    # ------------------------------------------------------------------
    arr_init = [float(i + 1) * 0.5 for i in range(64)]  # 0.5, 1.0, ..., 32.0 (exact in binary32)
    arr_dmem = {i: f32_to_bits(v) for i, v in enumerate(arr_init)}
    arr_dmem[200] = f32_to_bits(2.5)  # scalar s = 2.5 at byte addr 800

    arr_plain = """
        ADDI R2, R0, 800       # address of scalar s = 2.5
        FLW  F2, 0(R2)         # F2 = s = 2.5
        ADDI R1, R0, 252       # R1 = &x[63] (63 * 4)
    LOOP:
        FLW  F0, 0(R1)
        FADD F4, F0, F2
        FSW  F4, 0(R1)
        ADDI R1, R1, -4
        BGEZ R1, LOOP
        HALT
    """
    arr_x2 = """
        ADDI R2, R0, 800
        FLW  F2, 0(R2)
        ADDI R1, R0, 252       # 64 elements / 2 = 32 iterations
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
    """
    arr_x4 = """
        ADDI R2, R0, 800
        FLW  F2, 0(R2)
        ADDI R1, R0, 252       # 64 elements / 4 = 16 iterations
    LOOP:
        FLW  F0, 0(R1)
        FLW  F6, -4(R1)
        FLW  F10, -8(R1)
        FLW  F14, -12(R1)
        FADD F4, F0, F2
        FADD F8, F6, F2
        FADD F12, F10, F2
        FADD F15, F14, F2      # F15 used in place of Q4's F16 (F0..F15 limit)
        FSW  F4, 0(R1)
        FSW  F8, -4(R1)
        FSW  F12, -8(R1)
        FSW  F15, -12(R1)
        ADDI R1, R1, -16
        BGEZ R1, LOOP
        HALT
    """
    for label, src in (("array64_plain", arr_plain), ("array64_unroll2", arr_x2), ("array64_unroll4", arr_x4)):
        words = assemble(src)
        gold = run_iss(words, arr_dmem, max_steps=10000)
        for i in range(64):
            exp_bits = f32_to_bits(arr_init[i] + 2.5)
            assert gold["dmem_nonzero"][i] == exp_bits, f"{label} elem {i} mismatch"
        write_hex(OUT_DIR / f"{label}.hex", words)
        results[label] = {
            "imem_words": len(words),
            "instr_retired": gold["instr_retired"],
            "branches": gold["branches"],
            "taken_branches": gold["taken_branches"],
            "sample_elem0": bits_to_f32(gold["dmem_nonzero"][0]),
            "sample_elem63": bits_to_f32(gold["dmem_nonzero"][63]),
        }

    with (OUT_DIR / "benchmarks_golden.json").open("w", encoding="utf-8", newline="\n") as f:
        json.dump(results, f, indent=2)
    return results


if __name__ == "__main__":
    res = build_all()
    print(f"Built and golden-ISS-verified {len(res)} benchmark entries:")
    for k, v in res.items():
        print(f"  [GOLDEN OK] {k:26s} -> {v}")
