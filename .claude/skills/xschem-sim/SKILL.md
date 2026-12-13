---
name: xschem-sim
description: Simulate an Xschem testbench of a macro in batch mode with VACASK (`make sim-xschem`), write VACASK control blocks, and read the raw results. Use when running, writing or debugging a testbench simulation.
---

# Simulate an Xschem testbench with VACASK

The repo simulates with **VACASK only**. Run every command through the `osic-container` skill. `<macro>` is a directory under `macros/`.

## Steps

1. **Check the testbench.** Testbenches are `macros/<macro>/testbenches/xschem/<TB>.sch`. A VACASK testbench carries two `simulator_commands.sym` blocks with `simulator=vacask`: a model block (`include "sg13cmos5l_vacask_common.lib"` plus corner libs with `section=`) and a `control … endc` block with the analyses. Done when both blocks exist and every analysis the task needs is in the control block.

2. **Run** from the macro directory:

   ```sh
   make sim-xschem TB=<TB>
   ```

   Xschem netlists to `testbenches/xschem/simulations/<TB>.spectre`; VACASK runs there. The target first checks the svaricap patch against the live PDK (see Reference). Done when `make` exits 0 and the log shows `Running analysis '<name>'` for every analysis.

3. **Read the results.** VACASK names each raw file after its **analysis**, not the testbench (`analysis tran1 tran …` writes `tran1.raw`). Read it with VACASK's Python module, already on the container's `PYTHONPATH`:

   ```python
   from vacask.rawfile import rawread      # not the `rawfile` alias (see Gotchas)
   r = rawread("tran1.raw").get(sweeps=1)   # sweeps=N: outer sweep levels
   r.names                                  # attribute, not a method
   for g in range(r.sweepGroups):
       x = r.sweepData(g)["phdel"]          # swept variable's value
       up = r[g, "up"]                      # vector of group g
   ```

   Done when every quantity the task asked for is quoted with its unit, or the failing netlist line is quoted.

## Writing control blocks

- Put every tunable value in `var` statements at the top of `control`. Netlist `parameters` are invisible to control-block expressions ("Variable or constant 'x' not defined"); `var` values are visible in both. One `var` statement cannot see its own other assignments: put dependent definitions on separate lines (`var fref=10e6` then `var T=1/fref`).
- Sweep a circuit variable, never an instance parameter bound to an expression ("Failed to bind sweep parameters"): `sweep ph variable="phdel" from=… to=…`, with the instance using `delay=phd+phdel`.
- `mode="lin" points=N` gives **N+1** points; use an even N to hit the midpoint.
- `save default` in `tran` saves every hierarchical node (`x1:XREF:net5`, device internals). Raw files reach hundreds of MB (`pll_top/pdf_tb`: 389 MB); restrict saves on long transients: `save v('x1:RST')` (single quotes around hierarchical names, separator `:`).
- Only `simulator_commands.sym` blocks are filtered by simulator. A `code.sym` block lands in every netlist whatever its `simulator=` says.

## Reference

- **Models:** the PDK's own VACASK tree, `$PDK_ROOT/ihp-sg13cmos5l/libs.tech/vacask/{models,osdi}`, found through the container's default `.vacaskrc.toml`. Corner sections: `mos_tt` (MOSlv/MOShv), `res_typ`, `dio_tt`; mismatch and statistical libraries ship alongside for Monte Carlo.
- **Svaricap patch:** `models/vacask/ihp-sg13cmos5l/` holds an exact patched copy of the PDK's `sg13_hv_svaricap` libraries (VACASK rejects their `v(2,4)` terms, which the PDK multiplies by zero). `scripts/vacask_patch_svaricap.py` regenerates it; `make sim-xschem` stops with `stale VACASK svaricap patch` when the PDK moves, and the fix is to run the script and commit `models/vacask/`.
- **Standard cells:** the PDK symbols carry `spectre_format`, and the netlister writes each cell's subcircuit into the netlist. A testbench includes no standard-cell library.
- `testbenches/xschem/simulations/` is gitignored.
- Run time in the 2026.11 container: `pll_top/pdf_tb` (42-point phase sweep of a transient) ≈ 105 s, so use the long-run pattern from `osic-container`.

## Gotchas

<!-- Dated one-liners, newest first. Add one in the same PR whenever a tool fails or a workaround is found. Link the issue or PR. -->

- 2026-12-13: `openvaf-r` keeps no Verilog-A state between evaluations: module variables restart at 0 on every Newton iteration, an `@(initial_step)` body runs on every evaluation, and `@(cross)`, `@(timer)` and `transition()` do not compile. A hard `if` on `V(clk)` driving `V(out) <+` aborts the transient (`Timestep too small`). Keep clocked state in internal nodes (master-slave latches with `ddt`, `tanh` clock gates, see `models/verilog-a/mash111/mash111.va`). (Found building the MASH model, #15.)
- 2026-12-13: a Verilog-A parameter is settable on a VACASK instance line only with `type = "instance"` in its attribute (else `Parameter 'x' not found`; it is a model parameter), and VACASK sees the name in lower case (`n_integer=`, not `N_integer=`). (Found building the MASH model, #15.)
- 2026-12-13: `openvaf-r` has no `genvar`, and node bus bit-selects need constant indices; unroll repeated node code with `` `define `` macros. (Found building the MASH model, #15.)
- 2026-12-13: `make sim-xschem` exits 0 when `<TB>.sch` does not exist: xschem logs `unable to open file`, writes a stub netlist, and VACASK runs no analysis. Exit 0 alone is no proof; check the log for `Running analysis` and the raw file for each analysis. (#17)
- 2026-12-13: VACASK stops with `Circuit has no unknowns` on a testbench with no sources or devices (the old empty `template_tb.sch`). The template now drives `VDD`/`VSS` from `Script_VACASK`; keep at least one source in a new testbench. (#14)
- 2026-12-02: import `from vacask.rawfile import rawread`. The container's top-level `rawfile` is an alias that swaps itself in `sys.modules`; imported from parallel threads (CACE jobs) it fails with `cannot import name 'rawread' from 'rawfile'`. (Found building the CACE VACASK plugin.)
- 2026-12-02: on 2026.11 an `include "sg13cmos5l_stdcell.inc"` in the model block fails with `A model/subcircuit with name 'sg13cmos5l_nand2_1' already exists`, because the netlister now emits the cells itself. Remove the include. (Found moving to 2026.11.)
- 2026-12-02: the PDK's `sg13_hv_svaricap` fails in VACASK with `Function 'v' not found`; it works only through the repo's `.vacaskrc.toml` (the Makefile passes it). Patched C–V matches ngspice to 0.000 % over −1.2…+1.2 V. (Found moving to 2026.11.)
- 2026-12-02: the template example macros `inverter` and `counter` still run ngspice and are left as upstream examples; do not use them as VACASK references. (Repo decision.)
