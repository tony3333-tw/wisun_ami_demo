-module(wisun_ami_decode_tests).

-include_lib("eunit/include/eunit.hrl").
-include("wisun_ami.hrl").

-define(NODE11, {16#fd00, 0, 0, 0, 0, 0, 0, 16#11}).

%% Real packet captured from fake node fd00::11 (Seq 0).
real_packet_test() ->
    Packet = <<1, 0,0, 0,0,118,79, 8,143, 10,43>>,
    ?assertEqual({ok, #reading{node = ?NODE11,
                               seq = 0,
                               energy_wh = 30287,
                               volt_dv = 2191,
                               current_ma = 2603}},
                 wisun_ami_decode:decode(?NODE11, Packet)).

bad_version_test() ->
    Packet = <<2, 0,0, 0,0,118,79, 8,143, 10,43>>,
    ?assertEqual({error, {bad_version, 2}},
                 wisun_ami_decode:decode(?NODE11, Packet)).

bad_length_test() ->
    ?assertEqual({error, {bad_length, 3}},
                 wisun_ami_decode:decode(?NODE11, <<1, 0, 0>>)).

empty_test() ->
    ?assertEqual({error, {bad_length, 0}},
                 wisun_ami_decode:decode(?NODE11, <<>>)).
