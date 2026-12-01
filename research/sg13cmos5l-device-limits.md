# SG13CMOS5L device limits for the Chipalooza PLL

Research note for issue #3 (wayfinder:research). Question: what do the IHP SG13CMOS5L devices allow for the
fractional-N LC-VCO PLL. That covers the supply voltages, the MOM and MOS-cap densities, the varactor C ratio and
the inductor Q on TopMetal1.

Date: 2026-12-02. All upstream links are pinned to commits:

- IHP-Open-PDK `main` at `e73adb4` → `PDK/` below means
  `https://github.com/IHP-GmbH/IHP-Open-PDK/blob/e73adb4045731ddec21634146d536380057f6a26/`
- SMACD'26 repo at `dd4be9d` → `SMACD/` below means
  `https://github.com/Manimohan05/SG13G2_2.4GHz_LC_VCO_FPLL/blob/dd4be9d800bd5c466d709e9b814459eb9a9308cf/`

Evidence labels used throughout:

| Label | Meaning |
|---|---|
| **[PCM]** | Foundry process-control spec value (IHP process spec). Measured on wafers. |
| **[DOC]** | Foundry or PDK document or rule deck (layout rules, ITF stack, liberty corner names). |
| **[MODEL]** | Shipped PDK compact model. *Not validated on CMOS5L silicon* where noted. |
| **[3P-SIM]** | Third-party simulation (SMACD'26 paper and repo). Not measured. |
| **[EST]** | My estimate. The method is given every time. |

## TL;DR

1. **Two premises in the proposal are wrong.** CMOS5L *does* ship a varactor, `sg13_hv_svaricap`, the same thick-oxide
   device and model the SMACD'26 VCO uses. And the repo's `cap_mfringe` density (2.32 fF/µm² for M1–M4) is stale.
   Upstream now ships `cap_cmomf` at 1.29 fF/µm² and `cap_cmomi` at 1.09 fF/µm². The stale value overstates the
   density by about 1.8×.
2. **Supplies.** LV core 1.2 V *and* 1.5 V are both characterised corners (±10 %). The LV gate limit is
   V_GS ≤ 1.65 V at 125 °C. HV is 3.3 V maximum at 27 °C, valid only for L ≥ 0.6 µm (NMOS) or L ≥ 0.5 µm (PMOS).
   So the proposal's 1.2 V + 3.3 V and `doc/design_plan.md`'s 1.5 V are both legal.
3. **Capacitor density per mm²** (MIM in SG13G2 is 1.5 nF/mm² for reference):
   - `cap_cmomi` (M1–M4): 1.09 nF/mm² [MODEL]
   - `cap_cmomf` (M1–M4): 1.29 nF/mm² [MODEL]
   - Thin-oxide MOS cap: Cox ≈ 13–14 nF/mm² [PCM-derived], realistic inversion value about 10–12 nF/mm² [EST]
   - Thick-oxide MOS cap: Cox ≈ 4.6–4.7 nF/mm² [PCM-derived]
4. **Varactor ratio.** `sg13_hv_svaricap` gives Cmax/Cmin = 1.72 typ (1.47–2.02) over −3…+3 V at L = 0.3 µm [PCM].
   SMACD simulated 70→200 fF (2.9×) over a 1.2 V V_ctrl at L = 0.8 µm with the identical model [3P-SIM].
   No source gives an inversion-mode PMOS ratio. My hand estimate is 2.7× (L = 0.13 µm) to about 4.8× (L = 0.5 µm),
   full quasi-static swing [EST].
5. **Inductor Q on TopMetal1** (same geometry as the SMACD 4 nH spiral): **Q ≈ 9–11 at 2.45 GHz [EST]**.
   The range is 8–13.6 over the stated assumptions. The proposal's 10–13 is the optimistic half. 13 needs the
   substrate loss to stay the same as on TopMetal2, which is unlikely with the spiral 2.1× closer to the silicon.
   Only an openEMS run on a CMOS5L stack settles this. There is no upstream openEMS stackup for CMOS5L.

## 1. Supply voltages

| Device / domain | Limit | Source |
|---|---|---|
| LV NMOS/PMOS/iNMOS | **V_GS ≤ 1.65 V at 125 °C** (1 FIT in 10 yr, TDDB). PCM conditions at 1.2 V. | [PCM] `doc/ihp-sg13cmos5l-Open-PDK/sg13cmos5l_os_process_spec.pdf` §2.1.1–2.1.3 |
| HV NMOS / HV iNMOS | **V_GS ≤ 3.3 V (Maximum) at 27 °C for L_G ≥ 0.6 µm** (1 FIT in 10 yr, HCI). PCM conditions at 3.3 V. | [PCM] same, §2.1.4, §2.1.6 |
| HV PMOS | **V_GS ≤ 3.3 V (Maximum) at 27 °C for L_G ≥ 0.5 µm** | [PCM] same, §2.1.5 |
| Minimum drawn HV gate L | 0.45 µm (3.3 V NFET), 0.40 µm (3.3 V PFET), i.e. *below* the lengths the 3.3 V rating is given for | [DOC] `sg13cmos5l_os_layout_rules.pdf` Gat.a3 / Gat.a4 |
| LV BV_DSS | NMOS ≥ 2.0 V (2.7 typ), PMOS −2.9 typ / −2.2 max | [PCM] §2.1.1–2.1.2 |
| Std-cell liberty corners | `typ_1p20V_25C`, `slow_1p08V_125C`, `fast_1p32V_m40C` **and** `typ_1p50V_25C`, `slow_1p35V_125C`, `fast_1p65V_m40C` | [DOC] `PDK/ihp-sg13cmos5l/libs.ref/sg13cmos5l_stdcell/lib/` |
| IO-cell corners | core 1.2 V or 1.5 V with IO 3.3 V typ, 3.0 V slow, **3.6 V fast** | [DOC] `PDK/ihp-sg13cmos5l/libs.ref/sg13cmos5l_io/lib/` |

What this means:

- **1.2 V and 1.5 V are both legal LV rails.** Both have characterised digital corners, identical to SG13G2.
  So the 1.5 V in `doc/design_plan.md` is not an SG13G2-only artefact.
- **The 3.3 V HV rail is rated as a *maximum* at 27 °C, and only for long devices.** The ±10 % rail test in the
  proposal (3.63 V) and the IO 3.6 V fast corner both sit above it. The process spec does not say how the 3.3 V
  "maximum" relates to the 3.6 V IO corner, or what happens at 125 °C. **Unresolved, see open unknowns.** Any HV
  device on a 3.3 V rail should use L ≥ 0.6 / 0.5 µm, not the 0.45 / 0.40 µm drawing minimum.
- The proposal's local regulator (3.3 V → VCO/CP rail) is device-legal. Whether the VCO runs at 1.2 V (SMACD did,
  with LV cross-coupled pairs) or at a higher regulated rail on HV devices belongs to ticket #7.

