#!/usr/bin/env python3
"""
ECE447-RISC32 Two-Pass Assembler, Bit-Exact Golden ISS, and M1 Test Generator.

Matches M1_Specification_and_Scalar_Baseline/outputs/rtl/*.v bit-for-bit,
including simplified IEEE-754 binary32 rounding/saturation in alu_fp.v.
"""

from __future__ import annotations

import json
import re
import struct
from pathlib import Path
from typing import Dict, List, Tuple

ROOT = Path(__file__).resolve().parent.parent  # M1_.../outputs
PROG_DIR = ROOT / "programs"
TB_DIR = ROOT / "tb"

# Opcodes
OP_NOP  = 0x00
OP_R    = 0x01
OP_ADDI = 0x02
OP_MULI = 0x03
OP_FPR  = 0x04
OP_LW   = 0x08
OP_SW   = 0x09
OP_FLW  = 0x0A
OP_FSW  = 0x0B
OP_BEQ  = 0x10
OP_BNE  = 0x11
OP_BGEZ = 0x12
OP_BLT  = 0x13
OP_JMP  = 0x18
OP_HALT = 0x3F

R_FUNCTS = {
    "ADD":  0x00,
    "SUB":  0x01,
    "AND":  0x02,
    "OR":   0x03,
    "XOR":  0x04,
    "SLL":  0x05,
    "SRL":  0x06,
    "SRA":  0x07,
    "SLLI": 0x08,
    "SRLI": 0x09,
    "SRAI": 0x0A,
    "SLT":  0x0B,
    "MUL":  0x10,
}

FP_FUNCTS = {
    "FADD": 0x00,
    "FSUB": 0x01,
    "FMUL": 0x02,
}

INSTR_NOP  = 0x0000_0000
INSTR_HALT = 0xFC00_0000


def u32(x: int) -> int:
    return x & 0xFFFF_FFFF


def s32(x: int) -> int:
    x &= 0xFFFF_FFFF
    return x - 0x1_0000_0000 if x & 0x8000_0000 else x


def sext(val: int, bits: int) -> int:
    mask = (1 << bits) - 1
    val &= mask
    sign = 1 << (bits - 1)
    return val - (1 << bits) if val & sign else val


def f32_to_bits(val: float) -> int:
    return struct.unpack("<I", struct.pack("<f", float(val)))[0]


def bits_to_f32(bits: int) -> float:
    return struct.unpack("<f", struct.pack("<I", u32(bits)))[0]


def fp32_alu(a: int, b: int, fp_op: str) -> int:
    """Bit-exact replica of rtl/alu_fp.v (normalized+zero, round toward zero)."""
    a = u32(a)
    b = u32(b)
    sa = (a >> 31) & 1
    ea = (a >> 23) & 0xFF
    fa = a & 0x7FFFFF
    sb = (b >> 31) & 1
    eb = (b >> 23) & 0xFF
    fb = b & 0x7FFFFF

    eff_sb = (sb ^ 1) if fp_op == "FSUB" else sb
    za = ea == 0
    zb = eb == 0
    ma = 0 if za else ((1 << 23) | fa)
    mb = 0 if zb else ((1 << 23) | fb)

    if fp_op == "FMUL":
        if za or zb:
            return 0
        res_s = sa ^ sb
        prod = ma * mb
        if (prod >> 47) & 1:
            mul_m = (prod >> 24) & 0xFFFFFF
            raw_e = ea + eb + 1 - 127
        else:
            mul_m = (prod >> 23) & 0xFFFFFF
            raw_e = ea + eb - 127
        if raw_e <= 0:
            return 0
        if raw_e >= 255:
            return (res_s << 31) | (0xFE << 23) | 0x7FFFFF
        return (res_s << 31) | (raw_e << 23) | (mul_m & 0x7FFFFF)

    # FADD / FSUB
    if za and zb:
        return 0
    if za:
        return (eff_sb << 31) | (eb << 23) | fb
    if zb:
        return (sa << 31) | (ea << 23) | fa

    if (ea > eb) or (ea == eb and ma >= mb):
        big_s, big_e, big_m = sa, ea, ma
        sml_s, sml_e, sml_m = eff_sb, eb, mb
    else:
        big_s, big_e, big_m = eff_sb, eb, mb
        sml_s, sml_e, sml_m = sa, ea, ma

    diff_e = big_e - sml_e
    aligned_sml = 0 if diff_e >= 24 else (sml_m >> diff_e)
    res_s = big_s

    if big_s == sml_s:
        sum_m = big_m + aligned_sml
        if (sum_m >> 24) & 1:
            norm_m = sum_m >> 1
            norm_e = big_e + 1
        else:
            norm_m = sum_m
            norm_e = big_e
        if norm_e >= 255:
            return (res_s << 31) | (0xFE << 23) | 0x7FFFFF
        return (res_s << 31) | (norm_e << 23) | (norm_m & 0x7FFFFF)
    else:
        diff_m = big_m - aligned_sml
        if diff_m == 0:
            return 0
        lz = 0
        for i in range(23, -1, -1):
            if (diff_m >> i) & 1:
                lz = 23 - i
                break
        norm_m = (diff_m << lz) & 0xFFFFFF
        if big_e > lz:
            norm_e = big_e - lz
            return (res_s << 31) | (norm_e << 23) | (norm_m & 0x7FFFFF)
        return 0


