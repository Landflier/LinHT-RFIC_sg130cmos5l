# SPDX-FileCopyrightText: 2026 Vasil Yordanov
# SPDX-License-Identifier: Apache-2.0 WITH SHL-2.1
#
# Verilog-A MASH 1-1-1 behavioral model for VACASK.
# Run inside the IIC-OSIC-TOOLS container (openvaf-r, vacask).
#   make osdi      compile mash111.va to mash111.osdi (OSDI 0.4, not committed)
#   make compare   compile, then check the model against python_model/mash111 cycle for cycle
#                  (CYCLES=<n> overrides the cycle count of compare_mash111.py)

OPENVAF ?= openvaf-r
CYCLES ?=

.PHONY: osdi compare clean

osdi: mash111.osdi

mash111.osdi: mash111.va
	$(OPENVAF) $< -o $@

compare: mash111.osdi
	python3 compare_mash111.py --osdi mash111.osdi $(if $(CYCLES),--cycles $(CYCLES))

clean:
	rm -f mash111.osdi
