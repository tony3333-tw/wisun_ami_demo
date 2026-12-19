%% One reading from one node (provisional payload v1).
-record(reading, {node,          % IPv6 address tuple
                  seq,           % 0..65535
                  energy_wh,     % Wh
                  volt_dv,       % volts x 10
                  current_ma}).  % mA
