# Chipalooza #6: constraints on the Chipalooza PLL

Research for issue #2. Researched on 2026-12-02. Challenge #6 has **not launched**. Its rules,
milestones and slot geometry are not published. Most numbers below are therefore **precedent**
from Challenge #2. Challenge #2 ran on the same PDK (IHP SG13CMOS5L), went through the same
foundry, and taped out on 2026-11-09. These numbers are not confirmed for #6.

Legend: **[#6]** = published for Challenge #6. **[#2]** / **[#4]** = rule or artifact of that
earlier challenge (precedent). **[measured]** = derived by us from a published artifact, not
stated by the organizers. **[unknown]** = not published anywhere we could reach.

## TL;DR

| Item | Answer | Status |
|---|---|---|
| Launch | 2027-06-21, labelled "estimate" | [#6] |
| Deadline 2027-07-05 | **This is the *proposal* deadline, not the GDS or tapeout deadline** | [#6] |
| Tapeout / final GDS date | Not published. Projection from the #2 cadence: final review around 2027-09-27, tapeout around 2027-10-18..25 | [unknown] / projection |
| Area slot | #2 slot wrapper = **537.15 µm × 273.0 µm ≈ 0.147 mm²** (all 18 slots identical). The FAQ estimates 520 × 250 µm (0.13 mm²), or 750 × 340 µm (0.255 mm²) if the die grows to 10 mm². The template "large" size is 500 × 415 µm (0.21 mm²). **No precedent is anywhere near 0.7 mm².** | [measured] / [#2] |
| Dedicated pads | 1–3 per slot on the #2 chip (36 pads over 18 slots). The #2 rules say "0 to 4, depending on project slot". You choose the pad type per pad. | [#2] |
| Shared resources | 4 multiplexed analog buses, 24 digital control bits, 12 digital status bits (SPI-driven), 1 bias voltage, 2 bias currents, enable/clk/reset | [#2] |
| Supplies | 1.2 V digital, 3.3 V analog. They are **split domains** (`vdd_1v2/vss_1v2`, `vdd_3v3/vss_3v3`). The 3.3 V rail goes through a per-slot pMOS power switch (< 1 Ω may be assumed). | [#2] |
| Deliverables | Public repo with all sources. Behavioral documentation. DRC + LVS sign-off results. Post-layout verification over PVT (commercial; 110 °C max is acceptable). Simulation plots. Open-source-verifiable. Follow the Dorrer template (`submission.yaml`, `final/gds|lef|vh`). The harness picks up `slot_<N>.gds`. **CACE is not required by any rules page.** | [#2]/[#4] |
| Review gates | Proposal → schematic + pre-layout sim → layout + post-layout sim → final design review (slot integration). Designs that are not ready at the final review are dropped. | [#2]/[#4] |

## 1. Confirmed for Challenge #6

All sources are on the Chipalooza site. Nothing else about #6 is published.

- Process and foundry: "Challenge #6 — IHP SG13CMOS5L", "Run through IHP. Expected launch June 2027."
  Status "Upcoming". — https://opencircuitdesign.com/chipalooza/index.html
- Schedule table: **Launch Jun 21, 2027; Proposals due Jul 5, 2027.** No review dates, no tapeout
  date. "Note that IHP tapeouts are scheduled several years in advance." —
  https://opencircuitdesign.com/chipalooza/index.html
- Challenge page: "This challenge has not launched yet". The launch date is marked "(estimate)".
  "Rules, regulations, the full milestone schedule, and the leaderboard will be published closer to
  launch." — https://opencircuitdesign.com/chipalooza/challenge-6.html
- Proposal submission is by email to chipalooza@opencircuitdesign.com. The interest survey and the
  forum are at https://fossi-chat.org/#chipalooza. —
  https://opencircuitdesign.com/chipalooza/get-involved.html

**Deadline reconciliation.** The README ("submission deadline is 2027-07-05") and the team chat
("starts June 2027") are both consistent with the site. 2027-06-21 is the launch, and 2027-07-05
is the *proposal* deadline, two weeks after launch. That matches #2 and #4: "Proposal deadline …
(two weeks after start)" (https://opencircuitdesign.com/chipalooza/rules-2.html). The README
mislabels it as the submission deadline. The deadline for design and GDS is set by the tapeout,
which for #6 is unpublished.

## 2. Precedent: Challenge #2 (same PDK, same foundry, taped out 2026-11-09)

### 2.1 Schedule and review gates

From https://opencircuitdesign.com/chipalooza/rules-2.html and
https://opencircuitdesign.com/chipalooza/schedule-2.html:

| #2 milestone | #2 date | Weeks after launch | **#6 projection** (same offsets from 2027-06-21) |
|---|---|---|---|
| Launch | 2026-07-13 | 0 | 2027-06-21 (est.) |
| Proposals due (grace to Aug 10, first challenge only) | 2026-07-27 | +2 | 2027-07-05 (published) |
| Schematic design + pre-layout sim review | week of 2026-08-31 | +7 | ~week of 2027-08-09 |
| Layout + post-layout sim review | week of 2026-09-28 | +11 | ~week of 2027-09-06 |
| Chip top-level integration | 09-28 → 10-19 | | |
| Final design review | week of 2026-10-19 | +14 | ~week of 2027-09-27 |
| IHP tapeout | 2026-11-09 | +17 (rules say "normally 18"; IHP moved the date up a week) | ~2027-10-18 … 10-25 |

The projection is ours. IHP sets the real tapeout date. Rule text: "Designs not ready for tapeout by
the final design review will not make it to IHP tapeout." (rules-2). #4 adds that slot assignment
happens right after the layout review at the latest, and that the final review is a slot-integration
check (https://opencircuitdesign.com/chipalooza/rules-4.html).

#2 parts are due back in May 2027 and go to designers on 2027-06-28. Test results are due
2027-08-30 (schedule-2). **#2 silicon results arrive during the #6 design window.** Slot 6 (ring PLL),
slot 13 (fractional-N CP ring PLL) and slot 18 (LC VCO, ≈5 GHz) on that chip are direct references
for us.

### 2.2 Area slot

- FAQ (organizer, answering a PLL question about loop-filter area): "For IHP I have budgeted for a
  7.5mm² chip area. The test chip I put on the last run was 6.6mm², and a reasonable estimate for
  project slot size on that would be 520µm × 250µm. If I scale that chip size up to 10mm², the slot
  size would be around 750µm × 340µm, although based on Chipalooza Challenge #1 results, the smaller
  area is probably sufficient. I will have to see the set of proposals before I make a final
  decision" — https://opencircuitdesign.com/chipalooza/faq.html
- #2 die: 2.18 mm × 3.28 mm without seal ring, 80-pad frame in a 64-pin QFN, 18 user slots. —
  https://opencircuitdesign.com/chipalooza/challenge-2.html
- **[measured]** All 18 `magic/slotN_wrapper.mag` files on the #2 tapeout branch carry
  `FIXED_BBOX 0 0 107430 54600` at `magscale 1 2`. That scale is 200 units/µm, which
  `scripts/get_project_gds.sh` states explicitly. The bounding box is **537.15 µm × 273.0 µm =
  0.1466 mm²**. Parsing `gds/slot13_wrapper.gds` gives the same 537.150 × 273.000 µm. This is the
  wrapper outline. Usable area inside it may be slightly smaller. —
  https://github.com/RTimothyEdwards/sg13cmos5l_ocd_chipalooza/blob/tapeout_nov_2026/magic/slot13_wrapper.mag ,
  https://github.com/RTimothyEdwards/sg13cmos5l_ocd_chipalooza/blob/tapeout_nov_2026/scripts/get_project_gds.sh
- #4 rule (precedent): "The design should not expand to fill the slot simply because the area is
  available". A shared slot holds several projects, with one repository owning the slot layout. —
  https://opencircuitdesign.com/chipalooza/rules-4.html
- The #2 rules say designs that finish but do not fit "may be delayed to the second IHP challenge (a
  1-year delay)". The second IHP challenge is #6. **Leftover #2 designs may compete with #6 proposals
  for slots.** — https://opencircuitdesign.com/chipalooza/rules-2.html

**Inconsistency, unresolved.** The official repository template is the one rules-4 Rule 18 calls
"made for the IHP challenge by Simon Dorrer"
(https://github.com/simi1505/sg13cmos5l_chipalooza_analog_project). It offers three slot sizes:
`tiny` 200 × 200 µm, `small` 500 × 200 µm, `large` 500 × 415 µm. It also has an eFPGA-style pin
interface (`ui_in`/`uo_out`/`uio_*`, `analog_0..2`, `VPWR/VGND/VAPWR`). Neither the sizes nor that
interface match the #2 harness that actually taped out. In the harness, every slot is 537 × 273 µm
with the wrapper ports listed in §2.3. Slot 18 declared `slot-size: large` in its `submission.yaml`
and still sits in the same 537 × 273 µm wrapper
(https://bitbucket.org/chrisgj198/sg13cmos5l_chipalooza2_lc_vco). The template also warns that its
precheck "rejects `analog-pins` greater than 0 unless `slot-size` is `small`". The #6 geometry must
come from the organizers.

### 2.3 Pads, pins and shared resources

- #2 per-project resource list: 1.2 V digital supply, 3.3 V analog supply, 1.2 V bandgap voltage,
  1 bandgap-referenced bias voltage, 2 bandgap-referenced current sources, 4 multiplexed shared
  analog signals, **0–4 dedicated analog pads "depending on project slot"**, 24 digital inputs, 12
  digital outputs. "Any exceptions … need to be approved." "Approval is needed for any project
  requiring sole access to a pin." Proposals must document the allowable pad-to-project resistance
  so that the switches can be sized. — https://opencircuitdesign.com/chipalooza/rules-2.html
- As built for #2: "different slots have from 1 to 3 dedicated pins". The designer chooses each
  pad's type from 11 IHP I/O cells: `IOPadIn`, `IOPadOut4/16/30mA`, `IOPadTriOut*`, `IOPadInOut*`,
  `IOPadAnalog`. Custom pads are also possible (slot 7 used Single2Diff/Diff2Single). The power
  pads, SPI pins and shared pins are fixed. —
  https://github.com/RTimothyEdwards/sg13cmos5l_ocd_chipalooza/blob/tapeout_nov_2026/README ,
  https://github.com/RTimothyEdwards/sg13cmos5l_ocd_chipalooza/blob/tapeout_nov_2026/config.txt
  - **[measured]** from config.txt: 36 dedicated pads over 18 slots (5 slots × 1, 9 × 2, 4 × 3). Both #2
    PLLs (slot 6, slot 13) used 2 pads: `IOPadIn` for the reference and `IOPadOut16mA` for the clock out.
- The slot wrapper port list (#2, slot 13 shown; all slots are generated the same way):
  `sN_an[..]` (+ `_esd` variants), `vbias`, `dig_in[23:0]`, `dig_out[11:0]`, `ibias0`, `ibias1`,
  `analog_bus0..3`, `vss_1v2`, `vdd_1v2`, `vss_3v3`, `vdd_3v3`, `enable`, `clk`, `reset`. —
  https://github.com/RTimothyEdwards/sg13cmos5l_ocd_chipalooza/blob/tapeout_nov_2026/verilog/gl/slot13_wrapper_lvs.v
- FAQ details. `dig_in`/`dig_out` are SPI-register bits, not pads ("24 multiplexed control bits and
  12 multiplexed status bits"). The analog-mux switch target on IHP is ~50 Ω (it was ~220 Ω on
  sky130). Bias current DAC: 5-bit, 50 nA–10.32 µA over four scales. Voltage reference: 0.3–2.4 V
  in 0.3 V steps, or 0.4–3.2 V in 0.4 V steps. A dedicated digital input pin can be requested. On
  clock output: "clk_out up to ~800 MHz almost certainly can't go through an analog mux … You will
  be limited to the current set of available IHP pads … Building your own high-speed driver is
  discouraged for the first run … An output divider is preferred." Proposals must "declare how many
  pads are needed, and if any of the pads must be low resistance and cannot be shared". —
  https://opencircuitdesign.com/chipalooza/faq.html

### 2.4 Supplies

- 1.2 V digital and 3.3 V analog (rules-2 resource list). The digital core target is 1.2 V. IHP
  standard cells are characterized from 1.08 V to 1.65 V and from −40 °C to +125 °C. —
  https://opencircuitdesign.com/chipalooza/rules-2.html , https://opencircuitdesign.com/chipalooza/faq.html
- Each slot has a power-gated 3.3 V pMOS switch. It simulated at ~1.4 Ω on #2 and will be upsized,
  so designers may assume < 1 Ω. There is a per-slot power-on signal plus a per-block digital enable.
  — https://opencircuitdesign.com/chipalooza/faq.html
- The grounds are split per domain (`vss_1v2` / `vss_3v3`) at the wrapper. The harness README notes
  that top-level LVS currently fails "to cleanly separate the 3.3V and 1.2V ground domains". —
  wrapper .v and README above.

### 2.5 Deliverables and sign-off

From rules-2 and rules-4 (https://opencircuitdesign.com/chipalooza/rules-2.html,
https://opencircuitdesign.com/chipalooza/rules-4.html):

- A public git repository "must contain all files needed to completely reproduce and verify the IP
  block", and the block must be usable as a component in a larger system.
- It must be verifiable with open-source EDA. A design that cannot be verified with open-source tools
  is rejected. AI may help with the design but must not be needed to use, verify or modify it.
- Full behavioral description in the repo. Plain-text integration files.
- "Sign-off data is required (final DRC and LVS results)". Simulation results as plots, with raw
  data reproducible from the sources.
- Spec met in **post-layout** verification over PVT corners at commercial spec (110 °C max is
  acceptable). Spec changes mid-design need approval.
- License: a standard open-source license, Apache 2.0 preferred, "other similar licenses will be
  considered".
- #4 Rule 20 (precedent): two layout forms, one standalone and reusable, one in the slot wrapper.
- Template (#4 Rule 18 points to it): `submission.yaml` (`top-cell`, `slot-size`, `analog-pins`,
  descriptions) and `final/gds`, `final/lef`, `final/vh` (plus `final/lib`), each matched exactly
  once by the precheck. The flow runs in IIC-OSIC-TOOLS ≥ 2026.08. —
  https://github.com/simi1505/sg13cmos5l_chipalooza_analog_project
- Harness integration: "Users are instructed to provide a file named slot_<N>.gds holding a top cell
  of the same name", searched in `final/gds/`, then `gds/`. LVS on the populated chip is never run.
  Each designer's own LVS is the sign-off. —
  https://github.com/RTimothyEdwards/sg13cmos5l_ocd_chipalooza/blob/tapeout_nov_2026/scripts/get_project_gds.sh ,
  harness README.
- **CACE:** neither rules-2 nor rules-4 contains the string "CACE". We grepped the raw HTML. The
  template uses CACE to characterize its example sub-macro. So CACE is the expected tool by
  convention, but no rules page requires it.
- Proposal content (all challenges): IP block type, I/O list including test ports and special needs,
  functional description, target spec (typ/min/max plus absolute limits), test-plan outline. The CVs
  and the equipment list go separately. "Leave personal and institutional details out of the main
  proposal document", because it becomes public documentation. —
  https://opencircuitdesign.com/chipalooza/get-involved.html

### 2.6 Awards

#2 states no award amount. #4 pays $1,500 per project, half at tapeout and half after published
measurement results (https://opencircuitdesign.com/chipalooza/challenge-4.html, rules-4). The #6
award is unknown.

## 3. Mismatches with `macros/pll_top/doc/chipalooza_pll_proposal.md`

1. **Area ≤ 0.7 mm² is 3–5× too large.** Precedent slots are 0.13–0.26 mm², and the #2 harness is
   0.147 mm². The SMACD'26 reference PLL is 0.62 mm², which also does not fit.
2. **The inductor does not fit the slot.** The ported spiral starts at R_out = 218 µm. Read as a
   radius, that is a ~436 µm outer dimension before any keep-out. That exceeds the 273 µm short
   side of the #2 slot, and even the template's 415 µm "large" height. Fitting needs a much smaller
   spiral, a higher VCO frequency (slot 18 runs at ≈5 GHz), or organizer approval for a bigger or
   double slot. The optional inductor test structure is very unlikely to fit.
3. **The pin list exceeds the dedicated-pad budget.** The proposal wants `ref_in`, `clk_out` and
   `test_out` as real pads, plus `vctrl`, `ibias`, `vbg` and three supplies. The precedent mapping
   is below.
   - `ref_in` and `clk_out` go on dedicated pads. This is the #2 PLL pattern: `IOPadIn` +
     `IOPadOut16mA`.
   - `test_out` needs a 3rd dedicated pad, which only some slots get, or it is muxed onto `clk_out`.
   - `en` maps to `enable`. `lock` maps to a `dig_out` bit. The `cfg_*` shift-register lines are
     driven from 3 of the 24 `dig_in` bits. 20-bit FRAC + N + band + P + modes is more than 24 bits,
     so keep the shift register.
   - `vctrl` goes on a shared `analog_bus` (~50 Ω mux, low frequency only). `ibias` maps to
     `ibias0/1` (50 nA–10.32 µA). `vbg` maps to `vbias` set to 1.2 V, or the 1.2 V bandgap resource.
4. **Up to 650 MHz at the pads.** The output is limited to IHP standard I/O cells, and custom drivers
   are discouraged. Check the `IOPadOut16/30mA` toggle limit. The design may need a lower top
   frequency or a larger minimum P.
5. **A single `VSS` versus split `vss_1v2` / `vss_3v3`.** In addition, the 3.3 V supply arrives
   through a < 1 Ω power switch. This affects the regulator and the VCO supply plan.
6. **The proposal names a person** in its AI-assistance note. The rules ask that personal details be
   kept out of the main proposal document.
7. **The README calls 2027-07-05 the "submission deadline".** It is the proposal deadline. The GDS
   deadline is about 3 months later (projected).
8. License: the repo uses Solderpad 2.1, and the rules prefer Apache 2.0. Solderpad is probably
   acceptable as a "similar license" (the template itself is Apache-2.0 WITH SHL-2.1), but confirm.

## 4. Open unknowns (questions for the organizers)

- The #6 slot size and shape. Can one project use two slots? Do leftover #2 designs take #6 slots?
- The number of dedicated pads per slot for #6, and the rule for a 3rd pad.
- The #6 review dates and the IHP tapeout date. (#6 harness die size: is it still a 7.5 mm² budget?)
- Will CACE characterization be mandatory? What is the exact precheck?
- Which template is authoritative: the eFPGA-style Dorrer template or the #2 harness slot interface?
- The #6 award amount and its conditions.
- Forum content at https://fossi-chat.org/#chipalooza (a Matrix/Element client) needs a login. **It
  was not reached** for this research, and neither were Tim Edwards' office-hours notes. The FAQ
  page appears to contain the answered office-hours questions.

## Sources

- https://opencircuitdesign.com/chipalooza/index.html
- https://opencircuitdesign.com/chipalooza/challenge-6.html
- https://opencircuitdesign.com/chipalooza/challenge-2.html
- https://opencircuitdesign.com/chipalooza/rules-2.html
- https://opencircuitdesign.com/chipalooza/schedule-2.html
- https://opencircuitdesign.com/chipalooza/challenge-4.html
- https://opencircuitdesign.com/chipalooza/rules-4.html
- https://opencircuitdesign.com/chipalooza/faq.html
- https://opencircuitdesign.com/chipalooza/get-involved.html
- https://github.com/RTimothyEdwards/sg13cmos5l_ocd_chipalooza/tree/tapeout_nov_2026 (README, config.txt,
  magic/slot*_wrapper.mag, gds/slot13_wrapper.gds, verilog/gl/slot13_wrapper_lvs.v, scripts/get_project_gds.sh)
- https://github.com/simi1505/sg13cmos5l_chipalooza_analog_project (README.md, submission.yaml)
- https://github.com/bhagwat-rahul/sg13cmos5l_rahulbhagwat_ip_pll_fractional_n_charge_pump_ring_osc (#2 slot 13, floorplan templates)
- https://bitbucket.org/chrisgj198/sg13cmos5l_chipalooza2_lc_vco (#2 slot 18 LC VCO, submission.yaml)
- https://github.com/iic-jku/ihp-sg13cmos5l-ams-chip-template is a *full-chip* template (1.6 × 1.6 mm,
  own padframe). It sets no Chipalooza slot constraints. It is relevant only as the flow this repo follows.
