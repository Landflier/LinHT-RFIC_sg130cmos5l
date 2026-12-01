---
name: gmid-sizing
description: Size transistors of an analog cell with the gm/ID method and the shared SG13CMOS5L lookup tables (`make sizing SIZING_CELL=`, `specs_<cell>.py`, `sizing_<cell>.py`, pygmid). Use when sizing or re-sizing a cell, or querying VGS, gm/ID, ID/W, fT or intrinsic gain of a CMOS5L device.
---

# Size a cell with gm/ID

Run every command through the `osic-container` skill. `<macro>` is a directory under `macros/`; `<cell>` is a cell inside it (for `pll_top`: `cp`, `pfd`, `pll`).

## Steps

1. **Specs.** Edit `macros/<macro>/scripts/sizing/specs_<cell>.py`: plain constants and trivially derived values only (supply, temperature, currents, L, bandwidths). A missing `specs_`/`sizing_` pair comes from `make init-submodule MACRO=<macro> SUB=<cell>` at the repo root. Done when every spec the sizing equations need is a named constant with a unit comment.

2. **Equations.** Edit `sizing_<cell>.py`. Load tables and helpers from `scripts/sizing/sizing_common.py`:

   ```python
   from sizing_common import Report, load_table, calculate_finger_options
   n = load_table("sg13cmos5l_lv_nmos")   # or _lv_pmos, _hv_nmos, _hv_pmos
   vgs  = n.lookupVGS(GM_ID=10, L=0.13, VDS=0.75, VSB=0)
   id_w = n.lookup("ID_W", GM_ID=10, L=1.0, VDS=0.75)
   ```

   **Stay out of sub-threshold.** Pick gm/ID ≤ 16 S/A, which keeps every CMOS5L device at or above VTH, and confirm VGS ≥ VTH with `lookup("VTH", ...)` for the chosen point. The tables are not physical below threshold (see Gotchas).

   Every printed result goes through `Report` (`specs()`, `section()`, `value()`, `table()`, `write()`), so the terminal and the report never diverge. `macros/inverter/scripts/sizing/lookup_commands.ipynb` tours the lookup API.

3. **Run** from the macro directory:

   ```sh
   make sizing SIZING_CELL=<cell>
   ```

   Done when it exits 0 and `scripts/sizing/sizing_<cell>.md` is regenerated.

4. **Commit the report** with the specs and the script. The report carries no timestamp, so an unchanged spec regenerates a byte-identical file and a stale report shows up as a diff.

## Reference

- **Tables:** `scripts/sizing/data/sg13cmos5l_{lv,hv}_{nmos,pmos}.mat`. Lookup parameters: VGS, VDS, VSB, VTH, VDSS, L, W, NFING, ID, GM, GMB, GDS, CGG, CGB, CGD, CGS, CDD, CSS, STH, SFL. The threshold key is `VTH`.
- **gm/ID at VGS = VTH** (VDS = 0.75 V, VSB = 0): LV NMOS 18.3 (L 0.13) / 22.5 (L 1.0); LV PMOS 21.4 / 24.0; HV NMOS 21.4 (L 0.5) / 21.3 (L 1.0); HV PMOS 17.3 / 16.7 S/A. Defaults: minimum L, VDS = 0.75 V, VSB = 0.
- **Table ranges:** LV VGS sweeps to 1.5 V; L grid 0.13 … 40 µm.
- **Simulator:** the tables come from an ngspice techsweep. Sizing reads them only and runs no simulator; verify the sized cell in VACASK with the `xschem-sim` skill.
- **Device limits** (HV 3.3 V only at 27 °C and long L, LV ≤ 1.65 V): see the SG13CMOS5L device-limits research linked from the wayfinder map, issue #3 on the tracker.

## Gotchas

<!-- Dated one-liners, newest first. Add one in the same PR whenever a tool fails or a workaround is found. Link the issue or PR. -->

- 2026-12-02: below threshold the tables are not physical. gm/ID peaks at a finite VGS and then falls instead of rising toward 1/(n·U_T): LV PMOS L 0.13 peaks at 26.8 S/A at VGS 0.25 V (VTH 0.41 V); HV PMOS L 1.0 at 25.1 S/A at 0.45 V (VTH 0.67 V). Design rule: no sub-threshold operation (gm/ID ≤ 16 S/A). (Raised by the PLL architect; measured writing this skill.)
- 2026-12-02: the lookup key for threshold voltage is `VTH`; `VT` raises `KeyError: 'VT'` although the `sizing_common.load_table` docstring lists `VT`. (Found writing this skill.)
- 2026-12-02: `macros/inverter` and `counter` have no `make sizing` target; they size in notebooks. The target exists only in macros made by this repo's `init-macro`/`init-submodule`. (Found writing this skill.)
- 2026-12-02: a Python error in `specs_<cell>.py` stops `make sizing` before any lookup (seen: `pll_top` `specs_pfd.py` line 32, `T_RST` used before assignment). Run `python3 specs_<cell>.py` alone to isolate it. (Found writing this skill.)
