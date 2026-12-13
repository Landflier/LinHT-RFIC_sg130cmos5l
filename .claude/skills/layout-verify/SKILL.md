---
name: layout-verify
description: Verify a cell's layout with the dual-engine flow (KLayout + Magic DRC, KLayout + Netgen LVS), extract parasitics (Magic or KPEX), read the reports, and simulate the extracted netlist in VACASK. Use when checking DRC/LVS, running PEX, or setting up a post-layout simulation.
---

# Verify a layout and extract parasitics

Run every command through the `osic-container` skill, from `macros/<macro>/`. Inputs: `layout/<cell>.gds` (or `<cell>.klay.gds`), `schematic/xschem/<cell>.sch` and `<cell>.sym`.

## Steps

1. **DRC, both engines.**

   ```sh
   make klayout-drc CELL=<cell> [DRC_LEVEL=precheck|macro|regular]   # default macro
   make magic-drc CELL=<cell>
   ```

   Read the result with `sak-report.py` (add `--json` for one machine-readable object):

   ```sh
   sak-report.py verification/drc/<cell>.klayout.drc/<cell>_<cell>_main.lyrdb
   sak-report.py verification/drc/<cell>.magic.drc/<cell>.magic.drc.rpt
   ```

   Done when both report `0 DRC violation(s)`.

2. **LVS, both engines.** Each target first netlists the schematic for its engine.

   ```sh
   make klayout-lvs CELL=<cell>
   make magic-lvs CELL=<cell>
   sak-report.py verification/lvs/<cell>.klayout.lvs/<cell>.lvsdb verification/lvs/<cell>.magic.lvs/<cell>.lvs.out
   ```

   Done when both report `match` with equal device and net counts (layout/schematic).

3. **PEX.** `EXT_MODE`: 1 = C decoupled, 2 = C coupled, 3 = RC (KPEX treats 1 as 2).

   ```sh
   make magic-pex CELL=<cell> EXT_MODE=3      # or: make klayout-pex CELL=<cell> EXT_MODE=3
   ```

   Each writes three files to `netlist/pex/`: `<cell>_<engine>_pex_<N>.spice`, and its VACASK conversion `<cell>_<engine>_pex_<N>.inc` plus `.options.inc`. The subcircuit is `<cell>_pex`, pins in the order of `schematic/xschem/<cell>_pex.sym`, which the target regenerates from `<cell>.sym`. Done when the target exits 0 and the three files exist.

4. **Post-layout simulation (VACASK).** In the testbench, place `<cell>_pex.sym` instead of `<cell>.sym` (worked examples: `macros/inverter/testbenches/xschem/*_pex.sch`), and add to the model block:

   ```
   include "cornerRES.lib" section=res_typ          // extracted ptap1 substrate taps live here
   include "<abs path>/netlist/pex/<cell>_<engine>_pex_<N>.inc"
   ```

   Put the companion `.options.inc` contents (`options scale=1.0`) inside `control`, before the analyses. Then run as in `xschem-sim`. Done when the post-layout result is quoted next to the schematic one.

## Reference

- `scripts/pex_to_vacask.py <netlist>.spice` converts any SPICE PEX netlist (it wraps KLayout-PEX's converter); both PEX targets call it.
- `kpex extract --2.5D --netlist-format vacask --out-netlist <file>.inc` writes VACASK directly from KPEX's 2.5D engine. Its subcircuit adds a substrate pin `'sub!'` first and orders the others itself, so instantiate it by its own `subckt` line.
- `check-ports` exists only in the root Makefile (chip top). Macro PEX targets run `scripts/check_pex_ports.py` themselves.
- Measured on the template inverter in the 2026.11 container: KLayout DRC 8 s, Magic DRC 1 s, KLayout LVS 7 s, Magic LVS 1 s, Magic PEX 1 s, KPEX (Magic engine) 2 s, KPEX 2.5D 13 s. DC switching threshold: schematic 745.07 mV, Magic RC PEX 745.15 mV, KPEX RC 745.15 mV, KPEX 2.5D 745.07 mV.
- Reports under `verification/drc|lvs/` and netlists under `netlist/` are sign-off deliverables; commit them with the layout they verify.

## Gotchas

<!-- Dated one-liners, newest first. Add one in the same PR whenever a tool fails or a workaround is found. Link the issue or PR. -->

- 2026-12-13: the `inverter` and `counter` Makefiles (#20) and the digital template's `klayout-pex` (#13 review) now carry the 2026.11 `sak-drc.sh` and `kpex extract` lines of the 2026-12-02 entry below; the template's `klayout-pex` also writes the VACASK `.inc` now. (#20, #13)
- 2026-12-13: the chip LibreLane Netgen LVS failed with 3 errors (`sg13cmos5l_IOPadAnalog` `padbare` `(no matching pin)`): the custom pad's LEF and Verilog have `padbare`, the PDK's pad SPICE models do not. `PAD_SPICE_MODELS` in `flow/librelane/config.yaml` names `ip/sg13cmos5l_io_custom/spice/sg13cmos5l_io.spi`, whose `IOPadAnalog` has the pin, tied to `pad`. (#23)
- 2026-12-13: the IP Makefiles (`ip/sg13cmos5l_ip__bondpad_70x70`, `ip/sg13cmos5l_ip__jku`, `ip/sg13cmos5l_ip__jku_names`) still passed `-f "*"` to `sak-drc.sh -m`, so `build-bondpad` and `build-logos` stopped with `The -f pattern <*> matches the top cell` (exit 3). Fixed; no Makefile in the repo passes it now. (#23)
- 2026-12-02: `python3 -m vacask.ng2vc` converts a Magic PEX netlist but leaves dotted node names (`vss.t22`) unquoted; VACASK stops with `Syntax error, unexpected string`. Use `scripts/pex_to_vacask.py`. (Found writing this skill.)
- 2026-12-02: an extracted netlist without `include "cornerRES.lib"` fails with `Master 'ptap1' not found`. (Found writing this skill.)
- 2026-12-02: on 2026.11 `sak-drc.sh -m -f "*"` stops with `The -f pattern <*> matches the top cell`, and `kpex` needs the `extract` subcommand, dashed options (`--magic-mode`, `--out-dir`, `--out-netlist`), `--pdk ihp-sg13cmos5l` and an explicit `--magicrc` (its default is the SG13G2 one). The root, `pll_top` and analog-template Makefiles are fixed; the upstream example macros `inverter` and `counter` still carry the old lines. (Found moving to 2026.11.)
