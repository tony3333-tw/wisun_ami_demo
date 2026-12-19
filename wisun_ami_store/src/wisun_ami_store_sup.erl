-module(wisun_ami_store_sup).

-behaviour(supervisor).

-export([start_link/0]).

-export([init/1]).

start_link() ->
    supervisor:start_link({local, ?MODULE}, ?MODULE, []).

init([]) ->
    Store = {wisun_ami_store,
             {wisun_ami_store, start_link, [#{}]},
             permanent,
             5000,
             worker,
             [wisun_ami_store]},
    {ok, {{one_for_one, 5, 10},
          [Store]}}.
