# SPDX-FileCopyrightText: 2026 __DESIGNER__
# SPDX-License-Identifier: Apache-2.0 WITH SHL-2.1
# Description: Plots for the __CELL__ macro based on VACASK simulation results.
#
# `make sim-xschem TB=<TB>` runs VACASK in testbenches/xschem/simulations/,
# which writes one raw file per analysis (`analysis tran1 tran ...` writes
# tran1.raw). The control block has no `meas` statement, so reduce the raw file to a
# whitespace-separated table (one header line, then one row per point) in
# data/ with a small Python script next to this one (vacask.rawfile.rawread,
# see the xschem-sim skill). Keep design math (averages, delays, derived
# metrics) in that reducer; this script only draws the tables.
#
# Renders SVG + PDF into figures/ (no interactive windows). Usage (from
# scripts/plot_simulations/):
#   python3 <reducer>.py ../../testbenches/xschem/simulations/tran1.raw > data/__CELL___tb_tran.txt
#   gnuplot plot___CELL__.gp
# or from the macro root:
#   make sim-view-xschem CELL=__CELL__
#
# See macros/pll_top/scripts/plot_simulations/plot_pfd.gp (with pfd_char.py,
# pfd_waves.py) for a complete, worked VACASK example.

DATA = 'data/__CELL___tb_tran.txt'   # TODO(__NAME__): point at your export
FIG  = 'figures/__CELL___tb_tran'

# Common style
set grid back linetype -1 dashtype 3 linecolor rgb '#c0c0c0'
set key top right

# TODO(__NAME__): axis setup + plot command, e.g. a transient plot:
# set xlabel 't (ms)'
# set ylabel 'V (V)'
# PLOT = "plot DATA skip 1 using ($1*1e3):2 with lines linewidth 2 linecolor rgb '#0c5da5' title 'v(out)'"
PLOT = "plot [][0:1] 1/0 title 'TODO(__NAME__): edit plot___CELL__.gp'"

# Render to files
set terminal svg size 900,620 dynamic background rgb 'white'
set output FIG.'.svg'
@PLOT

set terminal pdfcairo size 9,6.2
set output FIG.'.pdf'
@PLOT

unset output
