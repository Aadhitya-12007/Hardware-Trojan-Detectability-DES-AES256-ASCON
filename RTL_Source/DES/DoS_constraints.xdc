create_clock -period 10.000 -name sys_clk [get_ports clk]

set_operating_conditions -ambient_temp 0
create_clock -period 50.000 -name sys_clk [get_ports clk]
set_operating_conditions -ambient_temp 0
create_clock -period 50.000 -name sys_clk [get_ports clk]
set_operating_conditions -ambient_temp 0
create_clock -period 50.000 -name sys_clk [get_ports clk]
