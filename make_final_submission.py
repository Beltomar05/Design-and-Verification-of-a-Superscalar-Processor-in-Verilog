#!/usr/bin/env python3
"""make_final_submission.py - assemble FINAL_SUBMISSION/ from the milestone folders.

Copies (never moves or edits) the sources into the directory structure the project
spec asks for (section 7):  rtl/  tb/  programs/  docs/  scripts/  (+ simulation/)
The milestone folders stay the development copy; FINAL_SUBMISSION/ is what gets
zipped and submitted. Re-run this after any change, then run the regression from
FINAL_SUBMISSION/ to prove the submitted tree works on its own:

    python make_final_submission.py
    cd FINAL_SUBMISSION
    python scripts/regress.py -s all -c all        (or: make regress-all)

Files that live only in FINAL_SUBMISSION/ (Makefile, README.md, docs/REQUIREMENTS_
TRACEABILITY.md, the report PDF and slides you add to docs/) are kept.
"""
import glob
import os
import shutil

ROOT = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(ROOT, 'FINAL_SUBMISSION')
M1 = os.path.join(ROOT, 'M1_Specification_and_Scalar_Baseline', 'outputs')
M2 = os.path.join(ROOT, 'M2_Dual_Issue_In_Order_Superscalar', 'outputs')
M3 = os.path.join(ROOT, 'M3_Register_Renaming_and_Out_of_Order', 'outputs')
M4 = os.path.join(ROOT, 'M4_Evaluation_Demo_and_Report', 'outputs')
SH = os.path.join(ROOT, 'SHARED_Mandatory_Test_Programs')

# generated sub-folders that this script owns (wiped and rebuilt every run)
OWNED = ['rtl', 'tb', 'programs', 'scripts', 'simulation',
         'docs/design', 'docs/benchmarks', 'docs/cycle_tables', 'docs/performance', 'docs/demo']

COPIES = [
    # (source glob, destination folder)
    (f'{M1}/rtl/*.v', 'rtl/m1'), (f'{M1}/rtl/*.vh', 'rtl/m1'),
    (f'{M2}/rtl/*.v', 'rtl/m2'),
    (f'{M3}/rtl/*.v', 'rtl/m3'),
    (f'{SH}/regression/tb_prog.v', 'tb'),
    (f'{M1}/tb/*', 'tb'), (f'{M2}/tb/*', 'tb'),
    (f'{SH}/programs/*.s', 'programs'),
    (f'{SH}/programs/preloaded/*.s', 'programs/preloaded'),
    (f'{SH}/programs/random/*.s', 'programs/random'),
    (f'{SH}/directed_tests/*', 'programs/directed'),
    (f'{SH}/regression/regress.py', 'scripts'), (f'{SH}/regression/pipetable.py', 'scripts'),
    (f'{SH}/regression/gen_random.py', 'scripts'), (f'{M4}/scripts/perf.py', 'scripts'),
    (f'{M1}/scripts/asm_and_sim.py', 'scripts'),              # unchanged copy of the golden ISS
    (f'{M1}/simulation/*.v', 'simulation/m1'),
    (f'{M2}/simulation/*', 'simulation/m2'),
    (f'{M3}/simulation/*', 'simulation/m3'),
    (f'{M1}/M1_Design_Specification.md', 'docs/design'), (f'{M1}/INTERFACE_CONTRACT.md', 'docs/design'),
    (f'{M2}/M2_Architecture_and_Interfaces.md', 'docs/design'),
    (f'{M2}/Policy_A_B_Comparison.md', 'docs/design'),
    (f'{M3}/M3_Architecture.md', 'docs/design'), (f'{M3}/RENAMING_EVIDENCE.md', 'docs/design'),
    (f'{SH}/*.md', 'docs/benchmarks'),
    (f'{M4}/cycle_tables/*', 'docs/cycle_tables'),
    (f'{M4}/performance/*', 'docs/performance'),
    (f'{M4}/demo/*', 'docs/demo'),
    (f'{ROOT}/GIT_WORKFLOW.md', 'docs'), (f'{ROOT}/TEAM_ROSTER.md', 'docs'),
]
SKIP = ('_TEMPLATE', '.vvp')


def main():
    for d in OWNED:
        shutil.rmtree(os.path.join(OUT, d), ignore_errors=True)
    n = 0
    for pattern, dest in COPIES:
        files = [f for f in sorted(glob.glob(pattern)) if os.path.isfile(f) and not any(s in f for s in SKIP)]
        if not files:
            raise SystemExit(f"nothing matched {pattern}")
        os.makedirs(os.path.join(OUT, dest), exist_ok=True)
        for f in files:
            shutil.copy2(f, os.path.join(OUT, dest, os.path.basename(f)))
            n += 1
    print(f"copied {n} files into {os.path.relpath(OUT, ROOT)}/")


if __name__ == '__main__':
    main()
