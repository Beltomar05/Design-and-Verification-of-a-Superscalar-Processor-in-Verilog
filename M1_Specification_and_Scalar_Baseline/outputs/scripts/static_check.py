#!/usr/bin/env python3
"""Static Verilog-2001 hygiene, string-literal, ASCII, and port-connection check for M1."""

from __future__ import annotations

import pathlib
import re

ROOT = pathlib.Path(__file__).resolve().parent.parent
RTL = ROOT / "rtl"
TB = ROOT / "tb"
SIM = ROOT / "simulation"

SV_KEYWORDS = re.compile(
    r"\b(logic|always_ff|always_comb|always_latch|enum|typedef|struct|"
    r"bit|byte|shortint|longint|interface|modport|class|package|import)\b"
)

REQUIRED_MODULES = [
    "imem",
    "dmem",
    "regfile_int",
    "regfile_fp",
    "decoder",
    "alu_int",
    "alu_fp",
    "forwarding_unit",
    "hazard_unit",
    "scalar_cpu",
]


def strip_comments_and_strings(text: str) -> str:
    text = re.sub(r"//.*", "", text)
    text = re.sub(r"/\*.*?\*/", "", text, flags=re.S)
    return re.sub(r'"[^"]*"', '""', text)


def check_quote_balance(path: pathlib.Path, raw_text: str, errors: list[str]) -> int:
    """Verify every line has balanced unescaped double quotes (catches multiline literals)."""
    bad = 0
    for lineno, line in enumerate(raw_text.splitlines(), start=1):
        # Remove // comment only when outside quotes
        in_str = False
        esc = False
        i = 0
        while i < len(line):
            ch = line[i]
            if not in_str and ch == "/" and i + 1 < len(line) and line[i + 1] == "/":
                break
            if in_str:
                if esc:
                    esc = False
                elif ch == "\\":
                    esc = True
                elif ch == '"':
                    in_str = False
            else:
                if ch == '"':
                    in_str = True
            i += 1
        if in_str:
            errors.append(f"{path.name}:{lineno}: unclosed string literal on line: {line}")
            bad += 1
    return bad


def check_ascii_only(path: pathlib.Path, raw_text: str, errors: list[str]) -> int:
    bad = 0
    for lineno, line in enumerate(raw_text.splitlines(), start=1):
        for col, ch in enumerate(line, start=1):
            if ord(ch) > 127 or (ord(ch) < 32 and ch not in ("\t",)):
                errors.append(
                    f"{path.name}:{lineno}:{col}: non-ASCII/control char U+{ord(ch):04X}"
                )
                bad += 1
    return bad


