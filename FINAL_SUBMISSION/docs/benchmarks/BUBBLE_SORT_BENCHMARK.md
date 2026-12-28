# Bubble-Sort Inner Loop Benchmark (Window of Execution)

**Authoritative source:** `course_sheet_programs/4-SuperScalar Processors.pdf`, **Slides 20–25**.  
**Assembled benchmarks:** [`benchmarks/bubble_sort_lec_unrenamed.hex`](benchmarks/bubble_sort_lec_unrenamed.hex) (Slide 21) and [`benchmarks/bubble_sort_lec_renamed.hex`](benchmarks/bubble_sort_lec_renamed.hex) (Slide 25).

## 1. Original C Code & Lecture Register Assignment (Slide 20)
```c
for (i = 0; i < last; i++) {
    if (a[i] > a[i + 1]) {
        temp = a[i];
        a[i] = a[i + 1];
        a[i + 1] = temp;
        change++;
    }
}
```
Register map: `r6 = i`, `r4 = last`, `r5 = change`, `r7 = &a[i]`, `r3 = temp address`, `r8 = a[i]`, `r9 = a[i+1]`.

## 2. Exact Lecture Assembly — 3 Basic Blocks (Slide 21) & Dependencies (Slides 22–24)

| Basic Block | Lecture Instruction | Dependencies in BB1 (Slides 22–24) |
|---|---|---|
| **BB1** (`L2`) | `move r3, r7` | `I1 -> I3`: **WAW** on `r3`; `I1 -> I2`: **RAW** on `r3` |
| **BB1** | `load r8, (r3)` | `I2 -> I3`: **WAR** on `r3`; `I2 -> I5`: **RAW** on `r8` |
| **BB1** | `add  r3, r3, #4` | `I3 -> I4`: **RAW** on `r3` |
| **BB1** | `load r9, (r3)` | `I4 -> I5`: **RAW** on `r9` |
| **BB1** | `ble  r8, r9, L3` | Control branch to `L3` if `r8 <= r9` |
| **BB2** (swap) | `move r3, r7` / `store r9, (r3)` / `add r3, r3, #4` / `store r8, (r3)` / `add r5, r5, #1` | Conditional swap + `change++` |
| **BB3** (`L3`) | `add r6, r6, #1` / `add r7, r7, #4` / `blt r6, r4, L2` | Loop increment + backward branch |

**Slide 25 Software-Renamed BB1** (eliminates `r3` WAW/WAR using `r1` and `r2`):
```text
L2: move r1, r7       ; r1 := r7
    load r8, (r1)     ; r8 := a[i]
    add  r2, r1, #4   ; r2 := r1 + 4
    load r9, (r2)     ; r9 := a[i+1]
    ble  r8, r9, L3
```

## 3. Exact `ECE447-RISC32` Translation
Only two pseudo/missing mnemonics require expansion while preserving **every load, address calculation, compare, branch, conditional swap, store, `change++`, and loop control instruction**:
- `move rd, rs` → `ADDI rd, rs, 0`
- `ble r8, r9, L3` → `BLT R8, R9, L3` followed by `BEQ R8, R9, L3`
- Outer loop (`R10 = N-1 = 7`) wraps Slide 21's inner loop to sort the entire array.

*Both versions are kept:*
- **`bubble_sort_lec_unrenamed.hex`** keeps `R3` reuse so M3 **hardware register renaming** is tested on real control-heavy code.
- **`bubble_sort_lec_renamed.hex`** matches Slide 25 software renaming for comparison against M3 hardware renaming.

## 4. Verified Golden ISS Output (`scripts/build_benchmarks.py`)
- **Input array (DMEM words 0–7):** `[42, 7, 19, 3, 88, 12, 55, 1]`
- **Expected sorted array (both versions):** `[1, 3, 7, 12, 19, 42, 55, 88]`
- **Expected swap counter (`R5` = `change`):** `16` *(identical across both versions)*
- **Size / Dynamic counts:** `21` words, **`524` instructions retired**, `121` branches (`81` taken)
