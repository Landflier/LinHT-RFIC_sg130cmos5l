v {xschem version=3.4.8RC file_version=1.3}
G {}
K {}
V {}
S {}
F {}
E {}
B 2 1660 -720 2460 -320 {flags=graph
y1=0
y2=1.5
ypos1=0
ypos2=2
divy=5
subdivy=1
unity=1
x1=0
x2=1.5
divx=5
subdivx=1
xlabmag=1.0
ylabmag=1.0
node="vin
vout"
color="4 21"
dataset=-1
unitx=1
logx=0
logy=0
linewidth_mult=3
autoload=0}
B 2 1660 -1160 2460 -760 {flags=graph
y1=-0.0008
y2=-7.4e-10
ypos1=0
ypos2=2
divy=5
subdivy=1
unity=1
x1=0
x2=1.5
divx=5
subdivx=1
xlabmag=1.0
ylabmag=1.0


dataset=-1
unitx=1
logx=0
logy=0
linewidth_mult=3
color=4
node=i(VDD)}
T {Post-layout testbench (Magic RC PEX) for Output Voltage Swing analysis - Inverter} 520 -1730 0 0 1 1 {}
N 1320 -1100 1320 -1060 {lab=VDD}
N 1320 -1000 1320 -960 {lab=GND}
N 960 -860 960 -840 {lab=vin}
N 900 -860 960 -860 {lab=vin}
N 960 -860 1020 -860 {lab=vin}
N 1320 -860 1400 -860 {lab=vout}
N 960 -780 960 -760 {lab=GND}
N 1220 -860 1220 -840 {lab=vout}
N 1160 -860 1220 -860 {lab=vout}
N 1220 -780 1220 -760 {lab=GND}
N 1320 -860 1320 -840 {lab=vout}
N 1220 -860 1320 -860 {lab=vout}
N 1320 -780 1320 -760 {lab=GND}
N 1080 -960 1080 -900 {lab=VDD}
N 1080 -820 1080 -760 {lab=GND}
C {title-3.sym} 0 0 0 0 {name=l2 author="Simon Dorrer" rev=1.0 lock=true}
C {devices/vsource.sym} 1320 -1030 0 0 {name=VDD value="dc=vdd"}
C {devices/gnd.sym} 1320 -960 0 0 {name=l3 lab=GND}
C {vdd.sym} 1320 -1100 0 0 {name=l7 lab=VDD}
C {devices/lab_pin.sym} 1400 -860 0 1 {name=l12 sig_type=std_logic lab=vout}
C {devices/lab_pin.sym} 900 -860 0 0 {name=l22 sig_type=std_logic lab=vin}
C {devices/gnd.sym} 960 -760 0 0 {name=l26 lab=GND}
C {devices/gnd.sym} 1080 -760 0 0 {name=l1 lab=GND}
C {capa.sym} 1220 -810 0 0 {name=C1
m=1
value=cload
footprint=1206
device="ceramic capacitor"
}
C {res.sym} 1320 -810 0 0 {name=R1
value=rload
footprint=1206
device=resistor
m=1
spice_ignore=true
spectre_ignore=true}
C {vdd.sym} 1080 -960 0 0 {name=l4 lab=VDD}
C {devices/gnd.sym} 1220 -760 0 0 {name=l5 lab=GND}
C {devices/gnd.sym} 1320 -760 0 0 {name=l6 lab=GND}
C {devices/vsource.sym} 960 -810 0 0 {name=Vgsp value="dc=vin_dc"
}
C {inverter_pex.sym} 1080 -860 0 0 {name=x1
}
C {inverter.sym} 1080 -1280 0 0 {name=x2
spice_ignore=true
spectre_ignore=true}
C {inverter_pex.sym} 1320 -1280 0 0 {name=x3
spice_ignore=true
spectre_ignore=true}
C {simulator_commands.sym} 1960 -1330 0 0 {name=Libs_Vacask
simulator=vacask
only_toplevel=false
value="
include \\"sg13cmos5l_vacask_common.lib\\"
include \\"cornerMOSlv.lib\\" section=mos_tt
include \\"cornerMOShv.lib\\" section=mos_tt
include \\"cornerRES.lib\\" section=res_typ
include \\"cornerDIO.lib\\" section=dio_tt
// Post-layout: Magic RC extraction of inverter (make magic-pex CELL=inverter), converted to VACASK.
include \\"../../../netlist/pex/inverter_magic_pex_3.inc\\"
"}
C {simulator_commands.sym} 60 -1250 0 0 {name=Script_VACASK
simulator=vacask
only_toplevel=false
value="
// Sources, R and C are schematic symbols; Xschem adds their VACASK models.
// Values in 'var' are visible to the netlist and to the control block;
// netlist 'parameters' are not visible in control.

control
  var vdd=1.5
  var vcm=vdd/2 vin_dc=0 cload=10p rload=1k
  options temp=27 reltol=1e-3 abstol=1e-15
  // from inverter_magic_pex_3.options.inc
  options scale=1.0
  save default
  analysis op1 op
  // DC transfer: sweep the input 0..VDD in 1 mV steps (raw: dc_vout_pex.raw).
  sweep vin_sw variable=\\"vin_dc\\" from=0 to=vdd step=1m
  analysis dc_vout_pex op
endc
"}
C {launcher.sym} 1720 -1340 0 0 {name=h7
descr=SimulateVACASK
tclcommand="
# Setup the default simulation commands if not already set up
# for example by already launched simulations.
set_sim_defaults

# In the spectre netlist category, command #0 is VACASK. --extra-tomlfile adds
# the repo's .vacaskrc.toml, which puts the svaricap patch ahead of the PDK's
# VACASK models (run make sim-xschem once if it reports the patch stale). LINHT_ROOT is exported by
# the xschemrc; PDK_ROOT comes from sak-pdk.
set sim(spectre,0,cmd) \{vacask --extra-tomlfile \\"$env(LINHT_ROOT)/models/vacask/ihp-sg13cmos5l/.vacaskrc.toml\\" \\"$N\\"\}
set sim(spectre,default) 0

# Switch the *internal* netlist type. simulate reads [xschem get netlist_type]
# (not the Tcl var), so 'set netlist_type' alone would netlist as spectre but
# still run the default spice simulator. 'xschem set' updates both.
xschem set netlist_type spectre

# Create FET/BIP .save file for operating-point annotation
file mkdir $netlist_dir
write_data [save_params] $netlist_dir/[file rootname [file tail [xschem get current_name]]].save

# run netlist and simulation
xschem netlist
simulate
"}
C {devices/launcher.sym} 1720 -1280 0 0 {name=h3
descr="OP annotate"
tclcommand="
# VACASK names each raw file after its analysis: 'analysis op1 op' writes op1.raw
xschem annotate_op $netlist_dir/op1.raw
"
}
C {devices/launcher.sym} 1720 -1220 0 0 {name=h4
descr="Load waves"
tclcommand="
# VACASK names each raw file after its analysis.
xschem raw_read $netlist_dir/dc_vout_pex.raw op
"
}
