v {xschem version=3.4.8RC file_version=1.3}
G {}
K {}
V {}
S {}
F {}
E {}
B 4 180 -1180 740 -560 {fill = false
dash = 8}
P 4 1 180 -1180 {}
T {Capacitive Load} 550 -740 0 0 0.25 0.25 {}
T {Template Testbench for AC analysis - Inverter} 470 -1720 0 0 1.2 1.2 {}
T {Closed-Loop Analysis (Acl, fcu)} 180 -1210 0 0 0.4 0.4 {}
N 840 -720 840 -680 {lab=VDD}
N 840 -620 840 -580 {lab=GND}
N 600 -890 640 -890 {lab=vout}
N 1020 -620 1020 -580 {
lab=GND}
N 1020 -720 1020 -680 {
lab=VSS}
N 440 -970 440 -930 {lab=VDD}
N 280 -890 320 -890 {lab=vin}
N 320 -890 320 -850 {lab=vin}
N 320 -890 380 -890 {lab=vin}
N 320 -790 320 -770 {lab=GND}
N 440 -850 440 -770 {lab=GND}
N 520 -890 600 -890 {lab=vout}
N 600 -890 600 -850 {lab=vout}
N 600 -790 600 -770 {lab=GND}
C {devices/vsource.sym} 840 -650 0 0 {name=VDD value="dc=vdd"}
C {devices/capa.sym} 600 -820 0 0 {name=C2
m=1
value=cload
footprint=1206
device="ceramic capacitor"}
C {devices/lab_pin.sym} 640 -890 0 1 {name=l12 sig_type=std_logic lab=vout}
C {devices/vsource.sym} 1020 -650 0 0 {name=VSS value="dc=0"}
C {devices/gnd.sym} 1020 -580 0 0 {name=l16 lab=GND}
C {devices/lab_wire.sym} 1020 -720 0 0 {name=p1 sig_type=std_logic lab=VSS}
C {devices/gnd.sym} 840 -580 0 0 {name=l2 lab=GND}
C {devices/gnd.sym} 600 -770 0 0 {name=l7 lab=GND}
C {vdd.sym} 840 -720 0 0 {name=l21 lab=VDD}
C {title-3.sym} 0 0 0 0 {name=l67 author="Simon Dorrer" rev=1.0 lock=true}
C {devices/gnd.sym} 440 -770 0 0 {name=l5 lab=GND}
C {vdd.sym} 440 -970 0 0 {name=l9 lab=VDD}
C {devices/lab_pin.sym} 280 -890 0 0 {name=l18 sig_type=std_logic lab=vin}
C {devices/gnd.sym} 320 -770 0 0 {name=l57 lab=GND}
C {inverter.sym} 440 -890 0 0 {name=x1}
C {devices/vsource.sym} 320 -820 0 1 {name=vin spice_ignore=False value="dc=vcm mag=1"
}
C {simulator_commands.sym} 1220 -1250 0 0 {name=Libs_Vacask
simulator=vacask
only_toplevel=false
value="
include \\"sg13cmos5l_vacask_common.lib\\"
// LV devices only. No cornerMOShv.lib: its *_stat section redefines num_sigmas
// next to cornerMOSlv.lib's, which stops the Monte Carlo (tt_stat) runs.
include \\"cornerMOSlv.lib\\" section=mos_CACE\{corner_mos\}
include \\"cornerRES.lib\\" section=res_CACE\{corner_r\}
include \\"cornerDIO.lib\\" section=dio_tt
include \\"CACE\{DUT_path\}\\"
"}
C {simulator_commands.sym} 1220 -1070 0 0 {name=Script_VACASK
simulator=vacask
only_toplevel=false
value="
// Sources and the load C are schematic symbols; Xschem adds their VACASK
// models. measure_ac.py reads the open-loop gain v(vout)/v(vin) from the
// raw file: DC gain at 10 Hz and the upper -3 dB frequency.
control
  var vdd=CACE\{vdd\}
  var vcm=CACE\{vcm\} cload=CACE\{cload\}
  options temp=CACE\{temp\}
  save v(vin) v(vout)
  // One-sample Monte Carlo loop: draws only with a *_mismatch or *_stat
  // corner section, otherwise it is a plain run. Raw file: mc1.1.ac1.raw.
  mc mc1 samples=1 seed=CACE\{iterations=0\}
    analysis ac1 ac from=1 to=1G mode=\\"dec\\" points=101
  endmc
endc
"}
