# Git workflow (6-member team)

Replaces the deleted `GIT_WORKFLOW.md`. It follows `PROJECT_HANDOFF.md` section 15.

1. Each member sets their real identity before committing:
   `git config user.name "<Full Name>"` and `git config user.email "<NU email>"`.
2. `.gitignore` already ignores `build/`, `__pycache__/`, `*.pyc`, `*.vvp` and simulator
   outputs. The archived M1/M2/M3 logs and the M2 VCD are listed as exceptions.
3. Make a checkpoint commit of the verified M1 baseline on `main` and tag it: `git tag m1-verified`.
   Never edit files under `M1_Specification_and_Scalar_Baseline/`.
4. Work on short feature branches, for example `m2/fix-bypass-and-sim`, `m3/policy-c`,
   `m4/eval-and-report`. Merge into `main` only after
   `python SHARED_Mandatory_Test_Programs/regression/regress.py -s all -c all` passes.
5. Tag milestones once they pass: `m2-verified`, `m3-verified`.
6. Commit as the person who did the work, with meaningful messages. The grade includes a visible
   history showing contributions from every member (spec section 7.5), so commit your own work
   from your own identity.
