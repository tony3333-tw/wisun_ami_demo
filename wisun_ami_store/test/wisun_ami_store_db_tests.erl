-module(wisun_ami_store_db_tests).

-include_lib("eunit/include/eunit.hrl").
-include("wisun_ami_store.hrl").

-define(OPTS, #store_opts{storage = ram_copies}).

db_test_() ->
    {setup,
     fun() -> ok = wisun_ami_store_db:init(ram_copies) end,
     fun(_) -> mnesia:stop() end,
     [fun rx_writes_rx_and_node/0,
      fun node_keeps_latest/0,
      fun status_online_offline/0,
      fun ignored_and_errors/0,
      fun trim_keeps_newest/0]}.

%% the JSON wisun_ami_mqtt publishes on ami/rx/<addr>
reading(From, Seq, EnergyWh) ->
    iolist_to_binary(json:encode(#{from => From,
                                   seq => Seq,
                                   energy_wh => EnergyWh,
                                   volt_dv => 2191,
                                   current_ma => 2603})).

rx_writes_rx_and_node() ->
    ok = wisun_ami_store_db:clear(),
    ok = wisun_ami_store_db:handle(<<"ami/rx/fd00::11">>,
                                   reading(<<"fd00::11">>, 0, 30287),
                                   ?OPTS),
    ?assertEqual(1, wisun_ami_store_db:rx_count()),
    ?assertMatch([#ami_rx{from = <<"fd00::11">>,
                          seq = 0,
                          energy_wh = 30287,
                          volt_dv = 2191,
                          current_ma = 2603}],
                 wisun_ami_store_db:rx(10)),
    ?assertMatch([#ami_node{id = <<"fd00::11">>,
                            seq = 0,
                            energy_wh = 30287}],
                 wisun_ami_store_db:nodes()).

node_keeps_latest() ->
    ok = wisun_ami_store_db:clear(),
    Topic = <<"ami/rx/fd00::11">>,
    ok = wisun_ami_store_db:handle(Topic, reading(<<"fd00::11">>, 0, 30287), ?OPTS),
    ok = wisun_ami_store_db:handle(Topic, reading(<<"fd00::11">>, 1, 30300), ?OPTS),
    ?assertEqual(2, wisun_ami_store_db:rx_count()),
    [#ami_node{seq = Seq,
               energy_wh = EnergyWh,
               first_seen = First,
               last_heard = Last}] = wisun_ami_store_db:nodes(),
    ?assertEqual({1, 30300}, {Seq, EnergyWh}),
    ?assert(First =< Last).

status_online_offline() ->
    ok = wisun_ami_store_db:clear(),
    ok = wisun_ami_store_db:handle(<<"ami/status">>, <<"{\"online\":true}">>, ?OPTS),
    ?assertMatch(#ami_status{online = true}, wisun_ami_store_db:status()),
    ok = wisun_ami_store_db:handle(<<"ami/status">>, <<"{\"online\":false}">>, ?OPTS),
    ?assertMatch(#ami_status{online = false}, wisun_ami_store_db:status()).

ignored_and_errors() ->
    ok = wisun_ami_store_db:clear(),
    ?assertEqual(ignore,
                 wisun_ami_store_db:handle(<<"wisun/rx/fd00::11">>,
                                           reading(<<"fd00::11">>, 0, 1),
                                           ?OPTS)),
    ?assertEqual(ignore,
                 wisun_ami_store_db:handle(<<"ami/rx/fd00::11">>, <<>>, ?OPTS)),
    ?assertEqual({error, bad_json},
                 wisun_ami_store_db:handle(<<"ami/rx/fd00::11">>, <<"{">>, ?OPTS)),
    ?assertEqual({error, no_from},
                 wisun_ami_store_db:handle(<<"ami/rx/fd00::11">>, <<"{}">>, ?OPTS)),
    ?assertEqual(0, wisun_ami_store_db:rx_count()).

trim_keeps_newest() ->
    ok = wisun_ami_store_db:clear(),
    Opts = #store_opts{storage = ram_copies, max_rx = 2},
    Topic = <<"ami/rx/fd00::11">>,
    [ok = wisun_ami_store_db:handle(Topic, reading(<<"fd00::11">>, S, 100 + S), Opts)
     || S <- [0, 1, 2]],
    ?assertEqual(2, wisun_ami_store_db:rx_count()),
    ?assertMatch([#ami_rx{seq = 2}, #ami_rx{seq = 1}],
                 wisun_ami_store_db:rx(10)).
