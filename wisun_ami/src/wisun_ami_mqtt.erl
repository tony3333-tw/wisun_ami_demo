-module(wisun_ami_mqtt).

%% MQTT connector (emqtt), in the style of wisun_mesh's wisun_mqtt.
%%
%%   reading from wisun_ami_udp -> <prefix>/rx/<addr>   JSON
%%   <prefix>/status (retained): {"online": true}, or {"online": false}
%%       from the broker (last will) when wisun_ami_mqtt goes away

-behaviour(gen_server).

-include("wisun_ami.hrl").

-export([start_link/0,
         publish/1]).

-export([rx_topic/2,
         reading_json/1]).

-export([init/1,
         handle_call/3,
         handle_cast/2,
         handle_info/2,
         terminate/2]).

-define(RETRY_MS, 5000).
-define(HOST, "localhost").
-define(PORT, 1883).
-define(PREFIX, <<"ami">>).
-define(CLIENTID, <<"wisun_ami">>).

-record(state, {conn,      % emqtt pid, or undefined when not connected
                prefix}).

%%====================================================================
%% API
%%====================================================================

start_link() ->
    gen_server:start_link({local, ?MODULE}, ?MODULE, [], []).

publish(Reading) ->
    gen_server:cast(?MODULE, {publish, Reading}).

%%====================================================================
%% gen_server callbacks
%%====================================================================

init([]) ->
    process_flag(trap_exit, true),
    self() ! connect,
    {ok, #state{conn = undefined,
                prefix = ?PREFIX}}.

handle_call(_Request, _From, State) ->
    {reply, {error, unknown_call}, State}.

handle_cast({publish, #reading{node = Node}},
            #state{conn = undefined} = State) ->
    logger:warning("wisun_ami_mqtt: rx from ~s dropped, broker not connected",
                   [inet:ntoa(Node)]),
    {noreply, State};
handle_cast({publish, Reading},
            #state{conn = Conn, prefix = Prefix} = State) ->
    Topic = rx_topic(Prefix, Reading#reading.node),
    ok = emqtt:publish(Conn, Topic, reading_json(Reading), 0),
    {noreply, State};
handle_cast(_Msg, State) ->
    {noreply, State}.

handle_info(connect, State) ->
    {noreply, connect(State)};
handle_info({'EXIT', Conn, Reason},
            #state{conn = Conn} = State) when Conn =/= undefined ->
    logger:warning("wisun_ami_mqtt: connection exited ~p", [Reason]),
    erlang:send_after(?RETRY_MS, self(), connect),
    {noreply, State#state{conn = undefined}};
handle_info({disconnected, _Code, _Props}, State) ->
    %% emqtt exits right after this; the 'EXIT' clause reconnects
    {noreply, State};
handle_info(_Other, State) ->
    {noreply, State}.

terminate(_Reason, #state{conn = undefined}) ->
    ok;
terminate(_Reason, #state{conn = Conn, prefix = Prefix}) ->
    %% a clean goodbye: the broker does not send the last will
    _ = emqtt:publish(Conn,
                      status_topic(Prefix),
                      json(#{online => false}),
                      [{qos, 1}, {retain, true}]),
    _ = emqtt:disconnect(Conn),
    ok.

%%====================================================================
%% Pure helpers (tested in wisun_ami_mqtt_tests)
%%====================================================================

%% <prefix>/rx/<addr>
rx_topic(Prefix, Addr) ->
    <<Prefix/binary, "/rx/", (addr_text(Addr))/binary>>.

%% {"from":..., "seq":..., "energy_wh":..., "volt_dv":..., "current_ma":...}
%% (a map here only because json:encode needs one for a JSON object)
reading_json(#reading{node = Node,
                      seq = Seq,
                      energy_wh = EnergyWh,
                      volt_dv = VoltDv,
                      current_ma = CurrentMa}) ->
    json(#{from => addr_text(Node),
           seq => Seq,
           energy_wh => EnergyWh,
           volt_dv => VoltDv,
           current_ma => CurrentMa}).

%%====================================================================
%% Internal
%%====================================================================

connect(#state{prefix = Prefix} = State) ->
    Args = [{host, ?HOST},
            {port, ?PORT},
            {clientid, ?CLIENTID},
            {clean_start, true},
            {will_topic, status_topic(Prefix)},
            {will_payload, json(#{online => false})},
            {will_retain, true},
            {will_qos, 1}],
    {ok, Conn} = emqtt:start_link(Args),
    case emqtt:connect(Conn) of
        {ok, _Props} ->
            {ok, _} = emqtt:publish(Conn,
                                    status_topic(Prefix),
                                    json(#{online => true}),
                                    [{qos, 1}, {retain, true}]),
            logger:notice("wisun_ami_mqtt: connected to ~s:~p",
                          [?HOST, ?PORT]),
            State#state{conn = Conn};
        {error, Reason} ->
            logger:warning("wisun_ami_mqtt: connect failed ~p", [Reason]),
            %% its 'EXIT' (if any) is ignored: conn stays undefined
            catch emqtt:stop(Conn),
            erlang:send_after(?RETRY_MS, self(), connect),
            State
    end.

status_topic(Prefix) ->
    <<Prefix/binary, "/status">>.

addr_text(Addr) ->
    list_to_binary(inet:ntoa(Addr)).

json(Term) ->
    iolist_to_binary(json:encode(Term)).
