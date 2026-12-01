#!/usr/bin/env python3
# SPDX-FileCopyrightText: 2026 Vasil Yordanov
# SPDX-License-Identifier: Apache-2.0
"""CACE with a `vacask` simulation tool.

CACE (2.13) knows only ngspice. This module registers a `vacask` parameter
tool and then runs the normal CACE command line, so a datasheet can say

    tool:
      vacask:
        template: <tb>.sch        # in cace/templates/, VACASK blocks only
        raw: tran1.raw            # the analysis raw file to read
        sweeps: 0                 # outer sweep levels of that analysis
        measure: <meas>.py        # in cace/scripts/: raw -> scalars (optional)
        variables: [offset]       # .data columns, in order

Everything after the simulation (result collection, scripts, specs, plots,
summaries) is CACE's ngspice code path, unchanged. After VACASK finishes, the
job writes the ASCII `.data` file CACE reads:
  * with `measure`: one row, `variables` taken from the dict returned by
    `measure(raw, conditions)`; `raw` is the loaded raw data (see `load_raw`).
    This is the VACASK stand-in for ngspice `.meas` + `wrdata`.
  * without it: the raw vectors named in `variables`, one row per point.

What changes against the `ngspice` tool:
  * the testbench and the DUT are netlisted in Spectre format (`--spectre`);
    `CACE{DUT_path}` points at `<DUT>.spectre`, written from the schematic;
  * each job runs `vacask --extra-tomlfile models/vacask/.../.vacaskrc.toml`
    (the svaricap patch, see scripts/vacask_patch_svaricap.py).

Only `netlist_source: schematic` is supported; PEX netlists are SPICE.

Usage (inside the IIC-OSIC-TOOLS container), exactly like `cace`:
    python3 scripts/cace/cace_vacask.py <datasheet>.yaml [cace options]
"""

import os
import sys
import traceback
from importlib.machinery import SourceFileLoader
from pathlib import Path
from typing import Optional

import numpy as np
import yaml
from cace.parameter import parameter_ngspice as png
from cace.parameter.registry import register_parameter
from cace.config import Variable
from cace.common.types import Path as CacePath
from cace.common.common import get_pdk_root
from cace.logging import err, info

REPO_ROOT = Path(__file__).resolve().parents[2]
PDK = "ihp-sg13cmos5l"
VACASKRC = REPO_ROOT / "models" / "vacask" / PDK / ".vacaskrc.toml"
PATCH_SCRIPT = REPO_ROOT / "scripts" / "vacask_patch_svaricap.py"


def _is_vacask(param):
    tool = param.get("tool")
    return tool == "vacask" or (isinstance(tool, dict) and "vacask" in tool)


def _vacask_config(param):
    tool = param["tool"]
    return tool["vacask"] if isinstance(tool, dict) else {}


def _run_index(outpath):
    """CACE names run dirs run_<index>[/run_<collate>]; the outermost is the index."""
    p = Path(outpath)
    while p.parent.name.startswith("run_"):
        p = p.parent
    return int(p.name.split("_", 1)[1])


def load_raw(raw_path, sweeps=0):
    """Load a VACASK raw file. `sweeps` = outer sweep levels (0: none).

    Without sweeps index vectors as `raw["up"]`; with sweeps as `raw[g, "up"]`
    for sweep group g in `range(raw.sweepGroups)`.
    """
    from vacask.rawfile import rawread  # VACASK's module, on the container's PYTHONPATH

    return rawread(str(raw_path)).get(sweeps=sweeps)


def write_data(raw_path, vectors, data_path, sweeps=0):
    """Write the named raw vectors as space-separated columns, one row per point.

    Sweep groups are concatenated in order, one block of rows per sweep point.
    """
    data = load_raw(raw_path, sweeps)
    groups = range(data.sweepGroups) if sweeps else [None]
    rows = []
    for g in groups:
        cols = []
        for v in vectors:
            col = data[g, v] if g is not None else data[v]
            cols.append(np.real(np.atleast_1d(col)))
        rows.append(np.column_stack(cols))
    np.savetxt(data_path, np.vstack(rows), fmt="%.12e")


class VacaskAwareJob(png.SimulationJob):
    """Runs VACASK for `vacask` parameters and ngspice for all others."""

    def run(self):
        if not _is_vacask(self.param):
            return super().run()

        self.cancel_point()
        self.jobs_sem.acquire(self.jobs)
        try:
            self.cancel_point()
            cfg = _vacask_config(self.param)
            simfile = os.path.splitext(self.simfile)[0] + ".spectre"
            env = dict(os.environ, PDK=PDK, LINHT_ROOT=str(REPO_ROOT))
            env.setdefault("PDK_ROOT", get_pdk_root() or "/foss/pdks")
            returncode = self.run_subprocess(
                "vacask", ["--extra-tomlfile", str(VACASKRC), simfile],
                env=env, cwd=self.outpath,
            )
            if returncode == 0:
                raw = Path(self.outpath) / cfg.get("raw", "")
                stem = os.path.splitext(self.simfile)[0]
                suffix = cfg.get("suffix", ".data")
                data = Path(self.outpath) / f"{stem}_{_run_index(self.outpath)}{suffix}"
                vectors = [v for v in cfg.get("variables", []) if v is not None]
                sweeps = int(cfg.get("sweeps", 0))
                if not raw.is_file():
                    err(f"VACASK wrote no raw file {raw}.")
                    returncode = 1
                elif measure := self.param.get("_vacask_measure"):
                    returncode = self._measure(measure, raw, sweeps, vectors, data)
                else:
                    write_data(raw, vectors, data, sweeps)
            self._return = returncode
            if self.step_cb:
                self.step_cb(self.param)
            return self._return
        finally:
            self.jobs_sem.release(self.jobs)


    def _measure(self, script, raw, sweeps, vectors, data):
        try:
            conditions = yaml.safe_load((Path(self.outpath) / "conditions.yaml").read_text())
            module = SourceFileLoader(f"measure_{id(self)}", script).load_module()
            values = module.measure(load_raw(raw, sweeps), conditions)
            missing = [v for v in vectors if v not in values]
            if missing:
                err(f"measure() in {script} returned no {missing}.")
                return 1
            np.savetxt(data, [[float(values[v]) for v in vectors]], fmt="%.12e")
            return 0
        except Exception:
            err(f"Error in measure script {script}:")
            traceback.print_exc()
            return 1


