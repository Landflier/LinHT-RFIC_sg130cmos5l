# SPDX-FileCopyrightText: 2026 Vasil Yordanov
# SPDX-License-Identifier: Apache-2.0 WITH SHL-2.1
"""measure() hook for inverter_tb_ac.sch (CACE `vacask` tool, see scripts/cace/cace_vacask.py).

Open-loop gain Aol = v(vout)/v(vin) of the AC analysis:
  Adc_ol_dB  |Aol| in dB at 10 Hz
  fcu        upper -3 dB frequency: first frequency where |Aol| falls
             3 dB below Adc_ol_dB (linear interpolation in log f)
"""

import numpy as np


def measure(raw, conditions):
    f = np.real(raw["frequency"])
    aol_db = 20 * np.log10(np.abs(raw["vout"] / raw["vin"]))
    adc = float(np.interp(np.log10(10.0), np.log10(f), aol_db))
    below = np.nonzero(aol_db <= adc - 3)[0]
    below = below[f[below] > 10.0]
    if not below.size:
        return {"Adc_ol_dB": adc, "fcu": float("nan")}
    k = below[0]
    lf = np.interp(adc - 3, [aol_db[k], aol_db[k - 1]], np.log10([f[k], f[k - 1]]))
    return {"Adc_ol_dB": adc, "fcu": float(10 ** lf)}
