#!/usr/bin/env python3
"""
Single-command runner for Milestone 1 (ECE447-RISC32 Scalar Baseline).

1. Runs asm_and_sim.py (assembles all 7 tests, runs Python golden ISS, writes .vh/.hex/.json).
2. Builds a zero-include 2-file EDA Playground bundle:
     outputs/simulation/eda_playground_design.v
     outputs/simulation/eda_playground_testbench.v
3. If Icarus Verilog (iverilog + vvp) is installed, compiles, runs simulation,
   and saves the real log + VCD waveform under outputs/simulation/.
   Otherwise, prints honest instructions without fabricating simulation results.
"""

from __future__ import annotations

import re
import shutil
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent  # M1_.../outputs
RTL_DIR = ROOT / "rtl"
TB_DIR = ROOT / "tb"
SIM_DIR = ROOT / "simulation"

RTL_FILES = [
    "imem.v",
    "dmem.v",
    "regfile_int.v",
    "regfile_fp.v",
    "decoder.v",
    "alu_int.v",
    "alu_fp.v",
    "forwarding_unit.v",
    "hazard_unit.v",
    "scalar_cpu.v",
]


def strip_include(text: str, header_name: str) -> str:
    return re.sub(rf'^\s*`include\s+"{re.escape(header_name)}"\s*\r?$', "", text, flags=re.MULTILINE)


def sanitize_ascii(text: str) -> str:
    """Normalize common Unicode punctuation to plain ASCII and LF line endings."""
    text = text.replace("\r\n", "\n").replace("\r", "\n")
    text = (
        text.replace("\u2014", "--")
        .replace("\u2013", "-")
        .replace("\u2192", "->")
        .replace("\u00a0", " ")
    )
    return text


def build_eda_playground_bundle() -> None:
    SIM_DIR.mkdir(parents=True, exist_ok=True)
    defs_text = (RTL_DIR / "ece447_defs.vh").read_text(encoding="utf-8")
    design_parts = [
        "// ============================================================================",
        "// EDA PLAYGROUND DESIGN BUNDLE -- Milestone 1 Scalar Baseline (ECE447-RISC32)",
        "// Paste into design.sv (set Tools & Simulators -> Icarus Verilog 12.0, Open EPWave)",
        "// ============================================================================",
        defs_text,
        "",
    ]
    for fname in RTL_FILES:
        src = (RTL_DIR / fname).read_text(encoding="utf-8")
        src = strip_include(src, "ece447_defs.vh")
        design_parts.append(f"\n// --- {fname} ---\n")
        design_parts.append(src)

    design_out = sanitize_ascii("\n".join(design_parts))
    with (SIM_DIR / "eda_playground_design.v").open("w", encoding="utf-8", newline="\n") as f:
        f.write(design_out)

    tb_src = (TB_DIR / "tb_scalar_cpu.v").read_text(encoding="utf-8")
    vh_src = (TB_DIR / "m1_generated_tests.vh").read_text(encoding="utf-8")
    # Use a callable replacement so re.sub does NOT interpret backslashes (like \n)
    tb_bundled = re.sub(
        r'^\s*`include\s+"m1_generated_tests\.vh"\s*\r?$',
        lambda _m: vh_src,
        tb_src,
        flags=re.MULTILINE,
    )
    header = (
        "// ============================================================================\n"
        "// EDA PLAYGROUND TESTBENCH BUNDLE -- Milestone 1 Self-Checking TB\n"
        "// Paste into testbench.sv (set Tools & Simulators -> Icarus Verilog 12.0)\n"
        "// Note: EPWave requires dump.vcd or scalar_m1.vcd (configured below).\n"
        "// ============================================================================\n"
    )
    tb_out = sanitize_ascii(header + tb_bundled)
    with (SIM_DIR / "eda_playground_testbench.v").open("w", encoding="utf-8", newline="\n") as f:
        f.write(tb_out)
    print(f"[BUNDLE OK] Wrote {SIM_DIR / 'eda_playground_design.v'}")
    print(f"[BUNDLE OK] Wrote {SIM_DIR / 'eda_playground_testbench.v'}")


def find_tool(name: str) -> str | None:
    found = shutil.which(name)
    if found:
        return found
    for candidate in (
        Path(rf"C:\iverilog\bin\{name}.exe"),
        Path(rf"C:\Program Files\iverilog\bin\{name}.exe"),
        Path(rf"C:\msys64\mingw64\bin\{name}.exe"),
        Path(rf"C:\msys64\ucrt64\bin\{name}.exe"),
    ):
        if candidate.exists():
            return str(candidate)
    return None


def main() -> int:
    # Step 1: Assemble & run golden ISS
    rc = subprocess.call([sys.executable, str(ROOT / "scripts" / "asm_and_sim.py")])
    if rc != 0:
        return rc

    # Step 2: Generate EDA Playground 2-file bundle
    build_eda_playground_bundle()

    # Step 3: Compile & simulate if Icarus Verilog is installed
    iverilog = find_tool("iverilog")
    vvp = find_tool("vvp")
    if not (iverilog and vvp):
        print("\n[SIM NOT RUN] Icarus Verilog (iverilog/vvp) is not installed on this machine.")
        print("  Option A (recommended): Approve running `winget install -e --id IcarusVerilog.IcarusVerilog`")
        print("  Option B (browser):     Open https://www.edaplayground.com/ -> select Icarus Verilog")
        print("                          and paste outputs/simulation/eda_playground_design.v +")
        print("                          outputs/simulation/eda_playground_testbench.v.")
        print("  No fake simulation log or VCD waveform was generated.")
        return 0

    SIM_DIR.mkdir(parents=True, exist_ok=True)
    sim_out = SIM_DIR / "m1_scalar.vvp"
    log_path = SIM_DIR / "m1_sim_output.log"
    compile_cmd = [
        iverilog,
        "-g2005",
        "-Wall",
        "-I", str(RTL_DIR),
        "-I", str(TB_DIR),
        "-o", str(sim_out),
        *[str(RTL_DIR / f) for f in RTL_FILES],
        str(TB_DIR / "tb_scalar_cpu.v"),
    ]
    print("\n[COMPILE]", " ".join(compile_cmd))
    comp = subprocess.run(compile_cmd, capture_output=True, text=True)
    if comp.stdout:
        print(comp.stdout)
    if comp.stderr:
        print(comp.stderr)
    if comp.returncode != 0:
        print("[FAIL] iverilog compilation failed.")
        return comp.returncode

    print("[RUN]", vvp, sim_out)
    run = subprocess.run([vvp, str(sim_out)], cwd=str(SIM_DIR), capture_output=True, text=True)
    combined = (comp.stderr + "\n" if comp.stderr else "") + run.stdout + (run.stderr if run.stderr else "")
    log_path.write_text(combined, encoding="utf-8")
    print(run.stdout)
    if run.stderr:
        print(run.stderr)
    print(f"[LOG SAVED] {log_path}")
    return run.returncode


if __name__ == "__main__":
    raise SystemExit(main())
