-module(wisun_ami_mqtt).

%% MQTT connector (emqtt), in the style of wisun_mesh's wisun_mqtt.
%%
%%   reading from wisun_ami_udp -> <prefix>/rx/<addr>   JSON
%%   <prefix>/status (retained): {"online": true}, or {"online": false}
%%       from the broker (last will) when wisun_ami_mqtt goes away
%%
%% This step: pure helpers only (tested in wisun_ami_mqtt_tests).

-include("wisun_ami.hrl").

-export([rx_topic/2,
         reading_json/1]).

%% <prefix>/rx/<addr>
rx_topic(Prefix, Addr) ->
    <<Prefix/binary, "/rx/", (addr_text(Addr))/binary>>.

%% {"from":..., "seq":..., "energy_wh":..., "volt_dv":..., "current_ma":...}
reading_json(#reading{node = Node,
                      seq = Seq,
                      energy_wh = EnergyWh,
                      volt_dv = VoltDv,
                      current_ma = CurrentMa}) ->
    json(#{from => addr_text(Node),
           seq => Seq,
           energy_wh => EnergyWh,
           volt_dv => VoltDv,
           current_ma => CurrentMa}).

addr_text(Addr) ->
    list_to_binary(inet:ntoa(Addr)).

json(Term) ->
    iolist_to_binary(json:encode(Term)).
