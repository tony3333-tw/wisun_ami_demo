%%% The wisun_ami_store web page as Yaws ehtml terms, in the style of
%%% wisun_mesh_demo's wisun_web_html. The .yaws pages read Mnesia and
%%% return {ehtml, wisun_ami_web_html:...}; everything here is plain
%%% Erlang terms, so it is tested without Yaws.
%%%
%%% Yaws 2.2.0 does not escape text in ehtml, so every value that comes
%%% from the meters goes through text/1. Times are Unix seconds.
%%% htmx is a local copy (priv/www/js), not a CDN.
-module(wisun_ami_web_html).

-include("wisun_ami_store.hrl").

-export([page/0,
         status/2,
         meters/2,
         rx/2,
         ago/2,
         volt/1,
         escape/1]).

-define(HTMX, "/js/htmx.min.js").
-define(STALE_S, 30).          % a meter silent this long is shown grey

%%====================================================================
%% The page
%%====================================================================

%% index.yaws: the frame; the parts are fetched by htmx every 5 s
page() ->
    {html, [],
     [{head, [],
       [{meta, [{charset, "utf-8"}]},
        {title, [], "wisun_ami"},
        {script, [{src, ?HTMX}], []},
        {style, [], css()}]},
      {body, [],
       [{h1, [], "wisun_ami"},
        live("status"),
        {h2, [], "Meters"},
        live("meters"),
        {h2, [], "Latest readings"},
        live("rx")]}]}.

%% a part of the page that htmx reloads from /Name.yaws every 5 s
live(Name) ->
    {'div', [{id, Name},
             {'hx-get', "/" ++ Name ++ ".yaws"},
             {'hx-trigger', "load, every 5s"}],
     []}.

css() ->
    "body { font-family: sans-serif; margin: 1.5em; color: #222; }\n"
    "h1 { margin-bottom: 0.2em; }\n"
    "h2 { margin-top: 1.4em; font-size: 1.1em; }\n"
    "table { border-collapse: collapse; }\n"
    "th, td { border-bottom: 1px solid #ddd; padding: 0.3em 0.8em; text-align: left; }\n"
    "th { background: #f4f4f4; }\n"
    "td.num { text-align: right; font-family: monospace; }\n"
    "tr.stale td { color: #999; }\n"
    ".status.online { color: #1a7f37; }\n"
    ".status.offline { color: #b42318; }\n"
    ".empty, .status.unknown { color: #777; }\n".

%%====================================================================
%% The parts
%%====================================================================

%% status.yaws
status(undefined, _Now) ->
    {p, [{class, "status unknown"}], "wisun_ami: no status yet"};
status(#ami_status{online = true, at = At}, Now) ->
    {p, [{class, "status online"}], ["wisun_ami: online (since ", ago(At, Now), ")"]};
status(#ami_status{at = At}, Now) ->
    {p, [{class, "status offline"}], ["wisun_ami: offline (since ", ago(At, Now), ")"]}.

%% meters.yaws: one row per meter (its latest reading), in the order given
meters([], _Now) ->
    empty("No meters yet.");
meters(Nodes, Now) ->
    {table, [{class, "meters"}],
     [header(["Meter", "Seq", "Energy (Wh)", "Voltage (V)", "Current (mA)",
              "First seen", "Last heard"])
      | [meter_row(N, Now) || N <- Nodes]]}.

meter_row(#ami_node{id = Id,
                    seq = Seq,
                    energy_wh = EnergyWh,
                    volt_dv = VoltDv,
                    current_ma = CurrentMa,
                    first_seen = First,
                    last_heard = Last},
          Now) ->
    {tr, [{class, freshness(Last, Now)}],
     [{td, [], text(Id)},
      num_td(num(Seq)),
      num_td(num(EnergyWh)),
      num_td(volt(VoltDv)),
      num_td(num(CurrentMa)),
      {td, [], ago(First, Now)},
      {td, [], ago(Last, Now)}]}.

%% rx.yaws: one row per reading, in the order given (newest first)
rx([], _Now) ->
    empty("No readings yet.");
rx(Rows, Now) ->
    {table, [{class, "rx"}],
     [header(["When", "Meter", "Seq", "Energy (Wh)", "Voltage (V)", "Current (mA)"])
      | [rx_row(R, Now) || R <- Rows]]}.

rx_row(#ami_rx{from = From,
               seq = Seq,
               energy_wh = EnergyWh,
               volt_dv = VoltDv,
               current_ma = CurrentMa,
               at = At},
       Now) ->
    {tr, [],
     [{td, [], ago(At, Now)},
      {td, [], text(From)},
      num_td(num(Seq)),
      num_td(num(EnergyWh)),
      num_td(volt(VoltDv)),
      num_td(num(CurrentMa))]}.

%%====================================================================
%% Small helpers
%%====================================================================

%% Then, seen from Now: "5 s ago", "3 min ago", "2 h ago", "4 d ago"
ago(undefined, _Now) ->
    "-";
ago(Then, Now) ->
    ago(max(Now - Then, 0)).

ago(S) when S < 60 ->
    integer_to_list(S) ++ " s ago";
ago(S) when S < 3600 ->
    integer_to_list(S div 60) ++ " min ago";
ago(S) when S < 86400 ->
    integer_to_list(S div 3600) ++ " h ago";
ago(S) ->
    integer_to_list(S div 86400) ++ " d ago".

%% volts x 10 as volts: 2191 -> "219.1"
volt(VoltDv) when is_integer(VoltDv), VoltDv >= 0 ->
    lists:flatten(io_lib:format("~B.~B", [VoltDv div 10, VoltDv rem 10]));
volt(_) ->
    "-".

num(N) when is_integer(N) ->
    integer_to_list(N);
num(_) ->
    "-".

num_td(Text) ->
    {td, [{class, "num"}], Text}.

%% fresh: heard within ?STALE_S seconds; stale: silent longer, or never
freshness(undefined, _Now) ->
    "stale";
freshness(Last, Now) when Now - Last =< ?STALE_S ->
    "fresh";
freshness(_Last, _Now) ->
    "stale".

%% &, <, >, " and ' as HTML entities
escape(Bin) ->
    << <<(entity(C))/binary>> || <<C>> <= Bin >>.

entity($&) ->
    <<"&amp;">>;
entity($<) ->
    <<"&lt;">>;
entity($>) ->
    <<"&gt;">>;
entity($") ->
    <<"&quot;">>;
entity($') ->
    <<"&#39;">>;
entity(C) ->
    <<C>>.

%% a value from the meters, escaped; undefined as "-"
text(undefined) ->
    "-";
text(Bin) when is_binary(Bin) ->
    escape(Bin);
text(Chars) ->
    escape(iolist_to_binary(Chars)).

header(Titles) ->
    {tr, [], [{th, [], T} || T <- Titles]}.

empty(Text) ->
    {p, [{class, "empty"}], Text}.
