# Git & GitHub Workflow — 6-Member Team Guide

**Repository:** `https://github.com/Beltomar05/Design-and-Verification-of-a-Superscalar-Processor-in-Verilog`  
**Rubric Requirement (Spec §7.5 & §10, 5 pts):** *"Git repository with a visible commit history showing contributions from every member."*

Currently, the remote repo has commits only from **Omar Elbeltagy** and an AI commit. Follow the 3 steps below so **all 6 team members** have genuine, verified commits under their own real GitHub identities plus milestone tags before submission.

---

## Step 1 — Repo Owner (Omar Hisham Elbeltagy) Invites All 5 Collaborators

1. On GitHub, open **Settings → Collaborators → Add people** and invite the GitHub usernames of:
   * Ahmed Haitham Amer
   * Yara alhussany
   * Amr Ghaith
   * Youssef Waleed Samir
   * Abdulrahman Elsisi
2. Each teammate accepts the email/GitHub invitation.

---

## Step 2 — Each Member Clones, Sets Their Real Git Identity, and Pushes a Genuine Commit

Every member runs these commands on **their own machine with their own GitHub account** (never forge another teammate's identity):

```powershell
# 1. Clone the repository
git clone https://github.com/Beltomar05/Design-and-Verification-of-a-Superscalar-Processor-in-Verilog.git
cd Design-and-Verification-of-a-Superscalar-Processor-in-Verilog

# 2. Set your REAL name and GitHub email (must match your GitHub account email so your avatar shows up!)
git config user.name "<Your Full Name>"
git config user.email "<Your GitHub Email>"
```

### Suggested Genuine Final-Review Commits (One Branch/PR per Member)

| Member | Branch Name | Real Contribution to Commit & Push |
|---|---|---|
| **Abdulrahman Elsisi** | `m4/final-report-and-demo` | Updated final report (`PDF` + `.docx`), polished `PPTX` with speaker notes, and `LIVE_DEMO_SCRIPT_15MIN.md` |
| **Omar Hisham Elbeltagy** | `m4/final-submission-pkg` | Updated `REQUIREMENTS_TRACEABILITY.md`, cleaned `FINAL_SUBMISSION/` (removed `build/`), and pushed milestone tags |
| **Ahmed Haitham Amer** | `m1/verify-baseline-docs` | Verified frozen M1 SHA-256 checksums, added M1 verification summary note in `M1_Specification_and_Scalar_Baseline/outputs/README.md` (without editing frozen RTL) |
| **Yara alhussany** | `m2/policy-ab-review` | Reviewed M2 `Policy_A_B_Comparison.md` & `M2_Architecture_and_Interfaces.md`, verified M2 EDA Playground run note |
| **Amr Ghaith** | `m3/renaming-review` | Reviewed `M3_Architecture.md` & `RENAMING_EVIDENCE.md`, added Q2 renaming verification checklist note |
| **Youssef Waleed Samir** | `m4/benchmark-verification` | Verified `SHARED_Mandatory_Test_Programs/directed_tests/README.md` and `M4_Evaluation_Demo_and_Report/outputs/performance/results.md` summary |

```powershell
# 3. Create your branch
git checkout -b <branch-name>

# 4. Make / copy your verified edits, review diff, and commit
git status
git add <your-changed-files>
git commit -m "<clear descriptive message of what you reviewed/updated>"

# 5. Push your branch and open a Pull Request on GitHub (or merge to main)
git push -u origin <branch-name>
```

> **Tip:** Opening a Pull Request on GitHub and merging it into `main` makes each member's contribution clearly visible in both `git log`, **Insights → Contributors**, and the **Pull Requests** tab.

---

## Step 3 — Tag Milestones on `main` (Omar, After Merging All 6 Members' PRs)

```powershell
git checkout main
git pull origin main

git tag -a m1-verified -m "Milestone 1: ECE447-RISC32 ISA & 5-stage scalar baseline verified (7/7 PASS)"
git tag -a m2-verified -m "Milestone 2: Dual-issue in-order Policies A & B verified (9/9 PASS)"
git tag -a m3-verified -m "Milestone 3: Register renaming & Policy C OoO verified (23/23 PASS, 2268/2268 regression)"
git tag -a m4-final-submission -m "Milestone 4: Final report PDF, slides, live demo script & clean submission"

git push origin --tags
```

---

## Verification Check Before Submission

Run:
```powershell
git shortlog -sne --all
git tag -l
```
Confirm **all 6 team members** appear in `git shortlog` and all milestone tags (`m1-verified`, `m2-verified`, `m3-verified`, `m4-final-submission`) are pushed to GitHub.
