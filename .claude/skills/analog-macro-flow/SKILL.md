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

   A `<macro>` ending in `_top` gives `<cell>` = `<macro>` minus `_top` and `<top>` = `<macro>`; any other name gives `<top>` = `<macro>_top`. `init-macro` also writes the starter testbench `testbenches/xschem/<cell>_tb_op.sch` (step 4). A submodule gets its own `specs_`/`sizing_` pair, gnuplot script and CACE datasheet, and runs through the parent Makefile with `CELL=<sub>`, `SIZING_CELL=<sub>`, `TB=<sub>_tb_<analysis>`. Replace the `TODO` author fields (see Gotchas). Done when the script prints `Initialized …` and its next-step list, and no scaffolded file carries a `TODO` author.

2. **Size** each cell: `gmid-sizing`. Done when `scripts/sizing/sizing_<cell>.md` is regenerated and committed with its specs.

3. **Schematic.** Draw `<cell>.sch`/`.sym` and `<top>.sch`/`.sym` in `schematic/xschem/`; a submodule's symbol is placed in its parent's schematic. Done when the symbols carry every interface pin the CACE datasheet will declare.

4. **Testbench.** Start from `testbenches/xschem/<cell>_tb_op.sch`, the copy of `macros/_templates/template_tb.sch` that init wrote and the default `TB` of `make sim-xschem`. The template drives `VDD` from one `var vdd=` (1.2 V) in its control block: set it to the macro's supply (`VDD` in `specs_<cell>.py`). Place the DUT and write the analyses. Start each further testbench `<cell>_tb_<analysis>.sch` from the same template. Run and read each with `xschem-sim`, and add each run to the `sim-all` target of the macro Makefile. Done when `xschem-sim` steps 2–3 are done for every testbench the cell's specs need, and `sim-all` runs each of them.

5. **Characterize**: `cace-characterization` on `verification/cace/<cell>.yaml`. Done when every parameter is `Pass` at PVT **and** Monte Carlo (exit criterion 1 of `doc/design_plan.md` §11).

6. **Layout.** Draw `layout/<cell>.gds` and `layout/<top>.gds` in KLayout; `<top>` carries the PR boundary on layer 189 (`make check-boundary`). Add every cell to `klayout-verify-all` and `magic-verify-all` in the macro Makefile (the template lists only `<top>` for KLayout). Verify with `layout-verify` steps 1–2. Done when DRC and LVS are clean in both engines for every cell (§11 criterion 2).

7. **Post-layout.** `layout-verify` steps 3–4: PEX, then re-run the step-4 testbenches on the extracted netlist. Done when the post-PEX results meet spec and the margin is written in the macro `README.md` (§11 criterion 3).

8. **Handoff.** From the macro directory, `make build-top`. It needs the layer-189 boundary and a PEX netlist of `<top>` (step 7). Done when `final/gds/<top>.gds`, `final/lef/<top>.lef`, `final/lib/<top>.lib` and `final/vh/<top>.vh` exist.

9. **Enable.** Add `<macro>` to `MACROS` in the root `Makefile` and fill the `TODO(<macro>)` lines of the macro `README.md`. Done when `make build-<macro>` at the root (macro `all`: both verify-all targets, `build-top`, `sim-all`) exits 0, and the DRC/LVS reports, PEX netlists and `final/` views are committed with the layout.

## Reference

- Scratch run on 2026.11 (#17): `make init-macro MACRO=scratch_t17_top TYPE=analog` gave `core cell: scratch_t17`, `top cell: scratch_t17_top`; `make init-submodule MACRO=scratch_t17_top SUB=scratch_sub` created `specs_`/`sizing_scratch_sub.py`, `plot_scratch_sub.gp`, `scratch_sub.yaml`; `make sizing` and `make sizing SIZING_CELL=scratch_sub` exited 0; the copied template as `scratch_t17_tb_op` simulated `op1` to `op1.raw` (VDD = 1.2 V).
- Review fixes on 2026.11 (#13): `make init-macro MACRO=scratch_rva_top TYPE=analog` wrote `testbenches/xschem/scratch_rva_tb_op.sch`; `make sim-xschem` (default `TB`) exited 0 with `Running analysis 'op1'.`; `make sim-xschem TB=does_not_exist` exited 2 with `ERROR: no testbench testbenches/xschem/does_not_exist.sch. …`.

## Gotchas

<!-- Dated one-liners, newest first. Add one in the same PR whenever a tool fails or a workaround is found. Link the issue or PR. -->

- 2026-12-13: in the container `git config user.name` is empty, so init writes `Author: TODO` and `SPDX-FileCopyrightText: 2026 TODO` into the scaffolded files and `designer: TODO` into the CACE datasheet. (#17)
