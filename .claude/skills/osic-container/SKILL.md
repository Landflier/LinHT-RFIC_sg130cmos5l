---
name: osic-container
description: Run any EDA tool or make target of this repo inside the IIC-OSIC-TOOLS container (xschem, ngspice, VACASK, KLayout, Magic, netgen, CACE, LibreLane, openEMS, cocotb, Verilator). Use before the first tool command of a session, and when a tool is "not found" on the host.
---

# Run tools in the IIC-OSIC-TOOLS container

The host has no EDA tools. Every tool and every `make` target of this repo runs inside the `hpretl/iic-osic-tools` container, tag **2026.11 or later**, headless, through `docker exec`. The GUI is never used.

## Steps

1. **Container up.** Check for the agent container:

   ```sh
   docker ps -a --filter name=iic-osic-tools_agent_uid_$(id -u) --format '{{.Image}} {{.Status}}'
   ```

   - `Up` on tag 2026.11+: go to step 2.
   - `Exited` on 2026.11+: `docker start iic-osic-tools_agent_uid_$(id -u)`.
   - Older tag: `docker rm -f` the agent container (never the human's `_xserver_`/`_shell_` ones), then create it as below.
   - Absent: create it. `DESIGNS` is the host folder that holds this repo (the IIC-OSIC-TOOLS default is `$HOME/eda/designs`):

     ```sh
     docker run -d --name iic-osic-tools_agent_uid_$(id -u) --user $(id -u):$(id -g) \
       -v "$DESIGNS":/foss/designs:rw hpretl/iic-osic-tools:2026.11 -s sleep infinity
     ```

   Done when the status line shows `Up` and a 2026.11+ tag.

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

- 2026-12-13: `reuse lint` in a git worktree after `make regression` exited 1, listing gitignored outputs (`flow/final/`, `flow/librelane/runs/`) as unlicensed. Lint an export of the commit instead: `git archive HEAD | tar -x -C <dir>` on the host, then `reuse lint` in `<dir>` (exit 0). (#24)
- 2026-12-13: `pip install` into a venv under `bash -lc` skips packages the login `PYTHONPATH` already provides, so the tool fails outside the login shell (`reuse`: `No module named 'click'`). Install with `env -u PYTHONPATH <venv>/bin/pip install ...`. (#24)
- 2026-12-13: root `make regression` in a worktree stopped at `init-submodules` (`fatal: not a git repository: /home/.../.git/worktrees/...`, exit 2), the git-in-worktree failure below. The regression no longer runs it; the `init-submodules` comment in the `regression` target of the root `Makefile` says why. (#23)
- 2026-12-13: `git` inside the container fails in a git worktree (`fatal: not a git repository: /home/...`), because the worktree's `.git` file holds a host path. Run `git` on the host. (Found working on #15.)
- 2026-12-02: `bash -c` (non-login) leaves `xschem`, `ngspice`, `vacask`, `klayout`, `magic` off `PATH`. Use `bash -lc`. (Found writing this skill.)
