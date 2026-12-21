%%% The web page: Yaws 2.2.0 embedded in wisun_ami_store's node,
%%% serving priv/www on port 18100 (wisun_mesh_demo uses 18000). The
%%% .yaws pages read Mnesia here, through wisun_ami_store_db, and build
%%% their HTML with wisun_ami_web_html. Started by wisun_ami_store_app.
%%%
%%% Yaws is not a rebar3 dependency: it is the user's own build (tag
%%% yaws-2.2.0, built with rebar3, pc plugin v1.15.0), found through its
%%% ebin folder:
%%%   default  ~/ddyw/yw27343/_build/default/lib/yaws/ebin
%%%   or       {wisun_ami_store, [{yaws_ebin, Path}]} in config/sys.config
-module(wisun_ami_web).

-export([start/0,
         start/1,
         stop/0,
         yaws_ebin/0]).

-define(PORT, 18100).

start() ->
    start(#{}).

%% Opts: #{port => 18100, yaws_ebin => Path}
-spec start(map()) -> {ok, pos_integer()} | {error, term()}.
start(Opts) ->
    Ebin = maps:get(yaws_ebin, Opts, yaws_ebin()),
    Port = maps:get(port, Opts, application:get_env(wisun_ami_store, web_port, ?PORT)),
    case load_yaws(Ebin) of
        ok ->
            start_yaws(Port);
        {error, _} = Error ->
            Error
    end.

-spec stop() -> ok | {error, term()}.
stop() ->
    application:stop(yaws).

%% where Yaws's compiled code is looked for
-spec yaws_ebin() -> file:filename().
yaws_ebin() ->
    application:get_env(wisun_ami_store,
                        yaws_ebin,
                        filename:join([os:getenv("HOME"),
                                       "ddyw", "yw27343",
                                       "_build", "default", "lib", "yaws", "ebin"])).

%%====================================================================
%% Internal
%%====================================================================

load_yaws(Ebin) ->
    case code:which(yaws) of
        non_existing ->
            case filelib:is_regular(filename:join(Ebin, "yaws.beam")) of
                true ->
                    true = code:add_patha(Ebin),
                    ok;
                false ->
                    {error, {no_yaws, Ebin}}
            end;
        _Loaded ->
            ok
    end.

start_yaws(Port) ->
    Docroot = filename:join(code:priv_dir(wisun_ami_store), "www"),
    LogDir = filename:absname("yaws_logs"),
    ok = filelib:ensure_dir(filename:join(LogDir, "x")),
    SL = [{port, Port},
          {listen, {0, 0, 0, 0}},
          {servername, "wisun_ami_store"}],
    GL = [{id, "wisun_ami_web"},
          {logdir, LogDir}],
    try yaws:start_embedded(Docroot, SL, GL, "wisun_ami_web") of
        ok ->
            {ok, Port}
    catch
        Class:Reason ->
            {error, {Class, Reason}}
    end.
