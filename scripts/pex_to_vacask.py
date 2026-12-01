#!/usr/bin/env python3
# SPDX-FileCopyrightText: 2026 Vasil Yordanov
# SPDX-License-Identifier: Apache-2.0
"""Convert a SPICE PEX netlist to VACASK, next to the input.

    python3 scripts/pex_to_vacask.py netlist/pex/<cell>_magic_pex_3.spice
    -> netlist/pex/<cell>_magic_pex_3.inc          (include in the model block)
       netlist/pex/<cell>_magic_pex_3.options.inc  (include inside `control`)

Uses KLayout-PEX's converter (the one behind `kpex extract --netlist-format
vacask`). VACASK's own `python3 -m vacask.ng2vc` does not fit: it keeps
Magic's dotted node names (`VSS.t22`) unquoted, which VACASK rejects.
Runs inside the IIC-OSIC-TOOLS container (2026.11 or later).
"""

import argparse
import sys
from pathlib import Path

from klayout_pex.netlist.netlist_convert import run_convert

PDK = "ihp-sg13cmos5l"


def main():
    ap = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    ap.add_argument("spice", type=Path, help="SPICE PEX netlist")
    args = ap.parse_args()
    out = args.spice.with_suffix(".inc")
    rc = run_convert(argparse.Namespace(input_netlist_path=str(args.spice), output_format="vacask",
                                        output_path=str(out), pdk=PDK))
    if rc:
        sys.exit(f"error: could not convert {args.spice} to VACASK")
    print(f"Wrote {out} and {out.with_suffix('').name}.options.inc (VACASK)")


if __name__ == "__main__":
    main()
