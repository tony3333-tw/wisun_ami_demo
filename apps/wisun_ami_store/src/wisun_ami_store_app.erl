%%%-------------------------------------------------------------------
%% @doc wisun_ami_store public API
%% @end
%%%-------------------------------------------------------------------

-module(wisun_ami_store_app).

-behaviour(application).

-export([start/2, stop/1]).

start(_StartType, _StartArgs) ->
    wisun_ami_store_sup:start_link().

stop(_State) ->
    ok.

%% internal functions
