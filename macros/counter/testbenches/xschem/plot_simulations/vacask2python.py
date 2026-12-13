# -*- coding: utf-8 -*-
# SPDX-FileCopyrightText: 2026 Simon Dorrer, Harald Pretl and Vasil Yordanov
# SPDX-License-Identifier: Apache-2.0 WITH SHL-2.1
# Description: Module for loading VACASK raw files into Python.
# ============================================

# Imports
from pathlib import Path
import numpy as np

# VACASK runs in testbenches/xschem/simulations/ and names each raw file after
# its analysis ('analysis tran_inv tran ...' writes tran_inv.raw).
SIM_DIR = Path(__file__).resolve().parent.parent / "simulations"


def loadvacask(rawname, *vectors):
    '''
    Load vectors (node names such as 'vout', or 'time', 'frequency') from the
    VACASK raw file `rawname` in SIM_DIR. Returns one numpy array per name;
    AC vectors are complex. Run `make sim-xschem TB=<testbench>` first.
    '''
    # Not the container's top-level `rawfile` alias (see the xschem-sim skill)
    from vacask.rawfile import rawread

    path = SIM_DIR / rawname
    if not path.is_file():
        raise FileNotFoundError(f"No raw file {path}. Run 'make sim-xschem TB=<testbench>' first.")
    raw = rawread(str(path)).get(sweeps=0)
    out = [np.asarray(raw[v]) for v in vectors]
    return out[0] if len(out) == 1 else out
# ============================================

if __name__ == '__main__':
    print("This code will not be executed when this file is imported.")
