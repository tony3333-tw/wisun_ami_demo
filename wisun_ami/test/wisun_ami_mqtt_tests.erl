-module(wisun_ami_mqtt_tests).

-include_lib("eunit/include/eunit.hrl").
-include("wisun_ami.hrl").

-define(NODE11, {16#fd00, 0, 0, 0, 0, 0, 0, 16#11}).

rx_topic_test() ->
    ?assertEqual(<<"ami/rx/fd00::11">>,
                 wisun_ami_mqtt:rx_topic(<<"ami">>, ?NODE11)).

%% Same real reading as in wisun_ami_decode_tests.
reading_json_test() ->
    Reading = #reading{node = ?NODE11,
                       seq = 0,
                       energy_wh = 30287,
                       volt_dv = 2191,
                       current_ma = 2603},
    Json = wisun_ami_mqtt:reading_json(Reading),
    ?assertEqual(#{<<"from">> => <<"fd00::11">>,
                   <<"seq">> => 0,
                   <<"energy_wh">> => 30287,
                   <<"volt_dv">> => 2191,
                   <<"current_ma">> => 2603},
                 json:decode(Json)).
