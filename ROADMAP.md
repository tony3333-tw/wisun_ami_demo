# wisun_ami_demo — Roadmap

## Phase I: Win11 WSL2, fake nodes
| Version | Phase | Goal | Status |
|---|---|---|---|
| v0.0.1 | P0 | Repo setup: symlink, .gitattributes, STATUS.md, .tool-versions, rebar3 skeleton | done |
| v0.0.2 | P1 | Fake node sender: fd00::11-13:7889 -> fd00::1:7890 | done |
| v0.0.3 | P2 | wisun_ami: UDP receiver (gen_udp inet6) | done |
| v0.0.4 | P3 | wisun_ami_decode + MQTT publish ami/rx/<addr> | done |
| v0.0.5 | P4 | wisun_ami_store: MQTT ami/# -> Mnesia, keep last 15000 rx | done |
| v0.0.6 | P5 | Yaws page ({ehtml, ...} + local htmx) in store node, port 18100 | done |
| v0.1.0 | P6 | OTP releases (daemons) + handoff notes; Phase I complete | todo |

## Phase II: RPi4, real Amiccom nodes
| Version | Phase | Goal | Status |
|---|---|---|---|
| v0.2.0 | P7 | BR + tunslip6 on RPi4; real payloads stored and shown | todo |

## Later / ideas
- Phase III (pilot): VPS with mosquitto TLS + ACL; gateway bridges ami/# -> siteN/ami/#; store per site (prefix siteN/ami); own private repo, e.g. wisun_ami_vps
- Class use: 5 groups on one VPS, prefixes group1..group5/ami, one store node per group
- Interface spec in README (payload v1 + MQTT topics/JSON) so a Python (paho-mqtt) gateway can replace wisun_ami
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

### Development workflow (from v0.0.4 on)

Win11 writes, WSL2 (later the RPi4) only runs. Same steps for every change.

```mermaid
flowchart LR
    subgraph W["Win11 clone: Git Bash + GitHub Desktop"]
        E["edit files<br/>(Git Bash)"] --> C["commit + push<br/>(GitHub Desktop)"]
    end
    C --> G[("GitHub<br/>tony3333-tw/wisun_ami_demo")]
    G --> P
    subgraph L["WSL2 clone, later RPi4"]
        P["git pull"] --> R["rebar3 compile / eunit / shell"]
    end
    R -.->|"only when deps change:<br/>copy rebar.lock back to Win11"| E
```

Tags: create in GitHub Desktop on the top row of History (reopen Desktop
first if it looks out of date), then Push origin.

### Data flow (Phase I)

Two Erlang nodes that talk only through the broker.

```mermaid
flowchart LR
    F["wisun_ami_fake<br/>fd00::11-13 port 7889"] -->|"UDP"| U
    subgraph A["node 1: wisun_ami (rebar3 shell)"]
        U["wisun_ami_udp<br/>fd00::1 port 7890"] --> D["wisun_ami_decode<br/>reading record"]
        D --> M["wisun_ami_mqtt"]
    end
    M -->|"ami/rx/addr<br/>ami/status"| B[("mosquitto")]
    B -->|"ami/#"| S
    subgraph N["node 2: wisun_ami_store (--sname wisun_ami_store)"]
        S["wisun_ami_store"] --> DB[("wisun_ami_store_db<br/>Mnesia")]
    end
    DB --> Y["wisun_ami_web: Yaws page<br/>port 18100, in node 2"]
```

In Phase II only the left box changes: Amiccom nodes -> BR -> SLIP ->
tunslip6 -> tun0 instead of wisun_ami_fake.

### P5: the web page

Yaws runs embedded in node 2; the browser loads the frame once, then htmx
(a local copy in priv/www/js) reloads each part every 5 s.

```mermaid
flowchart LR
    W["Browser<br/>http://localhost:18100/"] -->|"once"| I["index.yaws<br/>page frame + local htmx"]
    W -->|"htmx every 5 s"| P["status.yaws<br/>meters.yaws<br/>rx.yaws"]
    subgraph N["node 2: wisun_ami_store@ada"]
        I --> H["wisun_ami_web_html<br/>ehtml, escaped text"]
        P --> H
        P --> DB[("wisun_ami_store_db<br/>Mnesia")]
        Y["wisun_ami_web<br/>embedded Yaws 2.2.0, port 18100"] -.->|"serves priv/www"| I
    end
```
