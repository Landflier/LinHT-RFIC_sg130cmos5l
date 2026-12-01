---
name: osic-container
description: Run any EDA tool or make target of this repo inside the IIC-OSIC-TOOLS container (xschem, ngspice, VACASK, KLayout, Magic, netgen, CACE, LibreLane, openEMS, cocotb, Verilator). Use before the first tool command of a session, and when a tool is "not found" on the host.
---

# Run tools in the IIC-OSIC-TOOLS container

The host has no EDA tools. Every tool and every `make` target of this repo runs inside the `hpretl/iic-osic-tools` container, tag **2026.08 or later**, headless, through `docker exec`. The GUI is never used.

## Steps

1. **Container up.** Check for the agent container:

   ```sh
   docker ps -a --filter name=iic-osic-tools_agent_uid_$(id -u) --format '{{.Image}} {{.Status}}'
   ```

   - `Up` on tag 2026.08+: go to step 2.
   - `Exited`: `docker start iic-osic-tools_agent_uid_$(id -u)`.
   - Absent: create it. `DESIGNS` is the host folder that holds this repo (the IIC-OSIC-TOOLS default is `$HOME/eda/designs`):

     ```sh
     docker run -d --name iic-osic-tools_agent_uid_$(id -u) --user $(id -u):$(id -g) \
       -v "$DESIGNS":/foss/designs:rw hpretl/iic-osic-tools:2026.08 -s sleep infinity
     ```

   Done when the status line shows `Up` and a 2026.08+ tag.

2. **Run the command** in a login shell, from the directory the Makefile lives in:

   ```sh
   docker exec iic-osic-tools_agent_uid_$(id -u) bash -lc \
     'cd /foss/designs/LinHT-RFIC_sg130cmos5l/<dir> && <command>' 2>&1 | grep -v '^\[INFO\]'
   ```

   The host path `$DESIGNS/LinHT-RFIC_sg130cmos5l` is `/foss/designs/LinHT-RFIC_sg130cmos5l` in the container. Files written on either side appear on the other.

3. **Long runs** (a transient over ~1 minute, CACE, LibreLane, openEMS): redirect output to a log in the container and run the host command in the background, then read the log tail.

   ```sh
   docker exec iic-osic-tools_agent_uid_$(id -u) bash -lc \
     'cd /foss/designs/LinHT-RFIC_sg130cmos5l/<dir> && <command> > /tmp/<name>.log 2>&1; echo EXIT=$?'
   ```

   Done when you have the exit status and the log's last lines.

4. **Clean tree.** Run `git status --short` on the host. Outputs that are generated but not gitignored (for example `macros/<m>/netlist/pex/`) stay out of commits unless the task is to deliver them.

## Reference

- **PDK:** every Makefile and `xschemrc` in this repo pins `ihp-sg13cmos5l`. The container's own default (`PDK=ihp-sg13g2`) is overridden, so leave `PDK` unset. `/foss/pdks/ihp-sg13cmos5l` holds the PDK.
- **User:** run as your host uid/gid (`--user $(id -u):$(id -g)`), so files in the repo stay owned by you. The upstream `start_shell.sh` defaults to root.
- **Other containers:** `iic-osic-tools_xserver_uid_*` and `iic-osic-tools_shell_uid_*` belong to the human's interactive sessions. Use only the `_agent_` container.

## Gotchas

<!-- Dated one-liners, newest first. Add one in the same PR whenever a tool fails or a workaround is found. Link the issue or PR. -->

- 2026-12-02: `bash -c` (non-login) leaves `xschem`, `ngspice`, `vacask`, `klayout`, `magic` off `PATH`. Use `bash -lc`. (Found writing this skill.)
- 2026-12-02: a `docker exec` running ~2 minutes returned exit 137 on the host while the container and the simulation were fine. Use the step-3 log pattern for anything long. (Found writing this skill.)
