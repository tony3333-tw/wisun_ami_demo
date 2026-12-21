%%% wisun_ami_store's application: the supervisor (store), then the web
%%% page. If the web cannot start (e.g. Yaws not found), the store keeps
%%% running and a warning is logged.
-module(wisun_ami_store_app).

-behaviour(application).

-export([start/2,
         stop/1]).

start(_StartType, _StartArgs) ->
    case wisun_ami_store_sup:start_link() of
        {ok, Pid} ->
            web(wisun_ami_web:start()),
            {ok, Pid};
        Error ->
            Error
    end.

%% Yaws is left running here: stopping another application from inside
%% this one's stop/1 would block the application controller.
stop(_State) ->
    ok.

web({ok, Port}) ->
    logger:notice("wisun_ami_web: http://localhost:~p/", [Port]);
web({error, Reason}) ->
    logger:warning("wisun_ami_web: not started ~p", [Reason]).
