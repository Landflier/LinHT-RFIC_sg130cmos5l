## Agent skills

### Issue tracker

GitHub Issues on the fork `Landflier/LinHT-RFIC_sg130cmos5l` (not upstream `M17-Project`), via `gh`. See `docs/agents/issue-tracker.md`.

### Triage labels

Default five-role vocabulary (`needs-triage`, `needs-info`, `ready-for-agent`, `ready-for-human`, `wontfix`). See `docs/agents/triage-labels.md`.

### Domain docs

Single-context: `GLOSSARY.md` + `docs/adr/` at the repo root. See `docs/agents/domain.md`.

### Project skills

Tool and flow skills live in `.claude/skills/<name>/SKILL.md`. Agents other than Claude Code read them as plain Markdown.

- `osic-container`: run any EDA tool or `make` target inside IIC-OSIC-TOOLS (headless, `docker exec`).
- `xschem-sim`: batch-simulate an Xschem testbench with VACASK, write control blocks, read raw files.
- `gmid-sizing`: size a cell with gm/ID and the shared SG13CMOS5L lookup tables.
- `cace-characterization`: PVT and Monte Carlo characterization with CACE on VACASK (`make sim-cace`).
- `layout-verify`: dual-engine DRC/LVS, PEX (Magic/KPEX) with VACASK netlists, post-layout simulation.
- `analog-macro-flow`: the ordered path of an analog macro from `make init-macro` to `final/`, with each step's exit criterion and skill.
- `digital-macro-flow`: the ordered path of a digital macro from `make init-macro` through lint, cocotb RTL and gate-level sims and LibreLane to `final/`, plus its Verilog-A model for VACASK.

Skills teach how to drive the tools and the flow. Design facts (specs, budgets, decisions) live in `GLOSSARY.md`, `docs/adr/` and the macro docs.

**Keep the Gotchas current.** When a tool fails, a command in a skill turns out wrong, or you find a workaround, add a dated one-line entry to that skill's `## Gotchas` section (newest first, linking the issue or PR) in the same PR as the work. Fix the skill's steps too when the entry shows they are wrong.
