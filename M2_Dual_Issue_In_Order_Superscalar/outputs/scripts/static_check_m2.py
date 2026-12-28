#!/usr/bin/env python3
"""Static Verilog-2001 hygiene, quote-balance, ASCII, module & port check for M2."""

from __future__ import annotations

import pathlib
import re

ROOT = pathlib.Path(__file__).resolve().parent.parent  # M2_.../outputs
PROJ = ROOT.parent.parent
M1_RTL = PROJ / "M1_Specification_and_Scalar_Baseline" / "outputs" / "rtl"
M2_RTL = ROOT / "rtl"
M2_TB = ROOT / "tb"
M2_SIM = ROOT / "simulation"

SV_KW = re.compile(
    r"\b(logic|always_ff|always_comb|always_latch|enum|typedef|struct|"
    r"bit|byte|shortint|longint|interface|modport|class|package|import)\b"
)
REQUIRED_M2_MODS = [
    "decoder", "alu_int", "alu_fp", "dmem",
    "imem_dual", "regfile_int_dual", "regfile_fp_dual",
    "alu_fp_pipe", "lsu_pipe", "pair_hazard_and_issue", "superscalar_cpu_m2",
]


def strip_cs(t: str) -> str:
    t = re.sub(r"//.*", "", t)
    t = re.sub(r"/\*.*?\*/", "", t, flags=re.S)
    return re.sub(r'"[^"]*"', '""', t)


def check_quotes(p: pathlib.Path, raw: str, errs: list[str]) -> int:
    bad = 0
    for ln, line in enumerate(raw.splitlines(), 1):
        in_s = esc = False
        i = 0
        while i < len(line):
            c = line[i]
            if not in_s and c == "/" and i + 1 < len(line) and line[i + 1] == "/":
                break
            if in_s:
                if esc:
                    esc = False
                elif c == "\\":
                    esc = True
                elif c == '"':
                    in_s = False
            elif c == '"':
                in_s = True
            i += 1
        if in_s:
            errs.append(f"{p.name}:{ln}: unclosed string")
            bad += 1
    return bad


def main() -> int:
    src_files = sorted(
        [M1_RTL / f for f in ("ece447_defs.vh", "decoder.v", "alu_int.v", "alu_fp.v", "dmem.v")]
        + list(M2_RTL.glob("*.v"))
        + list(M2_TB.glob("*.v"))
        + list(M2_TB.glob("*.vh"))
    )
    bundles = [M2_SIM / "eda_playground_m2_design.v", M2_SIM / "eda_playground_m2_testbench.v"]
    all_files = src_files + [b for b in bundles if b.exists()]

    mod_ports: dict[str, set[str]] = {}
    errs: list[str] = []

    print("=== M2 STATIC VERILOG-2001 CHECK ===")
    for f in all_files:
        raw = f.read_text(encoding="utf-8")
        bq = check_quotes(f, raw, errs)
        cl = strip_cs(raw)
        pairs = [
            ("module", "endmodule", r"\bmodule\b", r"\bendmodule\b"),
            ("begin", "end", r"\bbegin\b", r"\bend\b"),
            ("case", "endcase", r"\bcase\b", r"\bendcase\b"),
            ("task", "endtask", r"\btask\b", r"\bendtask\b"),
            ("function", "endfunction", r"\bfunction\b", r"\bendfunction\b"),
        ]
        for label, elabel, pat, epat in pairs:
            a, b = len(re.findall(pat, cl)), len(re.findall(epat, cl))
            if a != b:
                errs.append(f"{f.name}: {label}={a} {elabel}={b}")
        sv = sorted(set(SV_KW.findall(cl)))
        if sv:
            errs.append(f"{f.name}: SV keywords {sv}")
        if f in bundles or f.parent == M2_TB:
            for ln, line in enumerate(raw.splitlines(), 1):
                for col, ch in enumerate(line, 1):
                    if ord(ch) > 127 or (ord(ch) < 32 and ch != "\t"):
                        errs.append(f"{f.name}:{ln}:{col}: non-ASCII U+{ord(ch):04X}")
        inc = 0
        if f in bundles:
            incs = re.findall(r"^\s*`include\b.*$", raw, flags=re.MULTILINE)
            inc = len(incs)
            if incs:
                errs.append(f"{f.name}: stray includes {incs}")
        if f in src_files:
            for m in re.finditer(r"\bmodule\s+(\w+)\s*(?:#\s*\((.*?)\)\s*)?\((.*?)\)\s*;", cl, flags=re.S):
                ports = set(re.findall(r"(?:input|output|inout)\s+(?:wire|reg)?\s*(?:\[[^\]]+\])?\s*(\w+)", m.group(3)))
                mod_ports[m.group(1)] = ports
        print(f"  [OK] {f.name:32s} | quotes_bad={bq} inc={inc}")

    db = M2_SIM / "eda_playground_m2_design.v"
    dcl = strip_cs(db.read_text(encoding="utf-8"))
    found = set(re.findall(r"\bmodule\s+(\w+)\b", dcl))
    missing_mods = [m for m in REQUIRED_M2_MODS if m not in found]
    if missing_mods:
        errs.append(f"design bundle missing modules: {missing_mods}")
    else:
        print(f"\n  [MATCH] design bundle contains all {len(REQUIRED_M2_MODS)} modules.")

    print("\n=== M2 PORT-CONNECTION CHECK ===")
    for f in [M2_RTL / "superscalar_cpu_m2.v", M2_RTL / "alu_fp_pipe.v", M2_TB / "tb_superscalar_m2.v"] + bundles:
        cl = strip_cs(f.read_text(encoding="utf-8"))
        for mname, ports in mod_ports.items():
            pat = rf"\b{mname}\b\s*(?:#\s*\((?:[^()]|\([^()]*\))*\)\s*)?(\w+)\s*\((.*?)\)\s*;"
            for inst in re.finditer(pat, cl, flags=re.S):
                conns = set(re.findall(r"\.(\w+)\s*\(", inst.group(2)))
                if not conns:
                    continue
                miss, extra = sorted(ports - conns), sorted(conns - ports)
                if miss or extra:
                    errs.append(f"{f.name} -> {mname} {inst.group(1)}: miss={miss} extra={extra}")
                else:
                    print(f"  [MATCH] {f.name:32s} -> {mname:22s} {inst.group(1):12s} ({len(conns)} ports)")

    if errs:
        print("\n[FAIL] M2 static check errors:")
        for e in errs:
            print("  -", e)
        return 1
    print("\nALL M2 STATIC CHECKS PASSED.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
