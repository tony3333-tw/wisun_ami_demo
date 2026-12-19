-module(wisun_ami_udp).

%% UDP receiver for node packets.
%% Phase I: listens on [fd00::1]:7890 (fake nodes on lo).
%% Phase II: same port on the RPi4 tun0 address.

-behaviour(gen_server).

-export([start_link/0]).

-export([init/1,
         handle_call/3,
         handle_cast/2,
         handle_info/2,
         terminate/2]).

-define(PORT, 7890).
-define(ADDR, {16#fd00, 0, 0, 0, 0, 0, 0, 1}).

-record(state, {socket}).

start_link() ->
    gen_server:start_link({local, ?MODULE}, ?MODULE, [], []).

init([]) ->
    {ok, Socket} = gen_udp:open(?PORT,
                                [binary,
                                 inet6,
                                 {ip, ?ADDR},
                                 {active, true}]),
    {ok, #state{socket = Socket}}.

handle_info({udp, Socket, Addr, Port, Packet},
            #state{socket = Socket} = State) ->
    io:format("rx ~s:~p ~p~n",
              [inet:ntoa(Addr), Port, Packet]),
    {noreply, State};
handle_info(_Other, State) ->
    {noreply, State}.

handle_call(_Request, _From, State) ->
    {reply, ok, State}.

handle_cast(_Msg, State) ->
    {noreply, State}.

terminate(_Reason, #state{socket = Socket}) ->
    gen_udp:close(Socket),
    ok.
