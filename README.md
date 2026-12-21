# wisun_ami_demo

Host side for the Amiccom A9146M4 Wi-SUN border router (AMI demo),
in Erlang, on the same track as wisun_mesh_demo.
The Wi-SUN stack stays on the Amiccom BR; this repo is host side only.

## How it works

Phase I (Win11 WSL2, fake nodes, no radio):

    wisun_ami_fake                 wisun_ami (Erlang node)                   mosquitto
    -----------------              ------------------------------------      -----------
    fd00::11:7889 --+
    fd00::12:7889 --+-- UDP -->  wisun_ami_udp     -->  wisun_ami_decode
    fd00::13:7889 --+  [fd00::1]:7890  (receiver)        (11-byte payload
                                                          -> #reading{})
                                                                |
                                                                v
                                                         wisun_ami_mqtt  --> ami/rx/<addr>  (JSON)
                                                                         --> ami/status     (retained)

Phase II (RPi4, real nodes): the fake nodes are replaced by
Amiccom nodes -> BR -> SLIP -> tunslip6 -> tun0; the rest is unchanged.

Store and web (P4, P5): wisun_ami_store subscribes to ami/# and keeps
readings in Mnesia; a Yaws page ({ehtml, ...} + htmx) shows them.

## Pieces

| Module           | Job |
|---|---|
| wisun_ami_fake   | 3 fake nodes, one reading every 5 s, from [fd00::1x]:7889 |
| wisun_ami_udp    | gen_server, receives on [fd00::1]:7890 (port from SDK examples/udp) |
| wisun_ami_decode | payload v1 -> #reading{} (provisional format, eunit tested) |
| wisun_ami_mqtt   | gen_server, emqtt; publishes readings, last will on ami/status |

Payload v1 (provisional, big-endian, 11 bytes):

    <<Version:8, Seq:16, EnergyWh:32, VoltDv:16, CurrentMa:16>>

MQTT message on ami/rx/<addr>:

    {"from":"fd00::11","seq":0,"energy_wh":30287,"volt_dv":2191,"current_ma":2603}

ami/status (retained): {"online":true}, or {"online":false} (also the last will).

## Workflow

Edit and commit on Win11 (Git Bash + GitHub Desktop); git pull and run in
WSL2 (Phase I) or on the RPi4 (Phase II).

## Run (Phase I)

    # once after each WSL2 restart (see STATUS.md)
    sudo ip -6 addr add fd00::1/128 dev lo
    sudo ip -6 addr add fd00::11/128 dev lo
    sudo ip -6 addr add fd00::12/128 dev lo
    sudo ip -6 addr add fd00::13/128 dev lo

    # in every new terminal: must print []
    echo "[$REBAR_BASE_DIR]"

    # terminal 1: watch MQTT
    mosquitto_sub -h localhost -t 'ami/#' -v

    # terminal 2: run
    cd wisun_ami
    rebar3 shell
    1> wisun_ami_fake:start().
    2> wisun_ami_fake:stop().

    # terminal 3: store + web page, then open http://localhost:18100/
    cd wisun_ami_store
    rebar3 shell --sname wisun_ami_store

    # tests
    rebar3 eunit

See STATUS.md (where we are), ROADMAP.md (plan), CHANGELOG.md (releases).