## 2. Capacitors: MOM and MOS-cap density

There is no MIM. Layers MIM (36/0) and Vmim (129/0) are on the *forbidden* list, as are TopVia2, TopMetal2 and
Metal5 [DOC] (`sg13cmos5l_os_layout_rules.pdf` §3.2). The in-repo guide confirms that `cap_cmim` / `cap_rfcmim`
instances must be *replaced*, not re-cornered
(`doc/ihp-sg13cmos5l-Open-PDK/sg13cmos5l_ngspice_mc_mm_guide.md` line 50).

### 2.1 MOM capacitors

| Device | Density (M1–M4, full stack) | Model depth | Source |
|---|---|---|---|
| `cap_cmomi` (IHP interdigitated MoM) | **1.09 fF/µm² = 1.09 nF/mm²** of active area (N = 4 layers). N = 3: 0.82. N = 2: 0.55 (extrapolated). Plus a feed term. | Full RF equivalent circuit to ~50 GHz. Coefficients *transferred from SG13G2 by layer count*, **not validated on CMOS5L silicon**. No corners and no mismatch. | [MODEL] `PDK/ihp-sg13cmos5l/libs.tech/verilog-a/cap_cmomi/cap_cmomi.va` lines 278–282 |
| `cap_cmomf` (metal fringe; renamed from `cap_mfringe`) | **0.372 + (N−1)·0.305 fF/µm² → 1.29 nF/mm²** for M1–M4 | Low-frequency C only. No R/L, no SRF, no substrate node. Magic extraction recalibrated against 3D OpenEMS (PR #69). **Simulation-derived, not silicon.** No corners and no mismatch. | [MODEL] `PDK/ihp-sg13cmos5l/libs.tech/verilog-a/cap_cmomf/cap_cmomf.va` lines 46–57, 117–119 |
| **This repo's** `cap_mfringe` | 0.67 + 3·0.55 = **2.32 fF/µm²** | Stale pre-recalibration pair. The upstream header says: *"Do NOT use the earlier 0.67 / 0.55 fF/µm² pair … it overstates the density by about a factor of 1.8."* | `models/vacask/ihp-sg13cmos5l/models/cap_mfringe.lib` lines 24–29 |
| SG13G2 MIM, for reference | 1.5 fF/µm² (1.35–1.65) | — | [PCM] `PDK/ihp-sg13g2/libs.doc/doc/SG13G2_os_process_spec.pdf` §2.12 |

Upstream builds both MOMs on M1–M4 only. The thin-metal minimum width/space is 0.16/0.18 µm on M1 and
0.20/0.21 µm on M2–M4 [DOC]. No capacitor is offered on TopMetal1.

Loop-filter area example. The SMACD'26 integrating cap is `cap_cmim` 16 × 48.34 µm² = 56.1 pF in 0.037 mm² at
1.5 fF/µm² (`SMACD/README.md` §4.4). The same 56 pF on CMOS5L needs:

| Implementation | Area for 56 pF |
|---|---|
| `cap_cmomi` (1.09) | ≈ 0.051 mm² (+ feed/pad overhead) |
| `cap_cmomf` (1.29) | ≈ 0.044 mm² |
| *stale* `cap_mfringe` (2.32) | ≈ 0.024 mm² ← would under-budget by 1.8× |
| thin-oxide MOS cap (Cox basis 14 fF/µm²) | ≈ 0.004 mm² (≈ 0.005 mm² at 11 fF/µm² [EST]) |
| thick-oxide MOS cap (4.7 fF/µm²) | ≈ 0.012 mm² |

Neither MOM model has any corner or mismatch spread. Budget the C tolerance by hand
(`sg13cmos5l_ngspice_mc_mm_guide.md` §6, lines 207–218).

### 2.2 MOS capacitors

`sg13_moscap_n` and `sg13_moscap_p` exist upstream. They use LV PSP103 cards in two-terminal wrappers and are
shared with SG13G2 by symlink [MODEL] (`PDK/ihp-sg13cmos5l/libs.tech/ngspice/models/sg13g2_moscap_mod.lib`;
`sg13cmos5l_ngspice_mc_mm_guide.md` line 32). Note: the in-repo VACASK port in `models/vacask/` has **no** moscap
or cmomi/cmomf files yet.

Gate-oxide thickness [PCM] (process spec §3.6) comes from measured Cox per method [A.x],
t_ox = 3.9·ε0·A / C_ox. So 3.9·ε0/t_ox is the documented area capacitance:

| Oxide | t_ox (typ) | C_ox = 3.9·ε0/t_ox |
|---|---|---|
| LV over NWell (PMOS / moscap_p) | 2.45 nm (2.25–2.65) | **14.1 fF/µm²** |
| LV over PWell (NMOS / moscap_n) | 2.65 nm (2.45–2.85) | **13.0 fF/µm²** |
| HV over NWell | 7.3 nm | **4.7 fF/µm²** |
| HV over PWell | 7.5 nm | **4.6 fF/µm²** |

[EST] The usable inversion/accumulation C of the thin-oxide cap is lower than this because of poly depletion,
inversion-layer quantum effects and contact/well overhead in the layout. I assume about 75–85 % of C_ox, so
≈ 10–12 fF/µm² on the drawn gate. That is a rule of thumb, not a sourced number; simulate the PSP card to confirm.

**Gate leakage is unknown.** The thin LV oxide is ≈ 2.2–2.6 nm. I found no sourced leakage density. For a
charge-pump integrating cap, leakage turns into a static phase offset and reference spur, so it has to be simulated
(PSP gate-current model) before a thin-oxide MOS cap is used as C1. A thick-oxide (HV) MOS cap or a MOM avoids the
question. MOS caps are also voltage-dependent, so keep them biased well into accumulation or inversion over the
whole V_ctrl range.

### 2.3 Tank cap bank

At 4 nH, the tank needs C ≈ 1.31 pF at 2.2 GHz and 0.94 pF at 2.6 GHz (1.06 pF at 2.45 GHz) [EST: 1/(ω²L)].
That is about 0.37 pF of switched-plus-varactor swing. Area is not the constraint here: about 340 µm² of
`cap_cmomi`. Q is the constraint. Use `cap_cmomi`, which has the RF model; `cap_cmomf` has no loss model at all,
so its RF Q would read as infinite.

## 3. Varactor

### 3.1 `sg13_hv_svaricap` exists on CMOS5L

The proposal says "no varicap model in the PDK". That is wrong. Evidence:

- **PCM spec section** in the CMOS5L process spec: §2.2.4 "S-Varicap, Thick Gate Oxide" [PCM].
- **Model**: `sg13g2_svaricaphv_mod.lib` is in the CMOS5L model dir upstream and **in this repo's VACASK port**
  (`models/vacask/ihp-sg13cmos5l/models/sg13g2_svaricaphv_mod.lib`). The upstream CMOS5L and SG13G2 copies are
  identical (diffed, comment lines excluded). The guide says it is a symlink
  (`sg13cmos5l_ngspice_mc_mm_guide.md` lines 26, 31).
- **Layout PCell**: `PDK/ihp-sg13cmos5l/libs.tech/klayout/python/sg13cmos5l_pycell_lib/ihp/SVaricap_code.py`.
  Choices: W ∈ {3.74, 9.74} µm, L ∈ {0.3, 0.8} µm, Nx = 1–10.
- **LVS**: `PDK/ihp-sg13cmos5l/libs.tech/klayout/tech/lvs/rule_decks/cap_svaricap_cmos5l.lvs`.
- **Layer** Varicap (70/0) is defined and *not* on the forbidden list [DOC].
- **Gap**: the CMOS5L layout-rules PDF has no varicap device-rule section (§6 covers Rsil, Rppd, Rhigh, pads,
  sealring and inductors only). Ask IHP whether the PCell's built-in DRC is the reference.

Device type: accumulation-mode MOS varactor on thick (HV) gate oxide. Two gates (G1, G2) share one NWell, so it is
natively differential. Model `toxo` = 6.945 nm.

| Quantity | Value | Source |
|---|---|---|
| C at −3 / 0 / +3 V | 23 (20.5–25.5) / 35.3 (32–37.5) / 39.5 (37.5–41.5), at 15.8 GHz, 10 × (3.74 × 0.3) µm² structure | [PCM] process spec §2.2.4 |
| **Cmax/Cmin over −3…+3 V** | **1.72 typ**; corner-extreme 37.5/25.5 = 1.47 to 41.5/20.5 = 2.02 | [PCM]-derived ratio |
| Q at −3 / 0 / +3 V, 15.8 GHz | 62 (50–75) / 43 (35–50) / 43 (35–50) | [PCM] |
| Q at 2.45 GHz | ≈ 280–400 | [EST] Q ∝ 1/f for a series-R-limited varactor, scaled from 15.8 GHz. Not a source number. |
| SMACD tuning | 2 × (W = 9.74 µm, L = 0.8 µm, Nx = 7): **70 → 200 fF (2.86×) over 1.2 V V_ctrl** | [3P-SIM] `SMACD/README.md` §4.6, Fig. 6 (SG13G2, identical model) |

Unit caveat: the spec column says "fF/µm²", but the values do not reconcile with thick-oxide C_ox (≈ 4.7 fF/µm²).
They read more like total fF of the test structure. Use the **ratios**, not the absolute densities, until this is
clarified.

The two ratios are not comparable: the PCM figure is at L = 0.3 µm over ±3 V, SMACD's is at L = 0.8 µm over 1.2 V.
The longer L lowers the overlap/fringe fraction, which raises the ratio.

### 3.2 Inversion-mode PMOS varactor (the proposal's substitute)

No source gives a ratio. [EST] Hand calculation, per µm of gate width:

- C_max ≈ C_ox·L + 2·C_ov
- C_min ≈ (C_ox ∥ C_dep)·L + 2·C_ov

Inputs: C_ox = 14.1 fF/µm², C_ov = 0.35 fF/µm per side ([PCM] CMILLERP), and C_dep ≈ 2.0 fF/µm² at
N ≈ 4.6·10¹⁷ cm⁻³. The doping comes from the moscap_p PSP `nsubo`, assumed representative.

Result: **≈ 2.7× at L = 0.13 µm, ≈ 4.8× at L = 0.5 µm**. That is the full quasi-static swing. The ratio usable
within the V_ctrl window, under large-signal tank swing, is lower. Simulate the PSP model before relying on it.

**Recommendation:** use `sg13_hv_svaricap`, the SMACD device. It is characterised (PCM), has a PCell and LVS, and
keeps the VCO port device-for-device. That retires the "varactor replaced by MOS-cap" row of the proposal's reuse
map.

## 4. Inductor Q on TopMetal1

### 4.1 Metal stack facts

| | SG13G2 (SMACD spiral) | SG13CMOS5L |
|---|---|---|
| Spiral metal | TopMetal2: 3.0 µm, R□ = 11 mΩ (7.5–14.5) [PCM], σ = 3.03·10⁷ S/m | TopMetal1: 2.0 µm, R□ = 18 mΩ (15–21) [PCM], σ = 2.78·10⁷ S/m |
| Underpass | TopMetal1 2.0 µm via TopVia2 | Metal4 0.49 µm, R□ = 88 mΩ (73–103) [PCM], via TopVia1, or stack M2–M4 |
| Spiral bottom above Si (z) | 11.23 µm | **5.40 µm** [EST: sum of §3.6 thicknesses: ILD0 0.64 + M1 0.42 + 3 × (0.54 + 0.49) + 0.85] |
| Substrate | EPI 20 Ω·cm (3.75 µm) on 50 Ω·cm bulk | same: EPI 20 Ω·cm on 50 Ω·cm, ρ_bulk 37.5–62.5 Ω·cm [PCM] |
| TM1 width rules | — | min 1.64 / 1.64 µm. Slits are needed above 30 µm width, **except inside IND** (Slt.e2). Density 25–70 %. [DOC] |
| Characterised inductor | `inductor2/3` PCells | **none**. Only the custom-inductor LVS method (IND layer + LA/LB pins), §6.6 [DOC] |

Sources: process spec §3.1 and §3.6 for both PDKs; the ITF stacks
(`PDK/ihp-sg13cmos5l/libs.tech/parasitics/itf/sg13cmos5l_typ.itf`,
`PDK/ihp-sg13g2/libs.tech/parasitics/itf/sg13g2_typ.itf`); and `SMACD/em/stackup/sg13g2_stackup.xml`.

At 2.45 GHz the skin depth is ≈ 1.85 µm (TM2) and ≈ 1.93 µm (TM1). The AC sheet resistance (symmetric slab) is
therefore 11.4 vs 18.1 mΩ, so **TM1 has 1.59× the conductor loss for the same geometry** [EST, closed-form].

### 4.2 Anchor: the SMACD spiral

The spiral: 3-turn symmetric octagon, R_out = 218 µm, W = 30 µm, S = 14 µm, spiral on TM2 with the underpass on TM1.
It gives **L_diff = 4.000 nH and Q_diff = 16.80 at 2.45 GHz**, peak Q ≈ 18.9 near 3.8 GHz, SRF ≈ 10 GHz [3P-SIM].

There is a provenance conflict, quoted as found:

- The paper (`SMACD/paper_submission/SMACD_2026_paper_5699.pdf`, the copy in the repo; arXiv 2607.08852 not
  fetched separately) says the geometry was optimised with **OpenEMS** FDTD.
- The repo's `SMACD/em/README.md` says the taped-out model came from **Ansys HFSS** (archived in `archive/hfss/`).
  It also says *"The `em` stage has not been executed in this repository … OpenEMS is not installed here"*. The
  open-source pipeline is validated only against the HFSS S-parameters.

Either way, 16.8 is a simulation, not a measurement.

### 4.3 Q estimate for the same spiral on TopMetal1 [EST]

Method: split the SG13G2 series-equivalent loss, R = ωL/Q = 61.6/16.8 = 3.67 Ω, into a conductor fraction α and a
substrate/dielectric fraction (1 − α). Then scale each part:

> 1/Q_5L = (1/16.8) · [ α · k_m + (1 − α) · k_s ]

- k_m = 1.59 (TM1/TM2 AC sheet resistance, §4.1).
- k_s = substrate-loss multiplier. The spiral-to-silicon oxide shrinks 11.23 → 5.40 µm, so C_ox rises 2.08×.
  The loss scales somewhere between linearly and quadratically with that C, partly screened by the series
  Si capacitance. **Assumed k_s = 1.5–2.5.**
- α is **assumed 0.4–0.7**. The HFSS width sweep (`SMACD/archive/hfss/.../width_plots/Width_variations.csv`) shows
  Q flat at 15.4–16.7 for W = 15–30 µm, which hints at roughly balanced losses near the optimum. But that sweep is
  not at constant L (L runs 6.7 → 4.7 nH), so it cannot pin α.

| α \ k_s | 1.0 (no substrate penalty) | 1.5 | 2.0 | 2.5 |
|---|---|---|---|---|
| 0.4 | 13.6 | 10.9 | 9.2 | 7.9 |
| 0.55 | 12.7 | 10.9 | 9.5 | 8.4 |
| 0.7 | 11.9 | 10.8 | 9.8 | 9.0 |

Re-optimising (R_out, W, S) with balanced losses scales Q roughly as 16.8/√(k_m·k_s), which gives the same
9.4–10.9 for k_s = 1.5–2. So re-optimisation mainly recovers the M4 underpass penalty, not the stack penalty.

The M4 underpass adds a few squares at 88 mΩ instead of 18 mΩ, roughly +0.2–0.4 Ω, or −5…−8 % on Q. Stacking
M2–M4 under the crossing (≈ 29 mΩ□) or widening the crossing recovers most of it.

**Estimate: Q ≈ 9–11 at 2.45 GHz. Plausible span 8–13.** The proposal's 10–13 is reachable only at its lower end,
or at the top if substrate loss does not grow (k_s ≈ 1). A patterned ground shield could push k_s toward 1, at the
cost of more C and a lower SRF. Not evaluated.

What this does to phase noise: Q 16.8 → 10 costs about 20·log10(16.8/10) ≈ 4.5 dB in the Leeson tank term, at
equal swing and power. That is above the proposal's 3–4 dB budget. Q 9 costs ≈ 5.4 dB [EST].

### 4.4 What porting the openEMS flow actually needs

- `SMACD/em/` contains: GDS reader, openEMS builder, de-embed, L/Q extraction, vector-fit-to-SPICE. Its config is
  fixed to `gds/blocks/4nH_INDUCTOR.gds` and the stack XML is SG13G2.
- It has **no parametric spiral generator, no Wheeler initialisation and no optimiser**. Those live only in the
  archived HFSS project (`archive/hfss/HFSS_Parametric_Model/Feb_01st.aedt`). The proposal's reuse-map row
  ("Parametric spiral + openEMS scripts (FDTD, Wheeler-formula init, sweep/optimize …)", path `openems/`) therefore
  overstates what exists. The directory is `em/`, not `openems/`, and the generator and optimiser must be written.
- The CMOS5L PDK ships no openEMS stackup. Build one from the ITF and process spec:

| Layer | z range (µm) |
|---|---|
| Activ | 0–0.40 |
| M1 | 1.04–1.46 |
| M2 | 2.00–2.49 |
| M3 | 3.03–3.52 |
| M4 | 4.06–4.55 |
| TopVia1 | 4.55–5.40 |
| TM1 | 5.40–7.40 |
| oxide | to 8.90 |
| SiN | 8.90–9.30 |

  ε_r = 4.1 oxide and 6.6 nitride, with the same EPI/bulk as SG13G2 [EST: derived from
  `sg13cmos5l_typ.itf` and spec §3.6, mirroring the SG13G2 XML convention].

## 5. Proposal mismatches (`macros/pll_top/doc/chipalooza_pll_proposal.md`)

| Proposal says | Finding |
|---|---|
| "Varactor: no varicap model in the PDK — use a MOS-cap varactor (inversion-mode PMOS…)" | **Wrong.** `sg13_hv_svaricap` is shipped with PCM data, a PCell, LVS and the same model as SG13G2. It is the SMACD device, so the port can keep it. |
| "MOM (`cap_mfringe`)", loop-filter area "budgeted accordingly" | The device is now `cap_cmomf` (plus `cap_cmomi`). The repo VACASK `cap_mfringe` uses the stale 2.32 fF/µm², 1.8× too optimistic. Budget with 1.09–1.29 fF/µm². |
| Q ≈ 10–13 on TM1, "~3–4 dB phase-noise margin" | Estimate is Q ≈ 9–11, which costs ≈ 4.5–5.4 dB. The −98 dBc/Hz typ target (paper −100.8) loses most of its margin; −92 max still looks reachable [EST]. |
| "SMACD'26 repo `openems/`" with Wheeler init and sweep/optimize | The directory is `em/`. It is analysis-only on a fixed GDS. Its openEMS stage was never run. The parametric model is HFSS. |
| Q ≈ 16.8 "on SG13G2", openEMS-verified | 16.8 is simulated. The paper says OpenEMS, the repo says HFSS. Not silicon. |
| "Area … paper: 0.62 mm²" | The paper says 660 × 526.5 µm = **0.347 mm²**. 0.608 mm² is the repo's current GDS bounding box (`SMACD/README.md` lines 648–651). |
| Reuse of SMACD VCO/loop "as the starting point" | SMACD runs everything from **one 1.2 V supply** (LV devices, `VDD=1.2`), tunes only **2.4–2.48 GHz with no cap bank**, uses a **MIM** loop filter and a MIM decap array (40 × 20 × 20 µm). None of those carry over unchanged. |
| 3.3 V analog rail, ±10 % rail test | 3.3 V is the HV *maximum* at 27 °C (L ≥ 0.6/0.5 µm). +10 % = 3.63 V exceeds it. Relevant to #7. |

## 6. Open unknowns

1. **Actual TM1 inductor Q.** It needs an openEMS run on a CMOS5L stack, with the generator and optimiser written
   first. Ideally add a silicon test structure.
2. **HV rating above 27 °C and at 3.6 V.** The spec gives "3.3 V (Maximum) at 27 °C" only. The relation to the IO
   3.6 V fast corner is unstated.
3. **Thin-oxide gate leakage** of the MOS cap. Simulate with PSP before using it as the CP integrating cap.
4. **svaricap absolute C density.** The "fF/µm²" units in the PCM table look inconsistent. Ratios are fine.
   There are no CMOS5L varicap device layout rules in the rule PDF.
5. **MOM spread.** Neither `cap_cmomi` nor `cap_cmomf` has corners or mismatch, and neither is validated on CMOS5L
   silicon. `cap_cmomf` has no RF loss model.
6. **TopVia1 resistance** and **M4–TM1 area cap** are "tbd" in the CMOS5L spec (§3.4, §3.7). The ITF uses
   2.2 Ω/via for TopVia1.
7. The **inversion-mode PMOS ratio** is a hand estimate only. That matters only if the svaricap is rejected.

## 7. Impact on other tickets

- **#5 (output plan):** carry Q ≈ 9–11 and an svaricap ratio of about 1.7–2.9 into the band plan. A 2.2–2.6 GHz
  span needs C_max/C_min ≈ 1.40 at the tank, so the 3-bit bank does most of it. Phase-noise target: −98 dBc/Hz at
  1 MHz is at risk. Consider −95 typ / −92 max until EM data exists.
- **#7 (supply domains):** both 1.2 V and 1.5 V LV rails are characterised. 3.3 V HV needs L ≥ 0.6/0.5 µm and
  is a 27 °C maximum, so prefer a regulated VCO/CP rail at or below the LV limit (1.65 V) on LV devices, or HV
  devices with derated headroom. The svaricap is a thick-oxide device, so it should tolerate a wider V_ctrl than LV devices.
  That is an inference [EST] from its PCM bias range of ±3 V; no rating is published.
- **#8 (loop budget):** size MOM area at **1.09–1.29 nF/mm²**, not 2.32. A ~56 pF C1 costs ≈ 0.044–0.051 mm² in
  MOM, or ≈ 0.012 mm² as an HV MOS cap. K_VCO follows from the svaricap: SMACD got ≈ 106–120 MHz/V
  with 2 × Nx = 7, L = 0.8 µm.
