#!/usr/bin/env python3
# SPDX-FileCopyrightText: 2026 Vasil Yordanov
# SPDX-License-Identifier: Apache-2.0
"""Compare the Verilog-A MASH 1-1-1 model in VACASK with the Python golden model.

One VACASK transient clocks one model instance per test case for CYCLES rising
edges of a shared clock. An active-low reset is held for the first edges and
asserted again for a few edges early in the run. One more instance has rst_n
tied high (power-up state, no reset). The script samples each instance's
modulus output once per clock cycle, just before the next rising edge, and
compares it with N_integer + Mash111.step(frac_word) from
python_model/mash111/mash111.py, cycle for cycle. Exit status is 0 only when
every sample of every case matches.

Run inside the IIC-OSIC-TOOLS container (needs vacask and openvaf-r):
    make -C models/verilog-a/mash111 compare
"""

import argparse
import subprocess
import sys
import tempfile
from pathlib import Path
from typing import NamedTuple

import numpy as np
from vacask.rawfile import rawread

HERE = Path(__file__).resolve().parent
REPO = HERE.parents[2]
sys.path.insert(0, str(REPO / "python_model" / "mash111"))
from mash111 import Mash111  # noqa: E402

WIDTH = 20


class Case(NamedTuple):
    name: str          # VACASK instance name, x_<node>
    frac_word: int
    n_integer: int
    reset: bool        # True: rst_n follows the reset protocol; False: tied high

    @property
    def node(self):
        """Output node of the instance."""
        return self.name[2:]


CASES = [
    Case("x_zero", 0, 64, True),
    Case("x_one", 1, 67, True),
    Case("x_half", 1 << 19, 100, True),
    Case("x_irr", 0x9E3B7, 67, True),       # odd, irregular: all three carries toggle
    Case("x_max", (1 << WIDTH) - 1, 123, True),
    Case("x_norst", 0x9E3B7, 90, False),    # rst_n tied high from t = 0
]
CYCLES = 4200        # default number of rising clock edges per case
MIN_STEPS = 4096     # shortest reset-free run of consecutive Mash111.step() calls
FREF = 32e6          # clock frequency [Hz]
T = 1 / FREF
TR = 100e-12         # clock and reset edge time [s]
VDD = 1.2            # clock and reset high level [V]
RESET_EDGES = 3      # edges 0..2 happen with rst_n low
MID_RESET = (100, 103)    # rst_n low for edges 100..102 (asserted after edge 99)
TOL = 1e-3           # sampled value must sit within TOL of an integer [V]


def edge_time(k):
    """Start of the k-th rising clock edge (k = 0, 1, ...)."""
    return T + k * T


def sample_time(k):
    """Sample of the value produced by edge k: just before edge k+1, clock low."""
    return edge_time(k + 1) - 0.05 * T


def reset_windows():
    """(assert, release) times of rst_n low. Both fall between edges, clock low,
    after the previous edge's sample so that sample still sees the old value."""
    first = (0.0, edge_time(RESET_EDGES) - 0.25 * T)
    a, b = MID_RESET
    mid = (edge_time(a) - 0.03 * T, edge_time(b) - 0.25 * T)
    return [first, mid]


def in_reset(t):
    return any(a <= t < b for a, b in reset_windows())


def resets_at(k):
    return in_reset(edge_time(k)) or in_reset(sample_time(k))


def longest_run(cycles, resets):
    """Longest stretch of consecutive edges that each call Mash111.step()."""
    best = cur = 0
    for k in range(cycles):
        cur = 0 if (resets and resets_at(k)) else cur + 1
        best = max(best, cur)
    return best


def golden(frac_word, n_integer, cycles, resets=True):
    """Expected modulus after each edge, with the same reset protocol."""
    m = Mash111(width=WIDTH)
    out = []
    for k in range(cycles):
        if resets and resets_at(k):
            m.reset()
            out.append(n_integer)
        else:
            out.append(n_integer + m.step(frac_word))
    return out


