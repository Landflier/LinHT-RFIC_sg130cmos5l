---
name: digital-macro-flow
description: Take a digital macro from `make init-macro TYPE=digital` through RTL lint, cocotb simulation, LibreLane hardening and gate-level cocotb to `final/` views, plus the Verilog-A behavioral model that stands in for it in VACASK closed-loop simulations. Use when starting or hardening a digital macro, running its RTL or gate-level tests, or modelling a digital block for a PLL simulation.
---

# Digital macro flow: init to `final/`

This skill is the **sequence**. Each step names its exit criterion; run every command through `osic-container`, from the macro directory unless stated. `<macro>` is the directory under `macros/`, `<cell>` the core module, `<top>` the wrapper LibreLane hardens (naming as in `analog-macro-flow` step 1). The template is `macros/_templates/digital/`. `macros/counter` is the worked example on 2026.11: RTL, testbenches, LibreLane config, and a VACASK gate-level Xschem testbench on the hardened netlist (`make sim-gl-xschem`: `generate-vacask`, then `sim-xschem`).

## Steps

1. **Scaffold** from the repo root:

   ```sh
   make init-macro MACRO=<macro> TYPE=digital            # new macro
   make init-submodule MACRO=<macro> SUB=<sub> TYPE=digital   # extra module: rtl/<sub>.sv + Verilog and cocotb testbenches
   ```

   Replace the `TODO` author fields (`analog-macro-flow` Gotchas). A submodule then needs `lint-verilog CELL=<sub>` in `lint-verilog-all` and its file in `MODULES_SYNTH`, and in `VERILOG_FILES` of `flow/librelane/config.yaml`. Its testbenches drive the active-high `reset_i` of a core-level cell (the top's drive `reset_n_i`). Done when the script prints `Initialized …`, no scaffolded file carries a `TODO` author, and a submodule is listed in all three places.

2. **RTL and lint.** Write `rtl/constants.sv` (shared `` `define``s, compiled first), `rtl/<cell>.sv`, `rtl/<top>.sv`.

   ```sh
   make lint-verilog-all              # or: make lint-verilog CELL=<sub>
   ```

   Done when it exits 0 and Verilator prints no `%Warning` or `%Error`.

3. **RTL simulation**, both testbenches:

   ```sh
   make sim-rtl-verilog               # Icarus, self-checking: PASS line or a FAIL: line
   make sim-rtl-cocotb                # cocotb + Icarus; CELL=<sub> for a submodule
   ```

   The cocotb runner exits non-zero when a test fails or no test runs, so `make` stops there. Waves: `testbenches/cocotb/sim_build/<top>.fst`. Done when both exit 0, Icarus prints `PASS: simulation complete.` and the cocotb summary reads `FAIL=0`.

4. **Harden.** Set `DIE_AREA`, `CLOCK_PERIOD` and the pin sides in `flow/librelane/config.yaml` and `pin_order.cfg`, then run with the long-run pattern of `osic-container`:

   ```sh
   make build-top     # librelane, copy-reports, copy-final, copy-netlist, copy-render, render-gds
   ```

   `make librelane` alone reruns only the flow; its run directory is `flow/librelane/runs/RUN_<date>/`. Done when it exits 0 and `verification/` shows: `stapostpnr_summary.rpt` 0 setup and 0 hold violations at all six corners, `lvs.netgen.rpt` `Circuits match uniquely.`, `drc.magic.rpt` `COUNT: 0`, every rule 0 in `drc.klayout.json`.

5. **Symbol.** For a new macro, once: `make symbol-gl` writes `schematic/xschem/<top>.sym` from `netlist/pnl/<top>.pnl.v`. Edit it by hand and commit it; it is a source file. After every later hardening run, `make symbol-check`. Done when `symbol-check` exits 0 and prints `<n> pins match the <n> ports`.

6. **Gate level.**

   ```sh
   make sim-gl-cocotb                 # GL=1: final/nl/<top>.nl.v + the PDK standard-cell Verilog
   ```

   It reads `final/nl/`, so it runs after step 4. Done when it exits 0 and the cocotb summary reads `FAIL=0` (same tests as step 3).

7. **Behavioral model for VACASK.** A digital block inside a closed-loop analog simulation (the PLL) is a Verilog-A model, not its netlist; step 6 checks the gate level. The worked model is `models/verilog-a/mash111/`: `mash111.va`, a Makefile, and `compare_mash111.py`, which runs VACASK and checks the model against the Python golden model cycle for cycle. A new model `models/verilog-a/<model>/` gets the same three files; read the Gotchas before writing one. From the repo root:

   ```sh
   make -C models/verilog-a/<model> osdi      # openvaf-r -> <model>.osdi (gitignored)
   make -C models/verilog-a/<model> compare   # builds, then checks against the golden model
   ```

   In an Xschem testbench (start from `testbenches/xschem/<cell>_tb_op.sch`), put the model into a `simulator_commands.sym` block with `simulator=vacask` (path relative to `testbenches/xschem/simulations/`, where VACASK runs):

   ```
   load "../../../../../models/verilog-a/<model>/<model>.osdi"
   model <name> <module>
   x<inst> (<nodes>) <name> <param>=<value> ...
   ```

   Run it with `xschem-sim` (`make sim-xschem TB=<tb>`). Done when `compare` prints `PASS: …` and exits 0, and the testbench log shows `Running analysis` for every analysis.

8. **Handoff.** `make build-top` has copied the views from the gitignored `flow/final/`: `final/{gds,lef,lib,nl,pnl,spef,vh}/`, `netlist/{nl,pnl,spice}/`, `verification/*.rpt`, `render/img/`; `magic-pex` (step 9) adds `netlist/pex/<top>_magic_pex_3.spice` and `schematic/xschem/<top>_pex.sym`. None is gitignored: commit them with the RTL they came from. Done when `final/gds/<top>.gds`, `final/lef/<top>.lef`, `final/lib/nom_*/` (six corners) and `final/vh/<top>.vh` exist and step 6 passes on that `final/nl/`.

9. **Enable.** Add `<macro>` to `MACROS` in the root `Makefile` and fill the `TODO(<macro>)` lines of the macro `README.md`. Done when `make build-<macro>` at the root exits 0 (macro `all`: `lint-verilog-all`, `build-top`, `magic-pex`, `sim-all`); a failing cocotb test fails it.

## Reference

- Scratch run on 2026.11 (#16), macro from `make init-macro MACRO=scratch_t16b TYPE=digital` (template as fixed in #16, scaffold unedited), quoted as exit status, wall time:
  - `init-macro` 0, 0.2 s; `init-submodule … SUB=scratch_sub TYPE=digital` 0, 0.1 s
  - submodule as scaffolded: `lint-verilog CELL=scratch_sub` 0, 0.2 s; `sim-rtl-verilog CELL=scratch_sub` 2; `sim-rtl-cocotb CELL=scratch_sub` `FAIL=1` (the testbenches drove the top's `reset_n_i`, fixed in #22; exit 0 before #19, 2 after)
  - `lint-verilog-all` 0, 0.5 s; `sim-rtl-verilog` 0, 0.04 s; `sim-rtl-cocotb` 0, 1.8 s (`TESTS=1 PASS=1 FAIL=0`): standalone on an identical earlier scaffold, again inside `build-scratch_t16b`
  - `build-top` 0, 149 s; reports: 0 setup and 0 hold violations at all six corners, `Circuits match uniquely.`, Magic `COUNT: 0`, KLayout all rules 0
  - `symbol-gl` 0, 0.1 s; `symbol-check` 0, 0.2 s (`6 pins match the 6 ports`); `sim-gl-cocotb` 0, 1.8 s (`FAIL=0`; the build read `final/nl/scratch_t16b_top.nl.v` and `sg13cmos5l_stdcell.v`)
  - `make build-scratch_t16b` (root) 0, 168 s; `magic-pex` wrote `netlist/pex/scratch_t16b_top_magic_pex_3.spice`, both cocotb summaries `FAIL=0`
  - `sim-xschem TB=scratch_t16b_tb_mash` (step 7 block, 64 clocks at 32 MHz) 0, 0.5 s; `ndiv` matched `67 + Mash111.step(0x9E3B7)` on 62 of 62 cycles
- Scratch run on 2026.11 (#19), `make init-macro MACRO=scratch_t19 TYPE=digital` plus `build-top` (exit 0), with one extra `assert False` test: `sim-rtl-cocotb`, `sim-gl-cocotb` and `sim-all` exit 0 with `TESTS=2 PASS=1 FAIL=1` before the fix, 2 after; without the extra test all three exit 0 (`TESTS=1 PASS=1 FAIL=0`). `counter` `sim-rtl-cocotb`: exit 0, `TESTS=4 PASS=4 FAIL=0`; with an injected failing test exit 2, `TESTS=5 PASS=4 FAIL=1`; with `COCOTB_TEST_FILTER=nomatch_xyz` (no test runs) exit 2.
- Scratch run on 2026.11 (#22), `make init-macro MACRO=scratch_t22 TYPE=digital` then `make init-submodule MACRO=scratch_t22 SUB=scratch_sub TYPE=digital`, scaffold unedited: `sim-rtl-verilog CELL=scratch_sub` 0 (`PASS: simulation complete.`), `sim-rtl-cocotb CELL=scratch_sub` 0 (`TESTS=1 PASS=1 FAIL=0`), `lint-verilog CELL=scratch_sub` 0; the top's `sim-rtl-verilog` and `sim-rtl-cocotb` still 0. Before the fix: 2 (`port ``reset_n_i'' is not a port`) and 2 (`FAIL=1`).
- MASH model on 2026.11 (#16): `osdi` 0, 0.6 s; `compare` 0, 11.3 s, `PASS: 6 cases x 4200 cycles`.
- `macros/counter` on 2026.11 (#20), the root `regression` steps: `librelane-magicdrc` 0, 147 s; `copy-final`, `copy-netlist` 0; `sim-gl-cocotb` 0, 1.9 s (`TESTS=4 PASS=4 FAIL=0`); `sim-gl-xschem` 0, 200 s (2 µs transient; the count runs 0 to 3, holds through the enable pause, then 3 to 48).
- `sim-xschem` in the digital template is the same VACASK target as in the analog template (`xschem-sim`). The hardened `netlist/spice/<top>.spice` and the `magic-pex` output are SPICE; VACASK reads them only after `scripts/pex_to_vacask.py` (`layout-verify`). For the hardened netlist, first drop LibreLane's empty black-box cell stubs (and the decap/fill instances) with `scripts/spice_strip_blackboxes.py`, then include the PDK's `libs.ref/sg13cmos5l_stdcell/vacask/sg13cmos5l_stdcell.inc` by full path: `macros/counter` `generate-vacask` does all of it.

## Gotchas

<!-- Dated one-liners, newest first. Add one in the same PR whenever a tool fails or a workaround is found. Link the issue or PR. -->

- 2026-12-13: the chip-level `flow/librelane/config.yaml` stopped at load on 2026.11 (`Path provided for variable 'CELL_LIBS.*_fast_1p32V_m40C[0]' is invalid`: the deprecated `LIB` listed `.lib` files). It now has `CELL_LIBS` (PDK `.lib.gz`), `PAD_LIBS` (the custom IO `.lib` files) and the SRAM `.lib.gz`. Netgen LVS then failed with 3 errors (`sg13cmos5l_IOPadAnalog` `padbare` `(no matching pin)`), because the custom pad's LEF and Verilog have `padbare` and the PDK's pad SPICE models do not; `PAD_SPICE_MODELS` now names `ip/sg13cmos5l_io_custom/spice/sg13cmos5l_io.spi`, which has the pin. Root `sim-rtl-cocotb` needs the `final/vh/` stubs of the inverter, the bondpad and both logos (a clean-tree run stopped at `sg13cmos5l_ip__bondpad_70x70.vh: No such file or directory`); the regression runs it after inverter `build-top`, `build-bondpad` and `build-logos` (`TESTS=6 PASS=6 FAIL=0`). (#23)
- 2026-12-13: root `make sim-rtl-cocotb` stops at the build (`macros/inverter/final/vh/inverter_top.vh: No such file or directory`, exit 2): `chip_top_tb.py` lists `macros/inverter/final/vh/inverter_top.vh`, and no `macros/inverter/final/` is committed (the inverter `verilog` target writes it). Its cocotb tests did not run, before or after #19. (Found working on #19.)
- 2026-12-13: cocotb's `Runner.test()` returns normally when a test fails, so `sim-rtl-cocotb`, `sim-gl-cocotb` and `sim-all` exited 0 with `FAIL=1` (#16). The runners (template, `counter`, root `chip_top`) now pass its results file to `get_results()` and exit 1 on a failed or missing test; a testbench written without that check passes silently again. (#19)
- 2026-12-13: LibreLane 3.1 on 2026.11 rejects a comment line before the first `#N`/`#S`/`#E`/`#W` in `pin_order.cfg` (`identifier/regex '#' requires a direction to be set first`, step `Odb.CustomIOPlacement`). The template's `TODO` line moved into `config.yaml`. (#16)
- 2026-12-13: the 2026.11 PDK ships the standard-cell Liberty files as `.lib.gz`; a config listing `….lib` stops LibreLane at load (`Path provided for variable 'CELL_LIBS…' is invalid`). The template and `macros/counter` (#20) now list `.lib.gz` under `CELL_LIBS`; the chip-level `flow/librelane/config.yaml` followed in #23. (#16)
- 2026-12-13: `openvaf-r` keeps no Verilog-A state between evaluations: module variables restart at 0 on every Newton iteration, an `@(initial_step)` body runs on every evaluation, and `@(cross)`, `@(timer)` and `transition()` do not compile. A hard `if` on `V(clk)` driving `V(out) <+` aborts the transient (`Timestep too small`). Keep clocked state in internal nodes (master-slave latches with `ddt`, `tanh` clock gates, see `models/verilog-a/mash111/mash111.va`). (Found building the MASH model, #15.)
- 2026-12-13: a Verilog-A parameter is settable on a VACASK instance line only with `type = "instance"` in its attribute (else `Parameter 'x' not found`; it is a model parameter), and VACASK sees the name in lower case (`n_integer=`, not `N_integer=`). (Found building the MASH model, #15.)
- 2026-12-13: `openvaf-r` has no `genvar`, and node bus bit-selects need constant indices; unroll repeated node code with `` `define `` macros. (Found building the MASH model, #15.)
