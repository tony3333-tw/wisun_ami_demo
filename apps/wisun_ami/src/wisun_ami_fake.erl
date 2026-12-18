-module(wisun_ami_fake).

%% Fake Wi-SUN AMI nodes for Phase I (WSL2, no radio).
%%
%% Each fake node sends one reading every Interval ms
%%   from [fd00::1x]:7889  to  [fd00::1]:7890
%% (ports follow the Amiccom SDK examples/udp/udp.c).
%%
%% Provisional payload, big-endian, 11 bytes:
%%   <<Version:8, Seq:16, EnergyWh:32, VoltDv:16, CurrentMa:16>>
%%   VoltDv = volts x 10, CurrentMa = milliamps

-export([start/0,
         start/1,
         stop/0]).

-define(SRC_PORT, 7889).
-define(DST_PORT, 7890).
-define(DST_ADDR, {16#fd00, 0, 0, 0, 0, 0, 0, 1}).
-define(VERSION, 1).

fake_nodes() ->
    [{16#fd00, 0, 0, 0, 0, 0, 0, 16#11},
     {16#fd00, 0, 0, 0, 0, 0, 0, 16#12},
     {16#fd00, 0, 0, 0, 0, 0, 0, 16#13}].

start() ->
    start(5000).

start(Interval) ->
    Pids = [spawn(fun() -> node_init(Addr, Interval) end)
            || Addr <- fake_nodes()],
    register(?MODULE, spawn(fun() -> keeper(Pids) end)),
    ok.

stop() ->
    ?MODULE ! stop,
    ok.

keeper(Pids) ->
    receive
        stop ->
            [Pid ! stop || Pid <- Pids],
            ok
    end.

node_init(Addr, Interval) ->
    {ok, Socket} = gen_udp:open(?SRC_PORT,
                                [binary,
                                 inet6,
                                 {ip, Addr}]),
    EnergyWh = rand:uniform(100000),
    node_loop(Socket, Interval, 0, EnergyWh).

node_loop(Socket, Interval, Seq, EnergyWh) ->
    ok = gen_udp:send(Socket, ?DST_ADDR, ?DST_PORT, reading(Seq, EnergyWh)),
    receive
        stop ->
            gen_udp:close(Socket)
    after Interval ->
            node_loop(Socket,
                      Interval,
                      (Seq + 1) band 16#FFFF,
                      EnergyWh + rand:uniform(20))
    end.

reading(Seq, EnergyWh) ->
    VoltDv = 2150 + rand:uniform(100),
    CurrentMa = rand:uniform(5000),
    <<?VERSION:8,
      Seq:16,
      EnergyWh:32,
      VoltDv:16,
      CurrentMa:16>>.
