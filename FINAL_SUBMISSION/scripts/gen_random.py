#!/usr/bin/env python3
"""gen_random.py - random legal ECE447-RISC32 programs (spec section 5, test 6).

Every generated program terminates: forward branches and jumps only, plus
counted loops on a dedicated counter (R2) that loop bodies never touch.
Memory accesses go through R1 (set once, never written again): integer data in
words 512..575, FP data in words 600..663, so FP registers only ever hold
proper binary32 values. Registers come from small pools so RAW/WAR/WAW hazards
are frequent. Also generates wrong-path HALTs (HALT behind a taken branch).

Usage: gen_random.py -n 100 -o ../programs/random [--seed 447] [--len 120]
"""
import argparse
import os
import random
import struct

INT = [f"R{i}" for i in range(3, 16)]
FP = [f"F{i}" for i in range(16)]
R_OPS = ['ADD', 'SUB', 'AND', 'OR', 'XOR', 'SLL', 'SRL', 'SRA', 'SLT', 'MUL']
SH_OPS = ['SLLI', 'SRLI', 'SRAI']
F_OPS = ['FADD', 'FSUB', 'FMUL']
BR2 = ['BEQ', 'BNE', 'BLT']
INT_BASE, FP_BASE = 512, 600          # data word indices
FP_OFF = (FP_BASE - INT_BASE) * 4     # byte offset of the FP region from R1


class Gen:
    def __init__(self, rng):
        self.r = rng
        self.n = 0

    def lbl(self):
        self.n += 1
        return f"L{self.n}"

    def ir(self, r0=True):
        return 'R0' if r0 and self.r.random() < 0.05 else self.r.choice(self.pool_i)

    def fr(self):
        return self.r.choice(self.pool_f)

    def simple(self):
        r, p = self.r, self.r.random()
        if p < 0.26:
            return f"{r.choice(R_OPS)} {self.ir()}, {self.ir()}, {self.ir()}"
        if p < 0.34:
            return f"{r.choice(SH_OPS)} {self.ir()}, {self.ir()}, {r.randrange(32)}"
        if p < 0.46:
            return f"ADDI {self.ir()}, {self.ir()}, {r.randrange(-3000, 3000)}"
        if p < 0.50:
            return f"MULI {self.ir()}, {self.ir()}, {r.randrange(-50, 50)}"
        if p < 0.58:
            return f"LW {self.ir()}, {4 * r.randrange(64)}(R1)"
        if p < 0.65:
            return f"SW {self.ir()}, {4 * r.randrange(64)}(R1)"
        if p < 0.71:
            return f"FLW {self.fr()}, {FP_OFF + 4 * r.randrange(64)}(R1)"
        if p < 0.76:
            return f"FSW {self.fr()}, {FP_OFF + 4 * r.randrange(64)}(R1)"
        if p < 0.96:
            return f"{r.choice(F_OPS)} {self.fr()}, {self.fr()}, {self.fr()}"
        return "NOP"

    def block(self, depth=0):
        r, p = self.r, self.r.random()
        out = []
        if p < 0.70 or depth > 1:
            out.append(self.simple())
        elif p < 0.83:
            L = self.lbl()
            if r.random() < 0.25:
                out.append(f"BGEZ {self.ir()}, {L}")
            else:
                out.append(f"{r.choice(BR2)} {self.ir()}, {self.ir()}, {L}")
            for _ in range(r.randrange(1, 5)):
                out += self.block(depth + 1)
            out.append(f"{L}:")
        elif p < 0.87:
            L = self.lbl()
            out.append(f"JMP {L}")
            out += [self.simple() for _ in range(r.randrange(1, 3))]
            out.append(f"{L}:")
        elif p < 0.89:
            L = self.lbl()
            out += [f"BEQ R0, R0, {L}", "HALT", self.simple(), f"{L}:"]
        elif depth > 0:
            out.append(self.simple())
        else:
            L = self.lbl()
            out += [f"ADDI R2, R0, {r.randrange(1, 6)}", f"{L}:"]
            for _ in range(r.randrange(1, 7)):
                out += self.block(depth + 1)
            out += ["ADDI R2, R2, -1", f"BNE R2, R0, {L}"]
        return out

    def program(self, length):
        r = self.r
        # small register pools make hazards frequent; vary them per program
        self.pool_i = r.sample(INT, r.choice([4, 6, 9, 13]))
        self.pool_f = r.sample(FP, r.choice([4, 6, 10, 16]))
        lines = ["# auto-generated random test (gen_random.py)"]
        for i in range(64):
            lines.append(f".word {INT_BASE + i} {r.randrange(-100000, 100000)}")
        for i in range(64):
            v = r.uniform(-16, 16)
            lines.append(f".word {FP_BASE + i} 0x{struct.unpack('<I', struct.pack('<f', v))[0]:08X}")
        lines.append(f"ADDI R1, R0, {INT_BASE * 4}")
        for reg in INT:
            lines.append(f"ADDI {reg}, R0, {r.randrange(-20000, 20000)}")
        for i, f in enumerate(FP):
            lines.append(f"FLW {f}, {FP_OFF + 4 * i}(R1)")
        body = []
        while len(body) < length:
            body += self.block()
        lines += body + ["HALT"]
        return '\n'.join(lines) + '\n'


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('-n', type=int, default=100)
    ap.add_argument('-o', default=os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'programs', 'random'))
    ap.add_argument('--seed', type=int, default=447)
    ap.add_argument('--len', type=int, default=120)
    a = ap.parse_args()
    os.makedirs(a.o, exist_ok=True)
    for i in range(a.n):
        with open(os.path.join(a.o, f"rand_{i:03d}.s"), 'w') as f:
            f.write(Gen(random.Random(a.seed * 1000 + i)).program(a.len))
    print(f"generated {a.n} programs in {os.path.normpath(a.o)}")


if __name__ == '__main__':
    main()
