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

- Run times on 2026.11, scratch macro from the unedited template (#16): `init-macro` 0.2 s, `init-submodule` 0.1 s, `lint-verilog-all` 0.5 s, `sim-rtl-verilog` 0.04 s, `sim-rtl-cocotb` 1.8 s, `build-top` 149 s, `symbol-gl` 0.1 s, `symbol-check` 0.2 s, `sim-gl-cocotb` 1.8 s, root `make build-<macro>` 168 s, a step 7 testbench (64 clocks at 32 MHz) 0.5 s.
- MASH model on 2026.11 (#16): `osdi` 0.6 s; `compare` 11.3 s, `PASS: 6 cases x 4200 cycles`.
- `macros/counter` on 2026.11 (#20): `librelane-magicdrc` 147 s; `sim-gl-cocotb` 1.9 s (`TESTS=4 PASS=4 FAIL=0`); `sim-gl-xschem` 200 s (2 µs transient; the count runs 0 to 3, holds through the enable pause, then 3 to 48).
- `sim-xschem` in the digital template is the same VACASK target as in the analog template (`xschem-sim`). The hardened `netlist/spice/<top>.spice` and the `magic-pex` output are SPICE; VACASK reads them only after `scripts/pex_to_vacask.py` (`layout-verify`). For the hardened netlist, first drop LibreLane's empty black-box cell stubs (and the decap/fill instances) with `scripts/spice_strip_blackboxes.py`, then include the PDK's `libs.ref/sg13cmos5l_stdcell/vacask/sg13cmos5l_stdcell.inc` by full path: `macros/counter` `generate-vacask` does all of it.

## Gotchas

<!-- Dated one-liners, newest first. Add one in the same PR whenever a tool fails or a workaround is found. Link the issue or PR. -->

- 2026-12-13: root `make sim-rtl-cocotb` reads the `final/vh/` stubs of the inverter, the bondpad and both logos, and none is committed: on a clean tree it stops at the build (`sg13cmos5l_ip__bondpad_70x70.vh: No such file or directory`). Run inverter `build-top`, `build-bondpad` and `build-logos` first, as `make regression` does. (#23)
- 2026-12-13: the chip-level `flow/librelane/config.yaml` stopped at load on 2026.11 (`Path provided for variable 'CELL_LIBS.*_fast_1p32V_m40C[0]' is invalid`): its deprecated `LIB` listed `.lib` files. It now has `CELL_LIBS` (PDK `.lib.gz`), `PAD_LIBS` (the custom IO `.lib` files) and the SRAM `.lib.gz`. (#23)
- 2026-12-13: `macros/counter` now lists `.lib.gz` under `CELL_LIBS` (the `.lib.gz` entry below) and simulates its gate level with VACASK (`generate-vacask`); its `librelane` runs on 2026.11. (#20)
- 2026-12-13: cocotb's `Runner.test()` returns normally when a test fails, so `sim-rtl-cocotb`, `sim-gl-cocotb` and `sim-all` exited 0 with `FAIL=1` (#16). The runners (template, `counter`, root `chip_top`) now pass its results file to `get_results()` and exit 1 on a failed or missing test; a testbench written without that check passes silently again. (#19)
- 2026-12-13: LibreLane 3.1 on 2026.11 rejects a comment line before the first `#N`/`#S`/`#E`/`#W` in `pin_order.cfg` (`identifier/regex '#' requires a direction to be set first`, step `Odb.CustomIOPlacement`). The template's `TODO` line moved into `config.yaml`. (#16)
- 2026-12-13: the 2026.11 PDK ships the standard-cell Liberty files as `.lib.gz`; a config listing `….lib` stops LibreLane at load (`Path provided for variable 'CELL_LIBS…' is invalid`). The template now lists `.lib.gz` under `CELL_LIBS`; `macros/counter` and the chip-level `flow/librelane/config.yaml` still list `.lib` (`counter` also uses one in `generate-xspice`). (#16)
- 2026-12-13: `openvaf-r` keeps no Verilog-A state between evaluations: module variables restart at 0 on every Newton iteration, an `@(initial_step)` body runs on every evaluation, and `@(cross)`, `@(timer)` and `transition()` do not compile. A hard `if` on `V(clk)` driving `V(out) <+` aborts the transient (`Timestep too small`). Keep clocked state in internal nodes (master-slave latches with `ddt`, `tanh` clock gates, see `models/verilog-a/mash111/mash111.va`). (Found building the MASH model, #15.)
- 2026-12-13: a Verilog-A parameter is settable on a VACASK instance line only with `type = "instance"` in its attribute (else `Parameter 'x' not found`; it is a model parameter), and VACASK sees the name in lower case (`n_integer=`, not `N_integer=`). (Found building the MASH model, #15.)
- 2026-12-13: `openvaf-r` has no `genvar`, and node bus bit-selects need constant indices; unroll repeated node code with `` `define `` macros. (Found building the MASH model, #15.)
