# SPDX-FileCopyrightText: 2026 Vasil Yordanov
# SPDX-License-Identifier: Apache-2.0
"""measure() hook for pfd_top_tb_idle.sch (CACE `vacask` tool, see scripts/cace/cace_vacask.py).

Returns the time-averaged UP and DWN voltages over the second half of the
transient, with in-phase inputs. UP is active-low and DWN active-high in the
current pfd_top, so the reset-pulse duty of each is (vdd - up_avg)/vdd and
dwn_avg/vdd.
"""

import numpy as np


def measure(raw, conditions):
    t, up, dwn = raw["time"], raw["up"], raw["dwn"]
    tail = t >= t[-1] / 2
    trapz = getattr(np, "trapezoid", None) or np.trapz
    span = t[tail][-1] - t[tail][0]
    return {
        "up_avg": trapz(up[tail], t[tail]) / span,
        "dwn_avg": trapz(dwn[tail], t[tail]) / span,
    }