def main() -> int:
    rtl_tb_files = sorted(
        list(RTL.glob("*.v")) + list(RTL.glob("*.vh")) + list(TB.glob("*.v")) + list(TB.glob("*.vh"))
    )
    bundle_files = [
        SIM / "eda_playground_design.v",
        SIM / "eda_playground_testbench.v",
    ]
    all_files = rtl_tb_files + [p for p in bundle_files if p.exists()]

    mod_ports = {}
    errors: list[str] = []

    print("=== STATIC VERILOG-2001 HYGIENE & STRING CHECK ===")
    for f in all_files:
        raw = f.read_text(encoding="utf-8")
        bad_q = check_quote_balance(f, raw, errors)
        clean = strip_comments_and_strings(raw)
        n_mod = len(re.findall(r"\bmodule\b", clean))
        n_endmod = len(re.findall(r"\bendmodule\b", clean))
        n_beg = len(re.findall(r"\bbegin\b", clean))
        n_end = len(re.findall(r"\bend\b", clean))
        n_case = len(re.findall(r"\bcase\b", clean))
        n_endcase = len(re.findall(r"\bendcase\b", clean))
        n_task = len(re.findall(r"\btask\b", clean))
        n_endtask = len(re.findall(r"\bendtask\b", clean))

        if n_mod != n_endmod:
            errors.append(f"{f.name}: module={n_mod} endmodule={n_endmod}")
        if n_beg != n_end:
            errors.append(f"{f.name}: begin={n_beg} end={n_end}")
        if n_case != n_endcase:
            errors.append(f"{f.name}: case={n_case} endcase={n_endcase}")
        if n_task != n_endtask:
            errors.append(f"{f.name}: task={n_task} endtask={n_endtask}")

        hits = sorted(set(SV_KEYWORDS.findall(clean)))
        if hits:
            errors.append(f"{f.name}: SV-only keywords found: {hits}")

        if f in rtl_tb_files:
            for m in re.finditer(
                r"\bmodule\s+(\w+)\s*(?:#\s*\((.*?)\)\s*)?\((.*?)\)\s*;",
                clean,
                flags=re.S,
            ):
                mname = m.group(1)
                ports = set(
                    re.findall(
                        r"(?:input|output|inout)\s+(?:wire|reg)?\s*(?:\[[^\]]+\])?\s*(\w+)",
                        m.group(3),
                    )
                )
                mod_ports[mname] = ports

        ascii_status = "n/a"
        if f in bundle_files or f.parent == TB:
            bad_a = check_ascii_only(f, raw, errors)
            ascii_status = "ASCII" if bad_a == 0 else f"NON-ASCII({bad_a})"

        inc_status = ""
        if f in bundle_files:
            incs = re.findall(r"^\s*`include\b.*$", raw, flags=re.MULTILINE)
            if incs:
                errors.append(f"{f.name}: unexpected `include directives: {incs}")
                inc_status = f" inc={len(incs)}"
            else:
                inc_status = " inc=0"

        print(
            f"  [OK] {f.name:28s} | mod={n_mod:2d} begin/end={n_beg:3d}/{n_end:3d} "
            f"case={n_case} task={n_task} quotes_bad={bad_q} {ascii_status}{inc_status}"
        )

    print("\n=== BUNDLE MODULE COMPLETENESS CHECK ===")
    design_bundle = SIM / "eda_playground_design.v"
    if not design_bundle.exists():
        errors.append("Missing simulation/eda_playground_design.v")
    else:
        dclean = strip_comments_and_strings(design_bundle.read_text(encoding="utf-8"))
        found_mods = set(re.findall(r"\bmodule\s+(\w+)\b", dclean))
        missing_mods = [m for m in REQUIRED_MODULES if m not in found_mods]
        if missing_mods:
            errors.append(f"eda_playground_design.v missing modules: {missing_mods}")
        else:
            print(f"  [MATCH] eda_playground_design.v contains all {len(REQUIRED_MODULES)} modules.")

    print("\n=== PORT-CONNECTION CHECK ===")
    check_targets = [
        RTL / "scalar_cpu.v",
        TB / "tb_scalar_cpu.v",
    ]
    for bf in bundle_files:
        if bf.exists():
            check_targets.append(bf)
    for f in check_targets:
        clean = strip_comments_and_strings(f.read_text(encoding="utf-8"))
        for mname, ports in mod_ports.items():
            pattern = (
                rf"\b{mname}\b\s*(?:#\s*\((?:[^()]|\([^()]*\))*\)\s*)?"
                rf"(\w+)\s*\((.*?)\)\s*;"
            )
            for inst in re.finditer(pattern, clean, flags=re.S):
                conns = set(re.findall(r"\.(\w+)\s*\(", inst.group(2)))
                if not conns:
                    continue
                missing = sorted(ports - conns)
                extra = sorted(conns - ports)
                if missing or extra:
                    errors.append(
                        f"{f.name} -> {mname} {inst.group(1)}: missing={missing} extra={extra}"
                    )
                else:
                    print(
                        f"  [MATCH] {f.name:28s} -> {mname:16s} {inst.group(1):10s} ({len(conns)} ports)"
                    )

    if errors:
        print("\n[FAIL] Static check errors:")
        for e in errors:
            print("  -", e)
        return 1

    print("\nALL STATIC CHECKS PASSED.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
