v {xschem version=3.4.8RC file_version=1.3}
G {}
K {}
V {}
S {}
F {}
E {}
B 2 1640 -700 2440 -300 {flags=graph
y1=13
y2=180
ypos1=0
ypos2=2
divy=5
subdivy=1
unity=1
x1=-1
x2=10
divx=5
subdivx=8
xlabmag=1.0
ylabmag=1.0
node="\\"OL Phase; ph(vout)\\""
color=4
dataset=-1
unitx=1
logx=1
logy=0
linewidth_mult=4}
B 2 1640 -1120 2440 -720 {flags=graph
y1=-27
y2=32
ypos1=0
ypos2=2
divy=5
subdivy=4
unity=1
x1=-1
x2=10
divx=5
subdivx=8
xlabmag=1.0
ylabmag=1.0
node="\\"OL Magnitude; vout vin / db20()\\""
color=4
dataset=-1
unitx=1
logx=1
logy=0
linewidth_mult=4}
T {Design Testbench for AC OL analysis - Inverter} 600 -1730 0 0 1 1 {}
N 1360 -1080 1360 -1040 {lab=VDD}
N 1360 -980 1360 -940 {lab=GND}
N 1000 -840 1000 -820 {lab=vin}
N 940 -840 1000 -840 {lab=vin}
N 1000 -840 1060 -840 {lab=vin}
N 1360 -840 1440 -840 {lab=vout}
N 1000 -760 1000 -740 {lab=GND}
N 1260 -840 1260 -820 {lab=vout}
N 1200 -840 1260 -840 {lab=vout}
N 1360 -840 1360 -820 {lab=vout}
N 1260 -840 1360 -840 {lab=vout}
N 1260 -760 1260 -740 {lab=GND}
N 1360 -760 1360 -740 {lab=GND}
N 1120 -940 1120 -880 {lab=VDD}
N 1120 -800 1120 -740 {lab=GND}
C {title-3.sym} 0 0 0 0 {name=l2 author="Simon Dorrer" rev=1.0 lock=true}
C {devices/vsource.sym} 1360 -1010 0 0 {name=VDD value="dc=vdd"}
C {devices/gnd.sym} 1360 -940 0 0 {name=l3 lab=GND}
C {vdd.sym} 1360 -1080 0 0 {name=l7 lab=VDD}
C {devices/lab_pin.sym} 1440 -840 0 1 {name=l12 sig_type=std_logic lab=vout}
C {devices/vsource.sym} 1000 -790 0 1 {name=vin spice_ignore=False value="dc=vcm mag=1"
}
C {devices/lab_pin.sym} 940 -840 0 0 {name=l22 sig_type=std_logic lab=vin}
C {devices/gnd.sym} 1000 -740 0 0 {name=l26 lab=GND}
C {devices/gnd.sym} 1120 -740 0 0 {name=l1 lab=GND}
C {vdd.sym} 1120 -940 0 0 {name=l4 lab=VDD}
C {capa.sym} 1260 -790 0 0 {name=C1
m=1
value=cload
footprint=1206
device="ceramic capacitor"
}
C {res.sym} 1360 -790 0 0 {name=R1
value=rload
footprint=1206
device=resistor
m=1
spice_ignore=true
spectre_ignore=true}
C {devices/gnd.sym} 1260 -740 0 0 {name=l5 lab=GND}
C {devices/gnd.sym} 1360 -740 0 0 {name=l6 lab=GND}
C {inverter.sym} 1120 -840 0 0 {name=x1}
C {inverter.sym} 1120 -1260 0 0 {name=x2
spice_ignore=true
spectre_ignore=true}
C {inverter_pex.sym} 1360 -1260 0 0 {name=x3
spice_ignore=true
spectre_ignore=true}
C {simulator_commands.sym} 1960 -1270 0 0 {name=Libs_Vacask
simulator=vacask
only_toplevel=false
value="
include \\"sg13cmos5l_vacask_common.lib\\"
include \\"cornerMOSlv.lib\\" section=mos_tt
include \\"cornerMOShv.lib\\" section=mos_tt
include \\"cornerRES.lib\\" section=res_typ
include \\"cornerDIO.lib\\" section=dio_tt
"}
C {simulator_commands.sym} 60 -1450 0 0 {name=Script_VACASK
simulator=vacask
only_toplevel=false
value="
// Sources, R and C are schematic symbols; Xschem adds their VACASK models.
// Values in 'var' are visible to the netlist and to the control block;
// netlist 'parameters' are not visible in control.

control
  var vdd=1.5
  var vcm=vdd/2 cload=10p rload=1k
  options temp=27 reltol=1e-4 abstol=1e-15
  save default
  analysis op1 op
  // Open-loop gain v(vout)/v(vin), 0.1 Hz to 10 GHz (raw: ac_ol.raw).
  analysis ac_ol ac from=0.1 to=10G mode=\\"dec\\" points=101
endc
"}
C {launcher.sym} 1700 -1280 0 0 {name=h7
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
C {devices/launcher.sym} 1700 -1220 0 0 {name=h3
descr="OP annotate"
tclcommand="
# VACASK names each raw file after its analysis: 'analysis op1 op' writes op1.raw
xschem annotate_op $netlist_dir/op1.raw
"
}
C {devices/launcher.sym} 1700 -1160 0 0 {name=h4
descr="Load waves"
tclcommand="
# VACASK names each raw file after its analysis.
xschem raw_read $netlist_dir/ac_ol.raw ac
"
}
