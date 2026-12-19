%%% wisun_ami_store's Mnesia records; .yaws pages include this file too.

%% one row per meter: its latest reading, from ami/rx/<addr>
-record(ami_node, {id,            % <<"fd00::11">>
                   seq,
                   energy_wh,
                   volt_dv,       % volts x 10
                   current_ma,
                   first_seen,    % Unix seconds
                   last_heard}).  % Unix seconds

%% one row per reading, from ami/rx/<addr>; the oldest are deleted
%% beyond max_rx rows (15 000) in total
-record(ami_rx, {key,             % {Microseconds, Unique}: time order
                 from,            % <<"fd00::11">>
                 seq,
                 energy_wh,
                 volt_dv,
                 current_ma,
                 at}).            % Unix seconds, when stored

%% ami/status
-record(ami_status, {key = ami,
                     online,      % true | false
                     at}).        % Unix seconds, when stored

%% wisun_ami_store's settings, made once from the map given to
%% wisun_ami_store:start_link/1; the defaults are the live setup's
-record(store_opts, {host = "localhost",
                     port = 1883,
                     prefix = <<"ami">>,
                     clientid = <<"wisun_ami_store">>,
                     username,                 % undefined: no login
                     password,
                     max_rx = 15000,           % readings kept in ami_rx
                     storage = disc_copies}).  % or ram_copies (tests)
