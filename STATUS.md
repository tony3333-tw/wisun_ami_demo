# wisun_ami_demo — STATUS

Host-side bridge for the Amiccom A9146M4 Wi-SUN border router, same track as wisun_mesh_demo:
BR (SLIP, IPv6) -> tunslip6 -> wisun_ami (Erlang UDP receiver) -> MQTT ami/rx/<addr> -> wisun_ami_store (Mnesia + Yaws, one node).
The Wi-SUN stack stays on the Amiccom BR; this repo is host side only.
Plan and versions: see ROADMAP.md. Released changes: see CHANGELOG.md.

## Current
- Version: v0.0.6 (P5 done)
- Next: P6, OTP releases (daemons) + handoff notes (interface spec, getting started)

## Stack (same as wisun_mesh_demo)
- asdf Erlang 27.3.4.3, rebar3 (see .tool-versions)
- Yaws 2.2.0 (~/ddyw/yw27343), pages with {ehtml, ...}
- Mnesia with records; keep last 15000 rx messages
- Bridge and store decoupled, talk only via MQTT

## Rules
- No Amiccom files in this repo (SDK, protocolstack.bin, Keil project, headers).
- Win11 clone (Git Bash + GitHub Desktop): edit, commit, push, tag. WSL2 clone (later RPi4): git pull, build, run, test only.
- Runtime files (_build, mnesia_data, yaws_logs) stay inside the WSL2/RPi4 clone, gitignored.
- Never set REBAR_BASE_DIR (old symlink setup). If rebar3 or Yaws paths show ~/build/, run: unset REBAR_BASE_DIR (or open a new terminal).

## Phase I test setup (WSL2, lost on restart)
    sudo ip -6 addr add fd00::1/128 dev lo     # host
    sudo ip -6 addr add fd00::11/128 dev lo    # fake node 1
    sudo ip -6 addr add fd00::12/128 dev lo    # fake node 2
    sudo ip -6 addr add fd00::13/128 dev lo    # fake node 3

## Open questions
- [ ] Real node payload format and UDP port (ask Amiccom; provisional format until then)
- [ ] Code stays public? (ask professor / Amiccom; repo is public now)

## Log
- 2026-12-19 P0: repo created, symlinked into WSL2, .gitattributes (LF) added.
- 2026-12-19 v0.0.1 tagged. Plan: Phase I WSL2 + fake data, Phase II RPi4 + real nodes.
- 2026-12-19 P1 done: fake sender verified with tcpdump; ROADMAP.md and CHANGELOG.md added.
- 2026-12-19 P2 done: wisun_ami_udp receives fake nodes, started by supervisor.
- 2026-12-19 P3 done: fake nodes -> UDP -> decoder -> MQTT ami/rx/<addr>; prefix ami/ (not wisun/) so it never mixes with wisun_mesh_demo's store; layout changed to two rebar3 projects like wisun_mesh_demo.
- 2026-12-19 Workflow: symlink replaced by a separate WSL2 clone (Win11 edits/commits, WSL2 pulls/runs); v0.0.4 tagged on ef57206.
- 2026-12-21 P4 done: wisun_ami_store stores ami/# in Mnesia (ami_rx, ami_node, ami_status) on node wisun_ami_store@ada; 57 readings survived a restart.
- 2026-12-21 P5 done: Yaws page on http://localhost:18100/ (embedded in wisun_ami_store@ada, ehtml + local htmx 1.9.12), started at app start; meters silent > 30 s shown grey.
