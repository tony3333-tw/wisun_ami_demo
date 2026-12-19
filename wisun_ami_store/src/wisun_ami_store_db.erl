%%% wisun_ami_store's Mnesia side: the tables, wisun_ami's MQTT messages
%%% turned into rows, and reading them back (for the shell and the
%%% .yaws pages). In the style of wisun_mesh_demo's wisun_store_db.
-module(wisun_ami_store_db).

-include("wisun_ami_store.hrl").

-export([init/1,
         handle/3,
         nodes/0,
         rx/1,
         rx_count/0,
         status/0,
         clear/0]).

-define(TABLES, [ami_node, ami_rx, ami_status]).

%%====================================================================
%% Tables
%%====================================================================

%% disc_copies: the live runs, on a named node (rebar3 shell --sname
%% wisun_ami_store); the schema and tables are made the first time and
%% reused after that.
%% ram_copies: the tests; nothing is written to disk.
init(disc_copies) ->
    ok = disc_schema(mnesia:system_info(is_running)),
    start_tables(disc_copies);
init(ram_copies) ->
    start_tables(ram_copies).

disc_schema(no) ->
    case mnesia:create_schema([node()]) of
        ok ->
            ok;
        {error, {_, {already_exists, _}}} ->
            ok
    end;
disc_schema(_Running) ->
    ok.

start_tables(Storage) ->
    ok = mnesia:start(),
    [ok = create_table(T, Storage) || T <- ?TABLES],
    ok = mnesia:wait_for_tables(?TABLES, 10000).

create_table(Table, Storage) ->
    Opts = [{attributes, fields(Table)},
            {type, type(Table)},
            {Storage, [node()]}],
    case mnesia:create_table(Table, Opts) of
        {atomic, ok} ->
            ok;
        {aborted, {already_exists, Table}} ->
            ok
    end.

fields(ami_node) ->
    record_info(fields, ami_node);
fields(ami_rx) ->
    record_info(fields, ami_rx);
fields(ami_status) ->
    record_info(fields, ami_status).

%% ami_rx is kept in time order, so its first key is the oldest
type(ami_rx) ->
    ordered_set;
type(_) ->
    set.

%%====================================================================
%% MQTT message -> rows
%%====================================================================

%% ok: rows were written; ignore: not a topic we keep (an empty retained
%% payload, another prefix); {error, _}: bad JSON or a missing field
handle(_Topic, <<>>, _Opts) ->
    ignore;
handle(Topic, Payload, #store_opts{prefix = Prefix} = Opts) ->
    route(topic(Prefix, Topic), Payload, Opts).

%% <prefix>/rx/..., <prefix>/status, or other
topic(Prefix, Topic) ->
    Len = byte_size(Prefix),
    case Topic of
        <<Prefix:Len/binary, "/rx/", _/binary>> ->
            rx;
        <<Prefix:Len/binary, "/status">> ->
            status;
        _ ->
            other
    end.

route(other, _Payload, _Opts) ->
    ignore;
route(Kind, Payload, Opts) ->
    case decode(Payload) of
        {ok, Json} ->
            write(Kind, Json, Opts);
        {error, _} = Error ->
            Error
    end.

decode(Payload) ->
    try json:decode(Payload) of
        Json when is_map(Json) ->
            {ok, Json};
        _ ->
            {error, not_an_object}
    catch
        error:_ ->
            {error, bad_json}
    end.

%% JSON is a map only here: it becomes records straight away
write(rx, #{<<"from">> := From} = J, #store_opts{max_rx = Max}) ->
    Now = erlang:system_time(second),
    ok = mnesia:dirty_write(#ami_rx{key = new_key(),
                                    from = From,
                                    seq = field(<<"seq">>, J),
                                    energy_wh = field(<<"energy_wh">>, J),
                                    volt_dv = field(<<"volt_dv">>, J),
                                    current_ma = field(<<"current_ma">>, J),
                                    at = Now}),
    ok = write_node(From, J, Now),
    trim(mnesia:table_info(ami_rx, size) - Max);
write(status, #{<<"online">> := Online}, _Opts) ->
    mnesia:dirty_write(#ami_status{online = Online,
                                   at = erlang:system_time(second)});
write(rx, _J, _Opts) ->
    {error, no_from};
write(status, _J, _Opts) ->
    {error, no_online}.

%% the meter's latest reading; first_seen stays from its first one
write_node(From, J, Now) ->
    FirstSeen = case mnesia:dirty_read(ami_node, From) of
                    [#ami_node{first_seen = First}] ->
                        First;
                    [] ->
                        Now
                end,
    mnesia:dirty_write(#ami_node{id = From,
                                 seq = field(<<"seq">>, J),
                                 energy_wh = field(<<"energy_wh">>, J),
                                 volt_dv = field(<<"volt_dv">>, J),
                                 current_ma = field(<<"current_ma">>, J),
                                 first_seen = FirstSeen,
                                 last_heard = Now}).

%% a JSON field; missing and null are both undefined
field(Key, Json) ->
    case maps:get(Key, Json, null) of
        null ->
            undefined;
        Value ->
            Value
    end.

%% time order, and two messages in the same microsecond never collide
new_key() ->
    {erlang:system_time(microsecond),
     erlang:unique_integer([monotonic, positive])}.

%% delete the N oldest readings
trim(N) when N =< 0 ->
    ok;
trim(N) ->
    ok = mnesia:dirty_delete(ami_rx, mnesia:dirty_first(ami_rx)),
    trim(N - 1).

%%====================================================================
%% Reading
%%====================================================================

%% all meters, in address order
nodes() ->
    lists:keysort(#ami_node.id,
                  mnesia:dirty_match_object(#ami_node{_ = '_'})).

%% the N newest readings, newest first
rx(N) ->
    newest(mnesia:dirty_last(ami_rx), N).

newest('$end_of_table', _N) ->
    [];
newest(_Key, 0) ->
    [];
newest(Key, N) ->
    mnesia:dirty_read(ami_rx, Key)
        ++ newest(mnesia:dirty_prev(ami_rx, Key), N - 1).

rx_count() ->
    mnesia:table_info(ami_rx, size).

status() ->
    case mnesia:dirty_read(ami_status, ami) of
        [Status] ->
            Status;
        [] ->
            undefined
    end.

%% empty all three tables (tests)
clear() ->
    [{atomic, ok} = mnesia:clear_table(T) || T <- ?TABLES],
    ok.