def parse_reg(tok: str, expected_fp: bool = False) -> int:
    t = tok.strip().upper()
    prefix = "F" if expected_fp else "R"
    if not t.startswith(prefix):
        raise ValueError(f"Expected {prefix} register, got '{tok}'")
    idx = int(t[1:])
    if not (0 <= idx <= 15):
        raise ValueError(f"Register out of range 0..15: '{tok}'")
    return idx


def parse_imm(tok: str) -> int:
    return int(tok.strip(), 0)


def check_signed_range(val: int, bits: int, ctx: str) -> int:
    lo = -(1 << (bits - 1))
    hi = (1 << (bits - 1)) - 1
    if not (lo <= val <= hi):
        raise ValueError(f"Immediate {val} out of signed {bits}-bit range [{lo}, {hi}] in {ctx}")
    return val & ((1 << bits) - 1)


def parse_mem_operand(tok: str) -> Tuple[int, int]:
    m = re.fullmatch(r"\s*([^()]+)\(\s*([Rr]\d+)\s*\)\s*", tok)
    if not m:
        raise ValueError(f"Invalid memory operand '{tok}', expected imm(Rbase)")
    return parse_imm(m.group(1)), parse_reg(m.group(2), expected_fp=False)


def assemble(source: str) -> List[int]:
    """Two-pass assembler for ECE447-RISC32."""
    cleaned: List[Tuple[int, str]] = []
    labels: Dict[str, int] = {}
    pc = 0

    for lineno, raw in enumerate(source.splitlines(), start=1):
        line = re.split(r"[#;]", raw, maxsplit=1)[0].strip()
        if not line:
            continue
        while ":" in line:
            lbl, rest = line.split(":", 1)
            lbl = lbl.strip()
            if not re.fullmatch(r"[A-Za-z_][A-Za-z0-9_]*", lbl):
                raise ValueError(f"Line {lineno}: invalid label '{lbl}'")
            if lbl in labels:
                raise ValueError(f"Line {lineno}: duplicate label '{lbl}'")
            labels[lbl] = pc
            line = rest.strip()
        if not line:
            continue
        cleaned.append((lineno, line))
        pc += 4

    words: List[int] = []
    for idx, (lineno, line) in enumerate(cleaned):
        cur_pc = idx * 4
        parts = re.split(r"[\s,]+", line.strip())
        mnem = parts[0].upper()
        args = parts[1:]

        try:
            if mnem == "NOP":
                words.append(INSTR_NOP)
            elif mnem == "HALT":
                words.append(INSTR_HALT)
            elif mnem == "LI":
                rd = parse_reg(args[0])
                imm = check_signed_range(parse_imm(args[1]), 18, line)
                words.append((OP_ADDI << 26) | (rd << 22) | (0 << 18) | imm)
            elif mnem in ("SLLI", "SRLI", "SRAI"):
                rd = parse_reg(args[0])
                rs1 = parse_reg(args[1])
                shamt = parse_imm(args[2])
                if not (0 <= shamt <= 31):
                    raise ValueError(f"shamt {shamt} out of range 0..31")
                words.append((OP_R << 26) | (rd << 22) | (rs1 << 18) | (R_FUNCTS[mnem] << 8) | shamt)
            elif mnem in R_FUNCTS:
                rd = parse_reg(args[0])
                rs1 = parse_reg(args[1])
                rs2 = parse_reg(args[2])
                words.append((OP_R << 26) | (rd << 22) | (rs1 << 18) | (rs2 << 14) | (R_FUNCTS[mnem] << 8))
            elif mnem in ("ADDI", "MULI"):
                op = OP_ADDI if mnem == "ADDI" else OP_MULI
                rd = parse_reg(args[0])
                rs1 = parse_reg(args[1])
                imm = check_signed_range(parse_imm(args[2]), 18, line)
                words.append((op << 26) | (rd << 22) | (rs1 << 18) | imm)
            elif mnem in FP_FUNCTS:
                fd = parse_reg(args[0], expected_fp=True)
                fs1 = parse_reg(args[1], expected_fp=True)
                fs2 = parse_reg(args[2], expected_fp=True)
                words.append((OP_FPR << 26) | (fd << 22) | (fs1 << 18) | (fs2 << 14) | (FP_FUNCTS[mnem] << 8))
            elif mnem in ("LW", "FLW"):
                op = OP_LW if mnem == "LW" else OP_FLW
                rd = parse_reg(args[0], expected_fp=(mnem == "FLW"))
                off, rs1 = parse_mem_operand(args[1])
                imm = check_signed_range(off, 18, line)
                words.append((op << 26) | (rd << 22) | (rs1 << 18) | imm)
            elif mnem in ("SW", "FSW"):
                op = OP_SW if mnem == "SW" else OP_FSW
                rs2 = parse_reg(args[0], expected_fp=(mnem == "FSW"))
                off, rs1 = parse_mem_operand(args[1])
                imm = check_signed_range(off, 14, line)
                words.append((op << 26) | (rs1 << 18) | (rs2 << 14) | imm)
            elif mnem in ("BEQ", "BNE", "BLT"):
                op = {"BEQ": OP_BEQ, "BNE": OP_BNE, "BLT": OP_BLT}[mnem]
                rs1 = parse_reg(args[0])
                rs2 = parse_reg(args[1])
                target = labels[args[2]] if args[2] in labels else parse_imm(args[2])
                delta_bytes = target - (cur_pc + 4)
                if delta_bytes % 4 != 0:
                    raise ValueError(f"Unaligned branch target in '{line}'")
                imm = check_signed_range(delta_bytes // 4, 14, line)
                words.append((op << 26) | (rs1 << 18) | (rs2 << 14) | imm)
            elif mnem == "BGEZ":
                rs1 = parse_reg(args[0])
                target = labels[args[1]] if args[1] in labels else parse_imm(args[1])
                delta_bytes = target - (cur_pc + 4)
                if delta_bytes % 4 != 0:
                    raise ValueError(f"Unaligned branch target in '{line}'")
                imm = check_signed_range(delta_bytes // 4, 14, line)
                words.append((OP_BGEZ << 26) | (rs1 << 18) | imm)
            elif mnem == "JMP":
                target = labels[args[0]] if args[0] in labels else parse_imm(args[0])
                delta_bytes = target - (cur_pc + 4)
                if delta_bytes % 4 != 0:
                    raise ValueError(f"Unaligned jump target in '{line}'")
                imm = check_signed_range(delta_bytes // 4, 22, line)
                words.append((OP_JMP << 26) | imm)
            else:
                raise ValueError(f"Unknown mnemonic '{mnem}'")
        except Exception as exc:
            raise ValueError(f"Line {lineno} ('{line}'): {exc}") from exc

    return words


def run_iss(
    imem_words: List[int],
    init_dmem: Dict[int, int] | None = None,
    max_steps: int = 5000,
) -> Dict:
    """Golden architectural ISS matching ECE447-RISC32 specification."""
    irf = [0] * 16
    frf = [0] * 16
    dmem = [0] * 1024
    if init_dmem:
        for widx, val in init_dmem.items():
            dmem[widx] = u32(val)

    pc = 0
    steps = 0
    halted = False
    branches = 0
    taken_branches = 0

    while steps < max_steps:
        widx = pc >> 2
        instr = imem_words[widx] if 0 <= widx < len(imem_words) else INSTR_NOP
        opcode = (instr >> 26) & 0x3F
        rd = (instr >> 22) & 0xF
        rs1 = (instr >> 18) & 0xF
        rs2 = (instr >> 14) & 0xF
        funct = (instr >> 8) & 0x3F
        shamt = instr & 0x1F
        imm18 = sext(instr & 0x3FFFF, 18)
        imm14 = sext(instr & 0x3FFF, 14)
        imm22 = sext(instr & 0x3FFFFF, 22)

        next_pc = pc + 4

        if opcode == OP_NOP:
            pass
        elif opcode == OP_HALT:
            halted = True
            break
        elif opcode == OP_R:
            a = u32(irf[rs1])
            b = u32(irf[rs2])
            if funct == 0x00:
                res = u32(a + b)
            elif funct == 0x01:
                res = u32(a - b)
            elif funct == 0x02:
                res = u32(a & b)
            elif funct == 0x03:
                res = u32(a | b)
            elif funct == 0x04:
                res = u32(a ^ b)
            elif funct == 0x05:
                res = u32(a << (b & 31))
            elif funct == 0x06:
                res = u32(a >> (b & 31))
            elif funct == 0x07:
                res = u32(s32(a) >> (b & 31))
            elif funct == 0x08:
                res = u32(a << shamt)
            elif funct == 0x09:
                res = u32(a >> shamt)
            elif funct == 0x0A:
                res = u32(s32(a) >> shamt)
            elif funct == 0x0B:
                res = 1 if s32(a) < s32(b) else 0
            elif funct == 0x10:
                res = u32(a * b)
            else:
                res = 0
            if rd != 0:
                irf[rd] = res
        elif opcode == OP_ADDI:
            if rd != 0:
                irf[rd] = u32(irf[rs1] + imm18)
        elif opcode == OP_MULI:
            if rd != 0:
                irf[rd] = u32(irf[rs1] * imm18)
        elif opcode == OP_FPR:
            fp_op = {0: "FADD", 1: "FSUB", 2: "FMUL"}[funct]
            frf[rd] = fp32_alu(frf[rs1], frf[rs2], fp_op)
        elif opcode == OP_LW:
            addr = u32(irf[rs1] + imm18)
            val = dmem[addr >> 2] if (addr >> 2) < len(dmem) else 0
            if rd != 0:
                irf[rd] = u32(val)
        elif opcode == OP_SW:
            addr = u32(irf[rs1] + imm14)
            if (addr >> 2) < len(dmem):
                dmem[addr >> 2] = u32(irf[rs2])
        elif opcode == OP_FLW:
            addr = u32(irf[rs1] + imm18)
            frf[rd] = u32(dmem[addr >> 2] if (addr >> 2) < len(dmem) else 0)
        elif opcode == OP_FSW:
            addr = u32(irf[rs1] + imm14)
            if (addr >> 2) < len(dmem):
                dmem[addr >> 2] = u32(frf[rs2])
        elif opcode == OP_BEQ:
            branches += 1
            if irf[rs1] == irf[rs2]:
                next_pc = u32(pc + 4 + (imm14 << 2))
                taken_branches += 1
        elif opcode == OP_BNE:
            branches += 1
            if irf[rs1] != irf[rs2]:
                next_pc = u32(pc + 4 + (imm14 << 2))
                taken_branches += 1
        elif opcode == OP_BGEZ:
            branches += 1
            if s32(irf[rs1]) >= 0:
                next_pc = u32(pc + 4 + (imm14 << 2))
                taken_branches += 1
        elif opcode == OP_BLT:
            branches += 1
            if s32(irf[rs1]) < s32(irf[rs2]):
                next_pc = u32(pc + 4 + (imm14 << 2))
                taken_branches += 1
        elif opcode == OP_JMP:
            next_pc = u32(pc + 4 + (imm22 << 2))
        else:
            raise ValueError(f"ISS hit illegal opcode 0x{opcode:02X} at PC=0x{pc:08X}")

        irf[0] = 0
        pc = next_pc
        steps += 1

    if not halted:
        raise RuntimeError(f"ISS did not reach HALT within {max_steps} steps (PC=0x{pc:08X})")

    modified_dmem = {i: dmem[i] for i in range(len(dmem)) if dmem[i] != 0}
    return {
        "irf": irf,
        "frf": frf,
        "dmem_nonzero": modified_dmem,
        "instr_retired": steps,
        "branches": branches,
        "taken_branches": taken_branches,
    }


def build_tests() -> List[Dict]:
    tests = [
        {
            "name": "test1_alu_basic",
            "desc": "All integer ALU, shift, MUL/MULI, SLT, and R0 immutability",
            "init_dmem": {},
            "check_stall_data": False,
            "check_stall_branch": False,
            "asm": """
                ADDI R1, R0, 12
                ADDI R2, R0, -4
                ADD  R3, R1, R2      # 8
                SUB  R4, R1, R2      # 16
                AND  R5, R1, R2      # 12 & -4 = 12
                OR   R6, R1, R2      # 12 | -4 = -4
                XOR  R7, R1, R2      # 12 ^ -4 = -16
                ADDI R8, R0, 2
                SLL  R9, R1, R8      # 48
                SRL  R10, R2, R8     # logical right shift of 0xFFFFFFFC by 2 = 0x3FFFFFFF
                SRA  R11, R2, R8     # arithmetic right shift of -4 by 2 = -1
                SLLI R12, R1, 3      # 96
                SRLI R13, R2, 4      # 0x0FFFFFFF
                SRAI R14, R2, 1      # -2
                SLT  R15, R2, R1     # 1 (-4 < 12)
                MUL  R3, R1, R4      # 192
                MULI R4, R1, -3      # -36
                ADDI R0, R0, 999     # MUST remain 0
                HALT
            """,
        },
        {
            "name": "test2_forwarding_chains",
            "desc": "EX->EX, MEM->EX, WB->ID forwarding and back-to-back SW forwarding",
            "init_dmem": {},
            "check_stall_data": False,
            "check_stall_branch": False,
            "asm": """
                ADDI R1, R0, 10
                ADD  R2, R1, R1      # EX->EX (20)
                ADD  R3, R2, R1      # EX->EX (R2) + MEM->EX (R1) = 30
                ADD  R4, R3, R2      # EX->EX (R3) + MEM->EX (R2) = 50
                SUB  R5, R4, R1      # EX->EX (R4) + WB->ID (R1) = 40
                ADDI R6, R0, 64      # base byte addr (word 16)
                SW   R5, 0(R6)       # EX->EX store data forward? R5 is 1 cycle earlier -> MEM->EX
                ADD  R7, R5, R4      # 90
                SW   R7, 4(R6)       # EX->EX store data forward (R7)
                HALT
            """,
        },
        {
            "name": "test3_load_use_hazard",
            "desc": "Mandatory load-use stall followed by dependent ALU & store",
            "init_dmem": {0: 100, 1: 23, 2: 7},
            "check_stall_data": True,
            "check_stall_branch": False,
            "asm": """
                ADDI R1, R0, 0
                LW   R2, 0(R1)       # 100
                ADD  R3, R2, R2      # MUST stall 1 cycle (load-use) -> 200
                LW   R4, 4(R1)       # 23
                ADDI R5, R4, 17      # MUST stall 1 cycle (load-use) -> 40
                ADD  R6, R3, R5      # 240
                SW   R6, 12(R1)      # word 3 = 240
                LW   R7, 8(R1)       # 7
                SW   R7, 16(R1)      # load-to-store-data dependency -> stall 1 cycle, word 4 = 7
                HALT
            """,
        },
        {
            "name": "test4_fp_unit",
            "desc": "FLW, FADD, FSUB, FMUL, FP forwarding, FP load-use, F0 writable, FSW",
            "init_dmem": {
                0: f32_to_bits(1.5),
                1: f32_to_bits(2.25),
                2: f32_to_bits(1.25),
                3: f32_to_bits(3.0),
            },
            "check_stall_data": True,
            "check_stall_branch": False,
            "asm": """
                ADDI R1, R0, 0
                FLW  F0, 0(R1)       # F0 = 1.5 (writable!)
                FLW  F1, 4(R1)       # F1 = 2.25
                FADD F2, F0, F1      # FP load-use stall -> 3.75
                FLW  F3, 8(R1)       # F3 = 1.25
                FSUB F4, F2, F3      # 3.75 - 1.25 = 2.5
                FLW  F5, 12(R1)      # F5 = 3.0
                FMUL F6, F4, F5      # 2.5 * 3.0 = 7.5
                FADD F7, F6, F0      # 7.5 + 1.5 = 9.0
                FSW  F6, 16(R1)      # word 4 = 7.5
                FSW  F7, 20(R1)      # word 5 = 9.0
                HALT
            """,
        },
        {
            "name": "test5_branches_and_flush",
            "desc": "BEQ/BNE/BGEZ/BLT taken & not-taken, JMP, shadow-slot poison & HALT flush",
            "init_dmem": {},
            "check_stall_data": False,
            "check_stall_branch": True,
            "asm": """
                ADDI R1, R0, 5
                ADDI R2, R0, 5
                ADDI R3, R0, -2
                BEQ  R1, R2, L_EQ    # TAKEN -> must flush HALT and poison!
                HALT                 # WRONG PATH shadow 1 (must be flushed!)
                ADDI R10, R0, 999    # WRONG PATH shadow 2 (must be flushed!)
            L_EQ:
                ADDI R4, R0, 1       # executed
                BEQ  R1, R3, L_BAD   # NOT taken
                ADDI R5, R0, 2       # executed
                BNE  R1, R3, L_NE    # TAKEN
                ADDI R11, R0, 888    # flushed
                ADDI R12, R0, 777    # flushed
            L_NE:
                BGEZ R3, L_BAD       # NOT taken (-2 < 0)
                BGEZ R1, L_GE        # TAKEN (5 >= 0)
                ADDI R13, R0, 666    # flushed
                NOP
            L_GE:
                BLT  R3, R1, L_LT    # TAKEN (-2 < 5)
                ADDI R14, R0, 555    # flushed
                NOP
            L_LT:
                BLT  R1, R3, L_BAD   # NOT taken
                JMP  L_DONE          # TAKEN
                ADDI R15, R0, 444    # flushed
                NOP
            L_BAD:
                ADDI R9, R0, 1234    # must stay 0
            L_DONE:
                ADDI R6, R0, 42
                HALT
            """,
        },
        {
            "name": "test6_array_add_16",
            "desc": "Array loop x[i] = x[i] + s over 16 elements (M4 64-element foundation)",
            "init_dmem": {i: (i + 1) * 10 for i in range(16)},
            "check_stall_data": True,
            "check_stall_branch": True,
            "asm": """
                ADDI R1, R0, 0       # byte ptr
                ADDI R2, R0, 64      # end byte ptr (16 * 4)
                ADDI R3, R0, 7       # scalar s = 7
            LOOP:
                LW   R4, 0(R1)
                ADD  R4, R4, R3      # x[i] + 7
                SW   R4, 0(R1)
                ADDI R1, R1, 4
                BLT  R1, R2, LOOP
                HALT
            """,
        },
        {
            "name": "test7_bubble_sort_inner",
            "desc": "Bubble-sort compare-and-swap over 6-element unsorted array",
            "init_dmem": {0: 42, 1: 7, 2: 19, 3: 3, 4: 88, 5: 12},
            "check_stall_data": True,
            "check_stall_branch": True,
            "asm": """
                ADDI R10, R0, 5      # outer pass count (N-1)
            OUTER:
                ADDI R1, R0, 0       # inner byte ptr
                ADDI R2, R0, 20      # (N-1)*4 = 20
            INNER:
                LW   R3, 0(R1)       # a[i]
                LW   R4, 4(R1)       # a[i+1]
                BLT  R3, R4, NOSWAP  # if a[i] < a[i+1], skip swap
                BEQ  R3, R4, NOSWAP
                SW   R4, 0(R1)
                SW   R3, 4(R1)
            NOSWAP:
                ADDI R1, R1, 4
                BLT  R1, R2, INNER
                ADDI R10, R10, -1
                BNE  R10, R0, OUTER
                HALT
            """,
        },
    ]
    return tests


def write_hex(path: Path, words: List[int]) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    with path.open("w", encoding="utf-8") as f:
        for w in words:
            f.write(f"{u32(w):08X}\n")


def generate_all() -> Dict:
    PROG_DIR.mkdir(parents=True, exist_ok=True)
    TB_DIR.mkdir(parents=True, exist_ok=True)

    tests = build_tests()
    summary = {}
    vh_lines = [
        "// Auto-generated by outputs/scripts/asm_and_sim.py -- DO NOT EDIT MANUALLY",
        "// Contains assembled programs, initial DMEM, and bit-exact golden expectations.",
        "",
    ]

    for idx, t in enumerate(tests, start=1):
        name = t["name"]
        imem_words = assemble(t["asm"])
        gold = run_iss(imem_words, t["init_dmem"])

        # Sanity assertions directly on golden model
        if name == "test1_alu_basic":
            assert gold["irf"][0] == 0
            assert gold["irf"][3] == 192
            assert s32(gold["irf"][4]) == -36
            assert gold["irf"][15] == 1
        elif name == "test2_forwarding_chains":
            assert gold["dmem_nonzero"][16] == 40
            assert gold["dmem_nonzero"][17] == 90
        elif name == "test3_load_use_hazard":
            assert gold["dmem_nonzero"][3] == 240
            assert gold["dmem_nonzero"][4] == 7
        elif name == "test4_fp_unit":
            assert gold["frf"][0] == f32_to_bits(1.5)
            assert gold["frf"][2] == f32_to_bits(3.75)
            assert gold["frf"][4] == f32_to_bits(2.5)
            assert gold["frf"][6] == f32_to_bits(7.5)
            assert gold["frf"][7] == f32_to_bits(9.0)
        elif name == "test5_branches_and_flush":
            assert gold["irf"][4] == 1 and gold["irf"][5] == 2 and gold["irf"][6] == 42
            for poison_reg in (9, 10, 11, 12, 13, 14, 15):
                assert gold["irf"][poison_reg] == 0, f"Poison R{poison_reg} written!"
        elif name == "test6_array_add_16":
            for i in range(16):
                assert gold["dmem_nonzero"][i] == (i + 1) * 10 + 7
        elif name == "test7_bubble_sort_inner":
            sorted_vals = [gold["dmem_nonzero"][i] for i in range(6)]
            assert sorted_vals == [3, 7, 12, 19, 42, 88], f"Bad sort: {sorted_vals}"

        write_hex(PROG_DIR / f"{name}.hex", imem_words)
        dmem_list = [t["init_dmem"].get(i, 0) for i in range(max(t["init_dmem"].keys(), default=0) + 1)]
        if t["init_dmem"]:
            write_hex(PROG_DIR / f"{name}_dmem.hex", dmem_list)

        summary[name] = {
            "desc": t["desc"],
            "imem_word_count": len(imem_words),
            "instr_retired": gold["instr_retired"],
            "branches": gold["branches"],
            "taken_branches": gold["taken_branches"],
            "irf_hex": [f"0x{w:08X}" for w in gold["irf"]],
            "frf_hex": [f"0x{w:08X}" for w in gold["frf"]],
            "dmem_nonzero_hex": {str(k): f"0x{v:08X}" for k, v in gold["dmem_nonzero"].items()},
        }

        vh_lines.append(f"task run_{name};")
        vh_lines.append("    begin")
        vh_lines.append(f'        $display("\\n=== [{idx}/{len(tests)}] {name}: {t["desc"]} ===");')
        vh_lines.append("        clear_memories;")
        for widx, w in enumerate(imem_words):
            vh_lines.append(f"        dut.u_imem.mem[{widx}] = 32'h{w:08X};")
        for widx, w in sorted(t["init_dmem"].items()):
            vh_lines.append(f"        dut.u_dmem.mem[{widx}] = 32'h{u32(w):08X};")
        vh_lines.append("        run_until_halt(2000);")
        vh_lines.append(f'        test_errs = 0;')
        vh_lines.append(f'        check_retired("{name}", {gold["instr_retired"]});')
        for r in range(16):
            vh_lines.append(f"        check_irf({r}, 32'h{gold['irf'][r]:08X});")
        for r in range(16):
            if gold["frf"][r] != 0 or name == "test4_fp_unit":
                vh_lines.append(f"        check_frf({r}, 32'h{gold['frf'][r]:08X});")
        check_addrs = sorted(set(t["init_dmem"].keys()) | set(gold["dmem_nonzero"].keys()))
        for addr in check_addrs:
            exp_val = gold["dmem_nonzero"].get(addr, 0)
            vh_lines.append(f"        check_dmem({addr}, 32'h{exp_val:08X});")
        if t["check_stall_data"]:
            vh_lines.append(f'        check_gt_zero("{name}: stall_data_hazard", stall_data_hazard);')
        if t["check_stall_branch"]:
            vh_lines.append(f'        check_gt_zero("{name}: stall_branch_flush", stall_branch_flush);')
        vh_lines.append(f'        report_test("{name}");')
        vh_lines.append("    end")
        vh_lines.append("endtask")
        vh_lines.append("")

    vh_lines.append("task run_all_tests;")
    vh_lines.append("    begin")
    for t in tests:
        vh_lines.append(f"        run_{t['name']};")
    vh_lines.append("    end")
    vh_lines.append("endtask")
    vh_lines.append("")

    with (TB_DIR / "m1_generated_tests.vh").open("w", encoding="utf-8", newline="\n") as f:
        f.write("\n".join(vh_lines))
    with (PROG_DIR / "golden_expected.json").open("w", encoding="utf-8", newline="\n") as f:
        f.write(json.dumps(summary, indent=2))
    return summary


if __name__ == "__main__":
    res = generate_all()
    print(f"Assembled and verified {len(res)} programs in golden Python ISS:")
    for name, info in res.items():
        print(
            f"  [GOLDEN OK] {name:26s} | {info['imem_word_count']:2d} words | "
            f"{info['instr_retired']:3d} instrs retired | "
            f"branches={info['branches']:2d} (taken={info['taken_branches']:2d})"
        )
