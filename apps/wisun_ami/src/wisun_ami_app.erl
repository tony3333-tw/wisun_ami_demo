%%%-------------------------------------------------------------------
%% @doc wisun_ami public API
%% @end
%%%-------------------------------------------------------------------

-module(wisun_ami_app).

-behaviour(application).

-export([start/2, stop/1]).

start(_StartType, _StartArgs) ->
    wisun_ami_sup:start_link().

stop(_State) ->
    ok.

%% internal functions
