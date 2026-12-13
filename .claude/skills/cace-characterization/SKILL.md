---
name: cace-characterization
description: Characterize a cell over PVT and Monte Carlo with CACE on VACASK (`make sim-cace`, `verification/cace/<cell>.yaml`, template testbenches, measure scripts). Use when writing or running a CACE datasheet, adding a parameter, or reading CACE pass/fail results.
---

# Characterize a cell with CACE on VACASK

CACE knows only ngspice, so this repo runs it through `scripts/cace/cace_vacask.py`, which adds a `vacask` tool and then runs the normal CACE command line. Run every command through the `osic-container` skill. Paths below are relative to `macros/<macro>/verification/cace/`.

## Steps

1. **Datasheet.** `<cell>.yaml`, where `name:` is the schematic cell (`../schematic/xschem/<cell>.sch` with `<cell>.sym`). Declare the real pins and the `default_conditions` your templates use. Each parameter carries a `vacask` tool stanza:

   ```yaml
   tool:
     vacask:
       template: <cell>_tb_<analysis>.sch   # in templates/
       raw: mc1.1.tran1.raw                 # raw file to measure (see step 2)
       measure: measure_<analysis>.py       # in scripts/
       format: ascii
       suffix: .data
       variables: [<metric>, ...]           # keys measure() returns, in order
   ```

   Done when every spec entry names a metric listed in `variables`.

2. **Template testbench** in `templates/`: VACASK blocks only (`simulator_commands.sym`, `simulator=vacask`), CACE placeholders written `CACE\{name\}`:
   - model block: `include "cornerMOSlv.lib" section=mos_CACE\{corner_mos\}` (same for `cornerMOShv.lib`), then `include "CACE\{DUT_path\}"`. The plugin points `DUT_path` at a Spectre netlist of the DUT.
   - control block: conditions enter as `var x=CACE\{x\}`; temperature as `options temp=CACE\{temp\}`.
   - wrap the analysis in a one-sample Monte Carlo loop, so one template serves PVT and MC:

     ```
     mc mc1 samples=1 seed=CACE\{iterations=0\}
       analysis tran1 tran stop=… step=…
     endmc
     ```

     The raw file is then `mc1.1.tran1.raw`. Draws happen only with a `*_mismatch` corner section.

   `templates/pfd_top_tb_idle.sch` in `pll_top` is a worked example.

3. **Measure script** in `scripts/`: `measure(raw, conditions)` returns a dict of scalars, the VACASK stand-in for ngspice `.meas`. `raw` is the loaded raw file: `raw["time"]`, `raw["up"]` (or `raw[g, "up"]` with `sweeps: 1`); `conditions` holds the run's condition values. Example: `scripts/measure_pfd_idle.py` in `pll_top`.

4. **Run** from the macro directory:

   ```sh
   make sim-cace CACE_YAML=<cell>.yaml            # all parameters
   python3 ../../../../scripts/cace/cace_vacask.py <cell>.yaml -p <param>   # from verification/cace/, one parameter
   ```

   Done when it exits 0 and the CACE summary shows every parameter `Pass`. Per-run values are in `_runs/RUN_*/parameters/<param>/simulation_summary.md`, plots next to it.

## Monte Carlo

Use corner `tt_mismatch` (sections `mos_<corner>_mismatch` exist for tt/ss/ff/sf/fs), an `iterations` condition, and `collate: iterations` in the tool stanza:

```yaml
conditions:
  corner_mos: {typical: tt_mismatch}
  iterations: {minimum: 1, maximum: 20, step: linear, stepsize: 1}
plot:
  <metric>_mc: {type: histogram, xaxis: <metric>}
```

Each iteration is one CACE run whose VACASK seed is the iteration number. Mismatch applies to transistors with `mm_ok=1`, the default on the PDK transistor symbols and inside the standard cells.

## Reference

- **Plugin:** `scripts/cace/cace_vacask.py`. It netlists the testbench and the DUT with `--spectre`, runs `vacask` with the svaricap patch config (see `xschem-sim`), checks that patch against the PDK, and writes the `.data` row from `measure()`. Without `measure:` it writes the raw vectors in `variables` as columns, one row per point. Everything after the simulation is CACE's own ngspice code path.
- **Scope:** `netlist_source: schematic` only. PEX netlists are SPICE and VACASK cannot read them yet.
- **Run times** in the 2026.11 container: `pll_top` `pfd_top.yaml`, 27 PVT runs + 20 MC runs of an 8-period transient, ≈ 27 s with parallel jobs. `inverter` `inverter.yaml` (AC, `templates/inverter_tb_ac.sch`, `scripts/measure_ac.py`): `-p ac_params` (5 corners) ≈ 6 s, `make sim-cace` (200 mismatch + 200 process MC + 5 corners) ≈ 110 s.
- `_runs/` and `netlist/` are gitignored.

## Gotchas

<!-- Dated one-liners, newest first. Add one in the same PR whenever a tool fails or a workaround is found. Link the issue or PR. -->

- 2026-12-13: with corner `tt_stat`, including both `cornerMOSlv.lib` and `cornerMOShv.lib` stops VACASK with `Parameter first defined here` (`num_sigmas`, `sg13g2_moslv_stat.lib`): both `*_stat` sections define it. Include only the library of the devices the DUT uses (`macros/inverter` template: LV only). (#20)

- 2026-12-02: analysis names must be unique across all `mc` loops of a control block (`Analysis 'op1' redefinition`). (Found building the plugin.)
- 2026-12-02: the datasheet `name:` must be the schematic cell; the plugin netlists `<name>.sch`. The old `pll_top` skeleton `pfd.yaml` named a non-existent cell `pfd` and is now `pfd_top.yaml`. (Found building the plugin.)
- 2026-12-02: CACE's plot code pops the reserved `N` and `simpath` conditions, which only ngspice testbenches use; the plugin fills them in, so VACASK testbenches need not mention them. (Found building the plugin.)
