# ------------------------------------------------------------------------------
# Ascon Core Timing Constraints (ascon_constraints.xdc)
# ------------------------------------------------------------------------------

# Define the primary clock (100 MHz / 10.0 ns period)
create_clock -period 10.000 -name clk -waveform {0.000 5.000} [get_ports clk]

# (Optional but recommended for clean synthesis) 
# Set infinite false paths for asynchronous reset if synthesized directly
# set_false_path -from [get_ports rst]