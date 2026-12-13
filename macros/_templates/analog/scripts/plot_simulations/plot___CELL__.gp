# SPDX-FileCopyrightText: 2026 __DESIGNER__
# SPDX-License-Identifier: Apache-2.0 WITH SHL-2.1
# Description: Plots for the __CELL__ macro based on VACASK simulation results.
#
# VACASK writes one raw file per analysis into testbenches/xschem/simulations/.
# A Python script reads it (`from vacask.rawfile import rawread`), computes the
# derived metrics (such as cut-off frequencies) and writes whitespace-separated
# tables (one header line with the column names, then one row per point) into
# data/. Keep that design math in the Python script; this script only draws
# the exported results.
#
# Renders SVG + PDF into figures/ (no interactive windows). Usage (from
# scripts/plot_simulations/):
#   gnuplot plot___CELL__.gp
# or from the macro root:
#   make sim-view-xschem CELL=__CELL__
#
# See macros/pll_top/scripts/plot_simulations/pfd_char.py (raw file to table)
# and plot_pfd.gp (table to figure) for a worked VACASK example.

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
