-module(wisun_ami_decode).

%% Decode a node packet (provisional payload v1, 11 bytes, big-endian):
%%   <<Version:8, Seq:16, EnergyWh:32, VoltDv:16, CurrentMa:16>>
%% Only this module changes when Amiccom gives the real format.

-include("wisun_ami.hrl").

-export([decode/2]).

decode(Addr, <<1:8,
               Seq:16,
               EnergyWh:32,
               VoltDv:16,
               CurrentMa:16>>) ->
    {ok, #reading{node = Addr,
                  seq = Seq,
                  energy_wh = EnergyWh,
                  volt_dv = VoltDv,
                  current_ma = CurrentMa}};
decode(_Addr, <<Version:8, _/binary>>) when Version =/= 1 ->
    {error, {bad_version, Version}};
decode(_Addr, Packet) ->
    {error, {bad_length, byte_size(Packet)}}.
