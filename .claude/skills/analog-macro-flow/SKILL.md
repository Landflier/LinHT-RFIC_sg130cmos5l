---
name: analog-macro-flow
description: Take an analog macro or submodule from `make init-macro` / `make init-submodule` to signed-off `final/` views, step by step, with each step's exit criterion and the skill that covers it. Use when starting an analog macro, adding a submodule cell, or checking which flow step a macro has reached.
---

# Analog macro flow: init to `final/`

This skill is the **sequence**. Each step names its exit criterion and the skill that holds the how-to; follow that skill for the commands. Run every tool through `osic-container`. `<macro>` is the directory under `macros/`, `<cell>` the core cell, `<top>` the wrapper cell that produces `final/`. The worked VACASK macro is `macros/pll_top`.

## Steps

1. **Scaffold** from the repo root:

   ```sh
   make init-macro MACRO=<macro> TYPE=analog          # new macro
   make init-submodule MACRO=<macro> SUB=<sub>        # extra cell in an existing macro
   ```

   A `<macro>` ending in `_top` gives `<cell>` = `<macro>` minus `_top` and `<top>` = `<macro>`; any other name gives `<top>` = `<macro>_top`. A submodule gets its own `specs_`/`sizing_` pair, gnuplot script and CACE datasheet, and runs through the parent Makefile with `CELL=<sub>`, `SIZING_CELL=<sub>`, `TB=<sub>_tb_<analysis>`. Done when the script prints `Initialized …` and its next-step list. Replace the `TODO` author fields (see Gotchas).

2. **Size** each cell: `gmid-sizing`. Done when `scripts/sizing/sizing_<cell>.md` is regenerated and committed with its specs.

3. **Schematic.** Draw `<cell>.sch`/`.sym` and `<top>.sch`/`.sym` in `schematic/xschem/`; a submodule's symbol is placed in its parent's schematic. Done when the symbols carry every interface pin the CACE datasheet will declare.

4. **Testbench.** Copy `macros/_templates/template_tb.sch` to `testbenches/xschem/<cell>_tb_<analysis>.sch` by hand (init creates no testbench), place the DUT, set the supply (the template drives `VDD` at 1.2 V; the specs default to 1.5 V), and write the analyses. Run and read it with `xschem-sim`, always with an explicit `TB=<cell>_tb_<analysis>`. Done when `xschem-sim` steps 2–3 are done for every testbench the cell's specs need. Then add the run to the `sim-all` target of the macro Makefile.

5. **Characterize**: `cace-characterization` on `verification/cace/<cell>.yaml`. Done when every parameter is `Pass` at PVT **and** Monte Carlo (exit criterion 1 of `doc/design_plan.md` §11).

6. **Layout.** Draw `layout/<cell>.gds` and `layout/<top>.gds` in KLayout; `<top>` carries the PR boundary on layer 189 (`make check-boundary`). Add every cell to `klayout-verify-all` and `magic-verify-all` in the macro Makefile (the template lists only `<top>` for KLayout). Verify with `layout-verify` steps 1–2. Done when DRC and LVS are clean in both engines for every cell (§11 criterion 2).

7. **Post-layout.** `layout-verify` steps 3–4: PEX, then re-run the step-4 testbenches on the extracted netlist. Done when the post-PEX results meet spec and the margin is written in the macro `README.md` (§11 criterion 3).

8. **Handoff.** From the macro directory, `make build-top`. It needs the layer-189 boundary and a PEX netlist of `<top>` (step 7). Done when `final/gds/<top>.gds`, `final/lef/<top>.lef`, `final/lib/<top>.lib` and `final/vh/<top>.vh` exist.

9. **Enable.** Add `<macro>` to `MACROS` in the root `Makefile` and fill the `TODO(<macro>)` lines of the macro `README.md`. Done when `make build-<macro>` at the root (macro `all`: both verify-all targets, `build-top`, `sim-all`) exits 0, and the DRC/LVS reports, PEX netlists and `final/` views are committed with the layout.

## Reference

- Scratch run on 2026.11 (#17): `make init-macro MACRO=scratch_t17_top TYPE=analog` gave `core cell: scratch_t17`, `top cell: scratch_t17_top`; `make init-submodule MACRO=scratch_t17_top SUB=scratch_sub` created `specs_`/`sizing_scratch_sub.py`, `plot_scratch_sub.gp`, `scratch_sub.yaml`; `make sizing` and `make sizing SIZING_CELL=scratch_sub` exited 0; the copied template as `scratch_t17_tb_op` simulated `op1` to `op1.raw` (VDD = 1.2 V).

## Gotchas

<!-- Dated one-liners, newest first. Add one in the same PR whenever a tool fails or a workaround is found. Link the issue or PR. -->

- 2026-12-13: the template README and the CACE datasheet skeleton point at `macros/inverter` as the worked example; it runs ngspice. Use `macros/pll_top`. (#17)
- 2026-12-13: in the container `git config user.name` is empty, so init writes `Author: TODO` and `SPDX-FileCopyrightText: 2026 TODO` into the scaffolded files and `designer: TODO` into the CACE datasheet. (#17)
- 2026-12-13: the Xschem "Load waves" launcher of `template_tb.sch` reads `<tb>.raw`; VACASK writes `<analysis>.raw` (`op1.raw`). Read the raw file by analysis name (`xschem-sim` step 3). (#14, #17)
- 2026-12-13: the Makefile default `TB=$(CELL)_tb_tran` resolves to `<top>_tb_tran`, which init never creates, and `make sim-xschem` on it exits 0 having simulated nothing. Pass `TB=` every time. (#17)
- 2026-12-13: neither init script copies `macros/_templates/template_tb.sch`; it is only the xschemrc start sheet. Copy it by hand (step 4). (#14, #17)