def netlist(osdi, cycles):
    pwl = []
    for a, b in reset_windows():
        if a == 0.0:
            pwl += [0, 0, b, 0, b + TR, VDD]
        else:
            pwl += [a, VDD, a + TR, 0, b, 0, b + TR, VDD]
    pwl_s = ", ".join(f"{v:.12g}" for v in pwl)
    stop = sample_time(cycles - 1) + 0.02 * T
    inst = "\n".join(
        f"{c.name} (clk {'rstn' if c.reset else 'rsthi'} {c.node}) mash "
        f"frac_word={c.frac_word} n_integer={c.n_integer}"
        for c in CASES
    )
    saves = " ".join(["v(clk)", "v(rstn)"] + [f"v({c.node})" for c in CASES])
    return f"""MASH 1-1-1 Verilog-A model vs Python golden model

ground 0
load "{osdi}"

model vsrc vsource
model mash mash111

vclk (clk 0) vsrc type="pulse" val0=0 val1={VDD} delay={T:.12g} rise={TR} fall={TR} width={T / 2 - TR:.12g} period={T:.12g}
vrst (rstn 0) vsrc type="pwl" wave=[{pwl_s}]
vrsthi (rsthi 0) vsrc dc={VDD}

{inst}

control
  save {saves}
  analysis tran1 tran stop={stop:.12g} step={T / 20:.12g} maxstep={T / 8:.12g}
endc
"""


def main():
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument("--osdi", default=str(HERE / "mash111.osdi"))
    ap.add_argument("--cycles", type=int, default=CYCLES)
    ap.add_argument("--keep", action="store_true", help="keep the run directory")
    args = ap.parse_args()
    if longest_run(args.cycles, True) < MIN_STEPS:
        sys.exit(f"FAIL: --cycles {args.cycles} leaves no reset-free run of {MIN_STEPS} steps")

    osdi = Path(args.osdi).resolve()
    if not osdi.is_file():
        sys.exit(f"FAIL: {osdi} not found; build it with `make -C {HERE} osdi`")

    run = Path(tempfile.mkdtemp(prefix="mash111_cmp_"))
    (run / "tb.sim").write_text(netlist(osdi, args.cycles))
    res = subprocess.run(["vacask", "tb.sim"], cwd=run, capture_output=True, text=True)
    if res.returncode != 0 or not (run / "tran1.raw").is_file():
        print(res.stdout[-3000:], res.stderr[-3000:])
        sys.exit(f"FAIL: VACASK run failed (exit {res.returncode}), netlist {run / 'tb.sim'}")

    r = rawread(str(run / "tran1.raw")).get()
    t = np.asarray(r["time"])
    ts = np.array([sample_time(k) for k in range(args.cycles)])
    if t[-1] < ts[-1]:
        sys.exit(f"FAIL: transient stopped at {t[-1]:.4g} s, before the last sample")

    fails = 0
    for c in CASES:
        v = np.interp(ts, t, np.asarray(r[c.node]))
        got = np.rint(v).astype(int)
        exp = np.array(golden(c.frac_word, c.n_integer, args.cycles, c.reset))
        run_len = longest_run(args.cycles, c.reset)
        off_grid = int(np.sum(np.abs(v - got) > TOL))
        bad = np.nonzero(got != exp)[0]
        if c.frac_word != 0 and len(set(exp.tolist())) < 3:
            print(f"FAIL {c.name}: golden sequence has no teeth: {sorted(set(exp.tolist()))}")
            fails += 1
        status = "PASS" if (len(bad) == 0 and off_grid == 0) else "FAIL"
        fails += status == "FAIL"
        vals = sorted(set(exp.tolist()))
        print(f"{status} {c.name}: frac_word={c.frac_word:#07x} N_integer={c.n_integer} cycles={len(got)} "
              f"reset-free run={run_len} mismatches={len(bad)} off-grid={off_grid} values={vals}")
        if len(bad):
            k = bad[0]
            print(f"     first mismatch at cycle {k}: got {got[k]} ({v[k]:.6f} V), "
                  f"expected {exp[k]}; got[{k}:{k + 8}]={got[k:k + 8].tolist()} "
                  f"exp={exp[k:k + 8].tolist()}")

    if args.keep:
        print(f"run directory: {run}")
    else:
        for f in run.iterdir():
            f.unlink()
        run.rmdir()
    print(f"{'PASS' if fails == 0 else 'FAIL'}: {len(CASES)} cases x {args.cycles} cycles, "
          f"every case has >= {MIN_STEPS} consecutive steps from reset")
    sys.exit(1 if fails else 0)


if __name__ == "__main__":
    main()
