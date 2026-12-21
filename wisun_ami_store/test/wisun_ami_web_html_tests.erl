-module(wisun_ami_web_html_tests).

-include_lib("eunit/include/eunit.hrl").
-include("wisun_ami_store.hrl").

escape_test() ->
    ?assertEqual(<<"&lt;a&amp;b&gt;">>, wisun_ami_web_html:escape(<<"<a&b>">>)).

ago_test() ->
    ?assertEqual("5 s ago", wisun_ami_web_html:ago(100, 105)),
    ?assertEqual("2 h ago", wisun_ami_web_html:ago(0, 7200)),
    ?assertEqual("-", wisun_ami_web_html:ago(undefined, 105)).

volt_test() ->
    ?assertEqual("219.1", wisun_ami_web_html:volt(2191)),
    ?assertEqual("-", wisun_ami_web_html:volt(undefined)).

status_unknown_test() ->
    ?assertMatch({p, [{class, "status unknown"}], _},
                 wisun_ami_web_html:status(undefined, 0)).

status_online_test() ->
    ?assertEqual({p, [{class, "status online"}],
                  ["wisun_ami: online (since ", "5 s ago", ")"]},
                 wisun_ami_web_html:status(#ami_status{online = true, at = 100}, 105)).

meters_empty_test() ->
    ?assertMatch({p, [{class, "empty"}], _},
                 wisun_ami_web_html:meters([], 0)).

%% heard 10 s ago: fresh; heard 110 s ago: stale (grey)
meters_fresh_stale_test() ->
    Fresh = #ami_node{id = <<"fd00::11">>, seq = 3, energy_wh = 30287,
                      volt_dv = 2191, current_ma = 2603,
                      first_seen = 0, last_heard = 100},
    Stale = Fresh#ami_node{id = <<"fd00::12">>, last_heard = 0},
    ?assertMatch({table, [{class, "meters"}],
                  [_Header,
                   {tr, [{class, "fresh"}], _},
                   {tr, [{class, "stale"}], _}]},
                 wisun_ami_web_html:meters([Fresh, Stale], 110)).

%% htmx comes from the local copy, not a CDN
page_uses_local_htmx_test() ->
    {html, [], [{head, [], Head}, _Body]} = wisun_ami_web_html:page(),
    ?assert(lists:member({script, [{src, "/js/htmx.min.js"}], []}, Head)).
