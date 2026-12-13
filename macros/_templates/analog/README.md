# ihp-sg13cmos5l __NAME__ macro

> [!IMPORTANT]
> This repository requires the [IIC-OSIC-TOOLS](https://github.com/iic-jku/IIC-OSIC-TOOLS) container with tag `2026.05` or later.

**TODO(__NAME__):** one-paragraph description of the macro (function, key specs,
pointer to the relevant section of `doc/design_plan.md`).

Cell naming convention: `__CELL__` is the core cell; `__TOP__` is the wrapper
cell (with substrate/guard-ring frame) that produces the final GDS and the
views in `final/`.

For a worked VACASK macro (schematics, testbench, CACE characterization,
verified layout), see [`macros/pll_top/`](../pll_top/): testbench
`testbenches/xschem/pdf_tb.sch`, CACE datasheet
`verification/cace/pfd_top.yaml`.


## Directory Structure

```text
📁 __NAME__/
├─ 📁 final/                    # released views (make build-top)
│  ├─ 📁 gds/                   # __TOP__.gds
│  ├─ 📁 lef/                   # __TOP__.lef
│  ├─ 📁 lib/                   # __TOP__.lib (stub)
│  └─ 📁 vh/                    # __TOP__.v (pin stub for LibreLane)
├─ 📁 layout/                   # KLayout layouts (__TOP__.gds, *.klay.gds)
├─ 📁 netlist/
│  ├─ 📁 schematic/             # Xschem-exported netlists (LVS reference)
│  ├─ 📁 layout/                # extracted layout netlists
│  └─ 📁 pex/                   # parasitic-extracted netlists
├─ 📁 render/
│  └─ 📁 img/                   # rendered layout images
├─ 📁 schematic/
│  └─ 📁 xschem/                # __CELL__.sch/.sym, __TOP__.sch/.sym, xschemrc
├─ 📁 scripts/
│  ├─ 📁 plot_simulations/      # gnuplot scripts (+ data/, figures/)
│  ├─ 📁 sizing/                # specs___CELL__.py + sizing___CELL__.py + generated sizing___CELL__.md report
│  ├─ lay2img.py
│  └─ reorder_spice_pins.py
├─ 📁 testbenches/
│  └─ 📁 xschem/                # __CELL___tb_*.sch, xschemrc
├─ 📁 verification/
│  ├─ 📁 cace/                  # __CELL__.yaml + templates/, scripts/, results/
│  ├─ 📁 drc/                   # DRC reports
│  └─ 📁 lvs/                   # LVS reports
├─ Makefile
└─ README.md
```


## Typical Workflow

1. **Sizing** — fill in the specifications in `scripts/sizing/specs___CELL__.py`
   (plain-Python constants; derived values like `VCM = VDD / 2` are fine) and
   the topology equations in `scripts/sizing/sizing___CELL__.py` (uses the
   shared gm/ID tables in `<repo>/scripts/sizing/data/` and the helpers in
   `<repo>/scripts/sizing/sizing_common.py`), then run:

   ```sh
   make sizing
   ```

   This prints the results and (re)writes the committed report
   `scripts/sizing/sizing___CELL__.md`, so the given specs and the resulting
   gm/ID sizing stay visible to anyone browsing or copying the macro. Iterate
   by editing `specs___CELL__.py` and re-running `make sizing`.

2. **Schematic entry** — draw `__CELL__.sch` / `__TOP__.sch` (+ symbols) in
   `schematic/xschem/` with Xschem.

3. **Testbenches** — add `__CELL___tb_<analysis>.sch` under
   `testbenches/xschem/` and run them headless:

   ```sh
   make sim-xschem TB=__CELL___tb_<analysis>
   ```

   `make init-macro` copies the shared sheet `macros/_templates/template_tb.sch`
   to `testbenches/xschem/__CELL___tb_op.sch`, the default `TB` of
   `make sim-xschem` (VACASK model block, supply rails with `var vdd=` to set
   per macro, and an `op` control block). Start further testbenches from the
   same sheet. VACASK writes
   one raw file per analysis (`analysis tran1 tran ...` writes `tran1.raw`)
   into `testbenches/xschem/simulations/`. A Python script reads it with
   `from vacask.rawfile import rawread`, reduces it to the derived metrics and
   writes plain tables into `scripts/plot_simulations/data/` (see
   `macros/pll_top/scripts/plot_simulations/pfd_char.py`). Render the result
   plots with gnuplot (headless, SVG + PDF into
   `scripts/plot_simulations/figures/`):

   ```sh
   make sim-view-xschem CELL=__CELL__
   ```

4. **Characterization** — fill in `verification/cace/__CELL__.yaml` (specs =
   acceptance rubric) and the testbench templates in
   `verification/cace/templates/`, then:

   ```sh
   make sim-cace
   ```

5. **Layout** — draw the layout in KLayout (`layout/__TOP__.gds`), then verify
   with both engines:

   ```sh
   make klayout-verify-all
   make magic-verify-all
   ```

6. **Release views** — export `final/` views for chip assembly:

   ```sh
   make build-top
   ```

7. Enable the macro in the top-level `Makefile` (`MACROS` list) so
   `make build-macros` includes it.

Run `make` (or `make help`) for the full target list. All cell-specific targets
accept `CELL=<cellname>` (default: `__TOP__`), PEX targets accept
`EXT_MODE=<1|2|3>` (default: 3 = full-RC).


## Exit Criteria (doc/design_plan.md §11)

- CACE all-green at PVT + Monte Carlo
- DRC/LVS clean in **both** engines (KLayout and Magic + Netgen)
- Post-PEX re-simulation meets spec — note the margin here in this README
