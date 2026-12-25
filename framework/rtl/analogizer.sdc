# Clock domain crossings of the Analogizer framework: quasi-static settings and first
# synchronizer stages. Paths between clk and clk_vo (when different) go through
# the double line buffer (two-clock M10K) and through analogizer_sync.
set_false_path -to [get_registers {*|analogizer_sync:*|stage_1[*]}]
set_false_path -from [get_registers {*|analogizer_config:*|cfg[*]}]
set_false_path -to [get_registers {*|analogizer_synch:*|stage_1[*]}]
