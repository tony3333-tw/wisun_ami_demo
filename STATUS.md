# wisun_ami_demo — STATUS

Host-side bridge for the Amiccom A9146M4 Wi-SUN border router, same track as wisun_mesh_demo:
BR (SLIP, IPv6) -> tunslip6 -> wisun_ami (Erlang UDP receiver) -> MQTT wisun/ami/... -> wisun_ami_store (Mnesia + Yaws, one node).
The Wi-SUN stack stays on the Amiccom BR; this repo is host side only.

## Stack (same as wisun_mesh_demo)
- asdf Erlang 27.3.4.3, rebar3
- Yaws 2.2.0 (~/ddyw/yw27343), pages with {ehtml, ...}
- Mnesia with records; keep last 15000 rx messages
- Bridge and store decoupled, talk only via MQTT

## Rules
- No Amiccom files in this repo (SDK, protocolstack.bin, Keil project, headers).
- Git only from GitHub Desktop; WSL2 edits and builds via the symlink.
- rebar3 _build on ext4: export REBAR_BASE_DIR=~/build/wisun_ami_demo
- Mnesia dir and Yaws logs on ext4 (~/data/wisun_ami_demo), never /mnt/c.

## Pilot plan
| Phase | Goal | Done when | Status |
|---|---|---|---|
| P0 | Repo setup (symlink, .gitattributes, STATUS.md) | pushed, tag v0.0.1 | done |
| P1 | Link check | tunslip6 up, ping6 a node, tcpdump shows node UDP port + sample payload | todo |
| P2 | wisun_ami: UDP receiver (gen_udp inet6) | raw packets logged with source addr | todo |
| P3 | Payload decoder + MQTT publish wisun/ami/<node> | eunit passes, messages seen in mosquitto_sub | todo |
| P4 | wisun_ami_store: MQTT -> Mnesia | last 15000 rx kept, survives restart | todo |
| P5 | Yaws page in store node, port 18100 | node list + latest readings in browser | todo |
| P6 | OTP releases (daemons) + handoff notes | both start as daemons, README how-to | todo |

## Open questions
- [ ] OK to keep host-side code public? (ask professor / Amiccom)
- [ ] Node payload format and UDP port (ask Amiccom or capture in P1)
- [ ] Where tunslip6 runs: BR attached to WSL2 (needs usbipd-win) or RPi4?

## Log
- 2026-12-19 P0: repo created, symlinked into WSL2, .gitattributes (LF) added.
- 2026-12-19 v0.0.1 tagged. Plan: Phase I WSL2 + fake data, Phase II RPi4 + real nodes.
