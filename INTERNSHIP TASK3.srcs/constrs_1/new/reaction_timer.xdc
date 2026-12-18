## -----------------------------------------------------------------------------
## EDGE Artix 7 FPGA Kit Constraints for Reaction-Time Measurement Game
## -----------------------------------------------------------------------------

# Clock signal (50 MHz onboard oscillator)
set_property -dict { PACKAGE_PIN N11 IOSTANDARD LVCMOS33 } [get_ports { clk }];
create_clock -add -name sys_clk_pin -period 20.00 -waveform {0 10} [get_ports { clk }];

# Push Buttons (Active-High with internal PULLDOWN)
set_property -dict { PACKAGE_PIN K13 IOSTANDARD LVCMOS33 PULLDOWN true } [get_ports { btn_start }]; # pb[0] - Button-top
set_property -dict { PACKAGE_PIN L14 IOSTANDARD LVCMOS33 PULLDOWN true } [get_ports { btn_react }]; # pb[1] - Button-bottom
set_property -dict { PACKAGE_PIN M14 IOSTANDARD LVCMOS33 PULLDOWN true } [get_ports { rst }];       # pb[4] - Button-center

# Status LEDs
set_property -dict { PACKAGE_PIN T9  IOSTANDARD LVCMOS33 } [get_ports { led_stimulus }];    # led[15] (MSB) - React Signal
set_property -dict { PACKAGE_PIN T10 IOSTANDARD LVCMOS33 } [get_ports { led_false_start }]; # led[14] - False Start Warning

# 14-Bit Reaction Time Output in Milliseconds (led[0] LSB to led[13])
set_property -dict { PACKAGE_PIN J3  IOSTANDARD LVCMOS33 } [get_ports { reaction_time_ms[0] }];  # led[0]
set_property -dict { PACKAGE_PIN H3  IOSTANDARD LVCMOS33 } [get_ports { reaction_time_ms[1] }];  # led[1]
set_property -dict { PACKAGE_PIN J1  IOSTANDARD LVCMOS33 } [get_ports { reaction_time_ms[2] }];  # led[2]
set_property -dict { PACKAGE_PIN K1  IOSTANDARD LVCMOS33 } [get_ports { reaction_time_ms[3] }];  # led[3]
set_property -dict { PACKAGE_PIN L3  IOSTANDARD LVCMOS33 } [get_ports { reaction_time_ms[4] }];  # led[4]
set_property -dict { PACKAGE_PIN L2  IOSTANDARD LVCMOS33 } [get_ports { reaction_time_ms[5] }];  # led[5]
set_property -dict { PACKAGE_PIN K3  IOSTANDARD LVCMOS33 } [get_ports { reaction_time_ms[6] }];  # led[6]
set_property -dict { PACKAGE_PIN K2  IOSTANDARD LVCMOS33 } [get_ports { reaction_time_ms[7] }];  # led[7]
set_property -dict { PACKAGE_PIN K5  IOSTANDARD LVCMOS33 } [get_ports { reaction_time_ms[8] }];  # led[8]
set_property -dict { PACKAGE_PIN P6  IOSTANDARD LVCMOS33 } [get_ports { reaction_time_ms[9] }];  # led[9]
set_property -dict { PACKAGE_PIN R7  IOSTANDARD LVCMOS33 } [get_ports { reaction_time_ms[10] }]; # led[10]
set_property -dict { PACKAGE_PIN R6  IOSTANDARD LVCMOS33 } [get_ports { reaction_time_ms[11] }]; # led[11]
set_property -dict { PACKAGE_PIN T5  IOSTANDARD LVCMOS33 } [get_ports { reaction_time_ms[12] }]; # led[12]
set_property -dict { PACKAGE_PIN R5  IOSTANDARD LVCMOS33 } [get_ports { reaction_time_ms[13] }]; # led[13]