---
name: xschem-sim
description: Simulate an Xschem testbench of a macro in batch mode with ngspice or VACASK (`make sim-xschem`), and read its results. Use when running, re-running or debugging a testbench simulation.
---

# Simulate an Xschem testbench

Run every command through the `osic-container` skill. `<macro>` is a directory under `macros/`.

## Steps

1. **Pick the testbench and simulator.** Testbenches are `macros/<macro>/testbenches/xschem/<TB>.sch`.
   - Find the analyses the testbench carries: `grep -n -E '\.control|analysis|spectre' <TB>.sch`. A testbench with a `.control` block runs on ngspice; one with only Spectre-syntax analyses runs on VACASK only.
   - `SIM=vacask` works only where the macro Makefile defines `SIM` (`grep -n '^SIM' macros/<macro>/Makefile`). Today that is `pll_top` alone; elsewhere ngspice runs whatever you pass.
   - Find netlist includes: `grep -n '\.include' <TB>.sch`. An include of `netlist/pex/<cell>_*_pex_<N>.spice` needs that PEX netlist first (`make magic-pex CELL=<cell> EXT_MODE=<N>` in the macro directory).

   Done when you know the TB name, the simulator, and that every include exists.

2. **Run** from the macro directory:

   ```sh
   make sim-xschem TB=<TB> [SIM=ngspice|vacask]
   ```

   Xschem netlists the testbench to `testbenches/xschem/simulations/<TB>.spice` (ngspice) or `<TB>.spectre` (VACASK), then runs the simulator there. Done when `make` exits 0.

3. **Read the results.**
   - `.meas` and `print` results from a `.control` block appear in the run log (for example `vgsp_at_vcm = 7.450587e-01`).
   - Waveforms land in `testbenches/xschem/simulations/<TB>.raw`.
   - `Warning: command 'plot' is not available during batch simulation` is expected and harmless.

   Done when every quantity the task asked for is quoted with its unit, or the failure line is quoted.

## Reference

- `testbenches/xschem/simulations/` is gitignored; simulation outputs never enter a commit.
- Approximate run times measured in the 2026.08 container: inverter DC sweep (ngspice) ≈ 1 s; `pll_top/pdf_tb` transient (VACASK) ≈ 120 s, which needs the long-run pattern from `osic-container`.

## Gotchas

<!-- Dated one-liners, newest first. Add one in the same PR whenever a tool fails or a workaround is found. Link the issue or PR. -->

- 2026-12-02: every `macros/inverter` testbench includes `netlist/pex/inverter_magic_pex_3.spice`; without it ngspice stops with `Could not find include file`. Run `make magic-pex CELL=inverter EXT_MODE=3` first (≈ 3 s). (Found writing this skill.)
- 2026-12-02: `macros/pll_top` `pdf_tb` has no ngspice control block; with `SIM=ngspice` it fails with `No simulations run!`. Use `SIM=vacask`. (Found writing this skill.)
- 2026-12-02: `SIM=vacask` on a template macro (`inverter`) silently runs ngspice, because only `pll_top`'s Makefile defines `SIM`. (Found writing this skill.)