# The ngspice parameter instantiates SimulationJob by module-global name.
png.SimulationJob = VacaskAwareJob


@register_parameter("vacask")
class ParameterVacask(png.ParameterNgspice):
    """Run simulations using VACASK (Spectre-format netlists)."""

    id = "Vacask.Simulation"
    name = "Simulation (VACASK)"

    # The inherited code path reads every ngspice variable (spiceinit_path is unused here).
    config_vars = list(png.ParameterNgspice.config_vars) + [
        Variable("raw", str, "Raw file to read after each run, named after the analysis (e.g. `tran1.raw`)."),
        Variable("sweeps", int, "Number of outer sweep levels of that analysis (0: none).", default=0),
        Variable("measure", Optional[CacePath], "Python file in `scripts/` whose `measure(raw, conditions)` returns the scalars of one run."),
    ]

    def implementation(self):
        source = self.runtime_options["netlist_source"]
        if source != "schematic":
            err(f"vacask tool: netlist_source '{source}' is not supported (only 'schematic').")
            self.result_type = png.ResultType.ERROR
            return
        if self.run_subprocess("python3", [str(PATCH_SCRIPT), "--check"], cwd=str(REPO_ROOT)):
            self.result_type = png.ResultType.ERROR
            return
        if not self._netlist_dut_spectre():
            self.result_type = png.ResultType.ERROR
            return
        if measure := self.config.get("measure"):
            script = Path(self.datasheet["paths"]["scripts"]) / measure
            if not script.is_file():
                err(f"No such measure script {script}.")
                self.result_type = png.ResultType.ERROR
                return
            self.param["_vacask_measure"] = str(script.resolve())
        return super().implementation()

    def _netlist_dut_spectre(self):
        name = self.datasheet["name"]
        # CACE runs from the datasheet root; its paths are relative to it.
        schem_dir = Path(self.paths["schematic"]).resolve()
        out_dir = Path(self.paths["netlist"]).resolve() / "schematic"
        out_dir.mkdir(parents=True, exist_ok=True)
        rc = schem_dir / "xschemrc"
        if not rc.is_file():
            rc = Path(get_pdk_root()) / PDK / "libs.tech" / "xschem" / "xschemrc"
        info(f"Netlisting DUT {name} in Spectre format…")
        code = self.run_subprocess(
            "xschem",
            ["-n", "--spectre", "-r", "-x", "-q", "--tcl", "set top_is_subckt 1",
             "--rcfile", str(rc), "-o", str(out_dir.resolve()), "-N", f"{name}.spectre",
             str((schem_dir / f"{name}.sch").resolve())],
            cwd=str(out_dir),  # CACE drops xschem_std{out,err}.out into cwd
        )
        if code or not (out_dir / f"{name}.spectre").is_file():
            err(f"Could not netlist {name}.sch in Spectre format.")
            return False
        return True

    def run_subprocess(self, proc, args=[], env=None, input=None, cwd=None):
        # The testbench netlisting in the ngspice code path asks for SPICE.
        if proc == "xschem" and "-s" in args:
            args = ["--spectre" if a == "-s" else a for a in args]
            args = [a[:-len(".spice")] + ".spectre" if a.endswith(".spice") else a for a in args]
        return super().run_subprocess(proc, args, env=env, input=input, cwd=cwd)

    def makeplot(self, named_plot, condition_sets, *args, **kwargs):
        # CACE's plotting pops the reserved N and simpath, which ngspice
        # testbenches always use (in their wrdata path). VACASK ones need not.
        for cs in condition_sets:
            cs.setdefault("N", None)
            cs.setdefault("simpath", None)
        return super().makeplot(named_plot, condition_sets, *args, **kwargs)

    def substitute(self, template_path, substituted_path, condition_set, *args, **kwargs):
        # CACE{DUT_path} / CACE{include_DUT} name the SPICE netlist; point them at Spectre.
        cs = dict(condition_set)
        for key in ("DUT_path", "include_DUT"):
            if isinstance(cs.get(key), str) and cs[key].endswith(".spice"):
                cs[key] = cs[key][:-len(".spice")] + ".spectre"
        return super().substitute(template_path, substituted_path, cs, *args, **kwargs)


if __name__ == "__main__":
    from cace.cace_cli import cli

    sys.argv[0] = "cace"
    sys.exit(cli())
