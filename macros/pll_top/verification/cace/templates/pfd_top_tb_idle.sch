v {xschem version=3.4.8RC file_version=1.3}
G {}
K {}
V {}
S {}
F {}
E {}
T {CACE template: PFD outputs at zero phase error (VACASK)} 20 -900 0 0 0.4 0.4 {}
N 640 -610 660 -610 {lab=dwn}
N 640 -740 660 -740 {lab=up}
N 320 -740 340 -740 {lab=ref}
N 320 -580 340 -580 {lab=div}
N 490 -520 490 -500 {lab=VSS}
N 490 -820 490 -800 {lab=VDD1V2}
C {pfd_top.sym} 490 -660 0 0 {name=x1}
C {lab_pin.sym} 320 -740 0 0 {name=pref sig_type=std_logic lab=ref}
C {lab_pin.sym} 660 -740 0 1 {name=pup sig_type=std_logic lab=up}
C {lab_pin.sym} 660 -610 0 1 {name=pdwn sig_type=std_logic lab=dwn}
C {lab_pin.sym} 320 -580 0 0 {name=pdiv sig_type=std_logic lab=div}
C {lab_pin.sym} 490 -500 1 1 {name=pvss sig_type=std_logic lab=VSS}
C {lab_pin.sym} 490 -820 3 1 {name=pvdd1 sig_type=std_logic lab=VDD1V2}
C {simulator_commands.sym} 20 -400 0 0 {name=Libs_Vacask
simulator=vacask
only_toplevel=false
value="
include \\"sg13cmos5l_vacask_common.lib\\"
include \\"cornerMOSlv.lib\\" section=mos_CACE\{corner_mos\}
include \\"cornerMOShv.lib\\" section=mos_CACE\{corner_mos\}
include \\"cornerRES.lib\\" section=res_typ
include \\"cornerDIO.lib\\" section=dio_tt
include \\"CACE\{DUT_path\}\\"
"}
C {simulator_commands.sym} 260 -400 0 0 {name=Script_VACASK
simulator=vacask
only_toplevel=false
value="
// Reference and divider clocks in phase: the PFD emits only its minimum
// reset pulses. measure_pfd_idle.py averages UP (active-low) and DWN
// (active-high) over the settled tail.
model vsrc vsource
vvdd (VDD1V2 0) vsrc dc=vdd
vss (VSS 0) vsrc dc=0
vref (ref 0) vsrc type=\\"pulse\\" val0=0 val1=vdd rise=tedge fall=tedge width=T/2 delay=phd period=T
vdiv (div 0) vsrc type=\\"pulse\\" val0=0 val1=vdd rise=tedge fall=tedge width=T/2 delay=phd period=T

control
  var vdd=CACE\{vdd\} fref=CACE\{fref\}
  var T=1/fref
  var tedge=T/1000
  var phd=2*T trun=6*T
  options temp=CACE\{temp\} rawfile=\\"binary\\"
  save v(up) v(dwn)
  // One-sample Monte Carlo loop: draws mismatch only with a *_mismatch corner
  // section, otherwise it is a plain run. Raw file: mc1.1.tran1.raw.
  mc mc1 samples=1 seed=CACE\{iterations=0\}
    analysis tran1 tran stop=phd+trun step=tedge maxstep=T/500
  endmc
endc
"}
