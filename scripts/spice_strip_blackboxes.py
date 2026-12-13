#!/usr/bin/env python3
# SPDX-FileCopyrightText: 2026 Vasil Yordanov
# SPDX-License-Identifier: Apache-2.0
"""Drop the empty black-box subcircuits from a LibreLane gate-level SPICE netlist.

    python3 scripts/spice_strip_blackboxes.py netlist/spice/<top>.spice netlist/spice/<top>_gl.spice \
        [--drop-cells 'sg13cmos5l_(decap|fill)_']

LibreLane's `spice` view (Magic extraction of the hardened macro) declares every
standard cell it uses as an empty `.subckt ... .ends` ("Black-box entry
subcircuit for ... abstract view"). A simulation includes the real cells from
the PDK (VACASK: `include "sg13cmos5l_stdcell.inc"`), and the empty copies
would redefine them. The output keeps everything else, so it can go through
`sak-pin-reorder.py` and `scripts/pex_to_vacask.py` like a PEX netlist.

`--drop-cells` also removes the instances of the cells whose name matches the
regular expression. Decap and fill cells connect only VDD and VSS; on an ideal
supply they change nothing but cost transistors in a transistor-level run.
"""

import argparse
import re
import sys
from pathlib import Path


def statement_end(lines, i):
    """Return the index after the statement at `lines[i]` and its `+` continuation lines."""
    j = i + 1
    while j < len(lines) and lines[j].startswith("+"):
        j += 1
    return j


def strip_blackboxes(lines):
    """Return `lines` without empty .subckt/.ends pairs, and the dropped cell names."""
    out, dropped, i = [], [], 0
    while i < len(lines):
        line = lines[i]
        if line.lower().startswith(".subckt"):
            j = statement_end(lines, i)
            if j < len(lines) and lines[j].lower().startswith(".ends"):
                if out and out[-1].lower().startswith("* black-box entry subcircuit"):
                    out.pop()
                dropped.append(line.split()[1])
                i = j + 1
                continue
        out.append(line)
        i += 1
    return out, dropped


def drop_instances(lines, pattern):
    """Return `lines` without the X instances (and their + continuations) of cells matching `pattern`."""
    cell = re.compile(pattern)
    out, dropped, i = [], 0, 0
    while i < len(lines):
        j = statement_end(lines, i)
        words = " ".join(l.lstrip("+") for l in lines[i:j]).split()
        if words and words[0][:1] in "Xx" and cell.match(words[-1]):
            dropped += 1
        else:
            out.extend(lines[i:j])
        i = j
    return out, dropped


def main():
    ap = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    ap.add_argument("spice", type=Path, help="LibreLane gate-level SPICE netlist")
    ap.add_argument("out", type=Path, help="output SPICE netlist")
    ap.add_argument("--drop-cells", metavar="REGEX", help="also drop the instances of cells matching REGEX")
    args = ap.parse_args()
    lines, dropped = strip_blackboxes(args.spice.read_text().splitlines())
    instances = 0
    if args.drop_cells:
        lines, instances = drop_instances(lines, args.drop_cells)
    if not any(l.lower().startswith(".subckt") for l in lines):
        sys.exit(f"error: {args.spice} has no non-empty .subckt")
    args.out.write_text("\n".join(lines) + "\n")
    print(f"Wrote {args.out} ({len(dropped)} black-box subcircuits and {instances} cell instances dropped)")


if __name__ == "__main__":
    main()
