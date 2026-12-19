# wisun_ami_demo — Roadmap

## Phase I: Win11 WSL2, fake nodes
| Version | Phase | Goal | Status |
|---|---|---|---|
| v0.0.1 | P0 | Repo setup: symlink, .gitattributes, STATUS.md, .tool-versions, rebar3 skeleton | done |
| v0.0.2 | P1 | Fake node sender: fd00::11-13:7889 -> fd00::1:7890 | done |
| v0.0.3 | P2 | wisun_ami: UDP receiver (gen_udp inet6) | done |
| v0.0.4 | P3 | wisun_ami_decode + MQTT publish ami/rx/<addr> | done |
| v0.0.5 | P4 | wisun_ami_store: MQTT -> Mnesia, keep last 15000 rx | todo |
| v0.0.6 | P5 | Yaws page ({ehtml, ...}) in store node, port 18100 | todo |
| v0.1.0 | P6 | OTP releases (daemons) + handoff notes; Phase I complete | todo |

## Phase II: RPi4, real Amiccom nodes
| Version | Phase | Goal | Status |
|---|---|---|---|
| v0.2.0 | P7 | BR + tunslip6 on RPi4; real payloads stored and shown | todo |

## Later / ideas
- Script to add the fd00:: test addresses on lo after a WSL2 restart
- Node online/offline status on the web page
- Downlink to nodes (SDK udp.c server port 7890, e.g. LED control)
- CSV export of readings

## Design notes

### P4: wisun_ami_store_db, what happens to each MQTT message

```mermaid
flowchart TD
    A["MQTT message arrives<br/>(from wisun_ami_store, subscribed to ami/#)"] --> B{"Which topic?"}
    B -->|"ami/rx/addr"| C["Write ami_rx row<br/>history, time key"]
    C --> D["Update ami_node<br/>latest reading per meter"]
    D --> E["Trim ami_rx<br/>keep newest 15000"]
    B -->|"ami/status"| F["Write ami_status<br/>online + time"]
    B -->|"other topic or empty payload"| G["ignore"]
    B -.->|"bad JSON or missing field"| H["nothing written<br/>warning logged"]
    R[/"Read side, for the P5 Yaws page:<br/>nodes(), rx(N), rx_count(), status()"/]
```
