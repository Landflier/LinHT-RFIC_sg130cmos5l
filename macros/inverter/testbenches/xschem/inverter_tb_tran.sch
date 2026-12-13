v {xschem version=3.4.8RC file_version=1.3}
G {}
K {}
V {}
S {}
F {}
E {}
B 2 1640 -1240 2440 -840 {flags=graph
y1=-0.0008
y2=-0.00074
ypos1=0
ypos2=2
divy=5
subdivy=1
unity=1
x1=0
x2=0.005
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
B 2 1640 -820 2440 -420 {flags=graph
y1=0.33
y2=0.99
ypos1=0
ypos2=2
divy=5
subdivy=1
unity=1
x1=0
x2=0.005
divx=5
subdivx=1
xlabmag=1.0
ylabmag=1.0
node="vin
vout"
color="4 7"
dataset=-1
unitx=1
logx=0
logy=0
linewidth_mult=3
autoload=0}
T {Testbench for transient analysis - Inverter} 740 -1730 0 0 1 1 {}
N 1380 -1080 1380 -1040 {lab=VDD}
N 1380 -980 1380 -940 {lab=GND}
N 980 -840 980 -820 {lab=vin}
N 920 -840 980 -840 {lab=vin}
N 980 -840 1040 -840 {lab=vin}
N 1380 -840 1460 -840 {lab=vout}
N 980 -760 980 -740 {lab=GND}
N 1260 -840 1260 -820 {lab=vout}
N 1380 -840 1380 -820 {lab=vout}
N 1260 -840 1380 -840 {lab=vout}
N 1180 -840 1260 -840 {lab=vout}
N 1260 -760 1260 -740 {lab=GND}
N 1380 -760 1380 -740 {lab=GND}
N 1100 -940 1100 -880 {lab=VDD}
N 1100 -800 1100 -740 {lab=GND}
C {title-3.sym} 0 0 0 0 {name=l2 author="Simon Dorrer" rev=1.0 lock=true}
C {devices/vsource.sym} 1380 -1010 0 0 {name=VDD value="dc=vdd"}
C {devices/gnd.sym} 1380 -940 0 0 {name=l3 lab=GND}
C {vdd.sym} 1380 -1080 0 0 {name=l7 lab=VDD}
C {devices/lab_pin.sym} 1460 -840 0 1 {name=l12 sig_type=std_logic lab=vout}
C {devices/vsource.sym} 980 -790 0 1 {name=vsine spice_ignore=False value="type=\\\"sine\\\" sinedc=vcm ampl=10m freq=1k"
}
C {devices/lab_pin.sym} 920 -840 0 0 {name=l22 sig_type=std_logic lab=vin}
C {devices/gnd.sym} 980 -740 0 0 {name=l26 lab=GND}
C {devices/gnd.sym} 1100 -740 0 0 {name=l1 lab=GND}
C {vdd.sym} 1100 -940 0 0 {name=l4 lab=VDD}
C {capa.sym} 1260 -790 0 0 {name=C1
m=1
value=cload
footprint=1206
device="ceramic capacitor"
}
C {res.sym} 1380 -790 0 0 {name=R1
value=rload
footprint=1206
device=resistor
m=1
spice_ignore=true
spectre_ignore=true}
C {devices/gnd.sym} 1260 -740 0 0 {name=l5 lab=GND}
C {devices/gnd.sym} 1380 -740 0 0 {name=l6 lab=GND}
C {inverter.sym} 1100 -840 0 0 {name=x1}
C {inverter.sym} 1100 -1260 0 0 {name=x2
spice_ignore=true
spectre_ignore=true}
C {inverter_pex.sym} 1340 -1260 0 0 {name=x3
spice_ignore=true
spectre_ignore=true}
C {simulator_commands.sym} 1960 -1410 0 0 {name=Libs_Vacask
simulator=vacask
only_toplevel=false
value="
include \\"sg13cmos5l_vacask_common.lib\\"
include \\"cornerMOSlv.lib\\" section=mos_tt
include \\"cornerMOShv.lib\\" section=mos_tt
include \\"cornerRES.lib\\" section=res_typ
include \\"cornerDIO.lib\\" section=dio_tt
"}
C {simulator_commands.sym} 80 -1370 0 0 {name=Script_VACASK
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
  // 10 mV, 1 kHz sine around vcm, five periods (raw: tran_inv.raw).
  analysis tran_inv tran stop=5m step=1u maxstep=1u
endc
"}
C {launcher.sym} 1700 -1410 0 0 {name=h7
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
C {devices/launcher.sym} 1700 -1350 0 0 {name=h3
descr="OP annotate"
tclcommand="
# VACASK names each raw file after its analysis: 'analysis op1 op' writes op1.raw
xschem annotate_op $netlist_dir/op1.raw
"
}
C {devices/launcher.sym} 1700 -1290 0 0 {name=h4
descr="Load waves"
tclcommand="
# VACASK names each raw file after its analysis.
xschem raw_read $netlist_dir/tran_inv.raw tran
"
}
