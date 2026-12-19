-module(wisun_ami_sup).

-behaviour(supervisor).

-export([start_link/0]).

-export([init/1]).

start_link() ->
    supervisor:start_link({local, ?MODULE}, ?MODULE, []).

init([]) ->
    Udp = {wisun_ami_udp,
           {wisun_ami_udp, start_link, []},
           permanent,
           5000,
           worker,
           [wisun_ami_udp]},
    {ok, {{one_for_one, 5, 10},
          [Udp]}}.
