# LinHT RFIC

An open-source radio IC for the LinHT handheld, built on IHP SG13CMOS5L. The PLL is taped out first, through Chipalooza #6.

## Language

### Silicon deliverables

**Chipalooza PLL**:
The standalone fractional-N PLL that the team submits to Chipalooza #6 on SG13CMOS5L, with its own pins and configuration shift register. It is a silicon prototype of the LinHT synthesizer, not the synthesizer itself.
_Avoid_: PLL (unqualified, when the distinction matters), α test chip

**LinHT synthesizer**:
The frequency synthesizer inside the final LinHT transceiver: octave VCO, LO divider chain, and control through the transceiver's SPI register bank.
_Avoid_: PLL (unqualified, when the distinction matters), Chipalooza PLL

**α test chip**:
The first staged tapeout in `doc/design_plan.md`: the LinHT synthesizer plus the digital core in the final padframe. It is a different chip from the Chipalooza PLL.
_Avoid_: Chipalooza tapeout

**Macro**:
A block that the chip top level assembles, with its own directory under `macros/` and its own `final/` handoff.

**Submodule**:
A cell inside a macro (for example the VCO or PFD inside the Chipalooza PLL). It has no `final/` handoff of its own.
_Avoid_: Macro, block (when the distinction matters)
