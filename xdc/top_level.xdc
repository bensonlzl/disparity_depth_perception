

#alchitry 100mhz clock
set_property PACKAGE_PIN N14 [get_ports clk_100mhz]
set_property IOSTANDARD LVCMOS33 [get_ports clk_100mhz]
create_clock -add -name gclk -period 10.000 -waveform {0 4} [get_ports {clk_100mhz}]

set_max_delay -datapath_only 6 -from  [get_clocks clk_camera_cw_fast] -to [get_clocks clk_pixel_cw_hdmi]
set_max_delay -datapath_only 6 -from  [get_clocks clk_pixel_cw_hdmi] -to [get_clocks clk_camera_cw_fast]

set_property CONFIG_VOLTAGE 3.3 [current_design]
set_property CFGBVS VCCO [current_design]

#alchitry reset button
set_property PACKAGE_PIN P6 [get_ports btn]
set_property IOSTANDARD LVCMOS33 [get_ports btn]

# set_property PACKAGE_PIN E6 [get_ports dio[0]]
# set_property IOSTANDARD LVCMOS33 [get_ports dio[0]]
# set_property PACKAGE_PIN K5 [get_ports dio[1]]
# set_property IOSTANDARD LVCMOS33 [get_ports dio[1]]

#alchitry leds
set_property PACKAGE_PIN K13 [get_ports led[0]]
set_property IOSTANDARD LVCMOS33 [get_ports led[0]]
set_property PACKAGE_PIN K12 [get_ports led[1]]
set_property IOSTANDARD LVCMOS33 [get_ports led[1]]
set_property PACKAGE_PIN L14 [get_ports led[2]]
set_property IOSTANDARD LVCMOS33 [get_ports led[2]]
set_property PACKAGE_PIN L13 [get_ports led[3]]
set_property IOSTANDARD LVCMOS33 [get_ports led[3]]
set_property PACKAGE_PIN M15 [get_ports led[4]]
set_property IOSTANDARD LVCMOS33 [get_ports led[4]]
set_property PACKAGE_PIN M14 [get_ports led[5]]
set_property IOSTANDARD LVCMOS33 [get_ports led[5]]
set_property PACKAGE_PIN M12 [get_ports led[6]]
set_property IOSTANDARD LVCMOS33 [get_ports led[6]]
set_property PACKAGE_PIN P14 [get_ports led[7]]
set_property IOSTANDARD LVCMOS33 [get_ports led[7]]

# #alchitry uart pins:
# set_property PACKAGE_PIN P15 [get_ports rx]
# set_property IOSTANDARD LVCMOS33 [get_ports rx]
# set_property PACKAGE_PIN P16 [get_ports tx]
# set_property IOSTANDARD LVCMOS33 [get_ports tx]


# # FT601 USB Signals
# set_property PACKAGE_PIN N6 [get_ports usb_wakeup_n]
# set_property IOSTANDARD LVCMOS33 [get_ports usb_wakeup_n]
# set_property PACKAGE_PIN M6 [get_ports usb_rst_n]
# set_property IOSTANDARD LVCMOS33 [get_ports usb_rst_n]

# set_property PACKAGE_PIN D4 [get_ports usb_clk]
# set_property IOSTANDARD LVCMOS33 [get_ports usb_clk]


#HDMI Signals (DONE)
set_property -dict { PACKAGE_PIN F3 IOSTANDARD TMDS_33 } [ get_ports "hdmi_clk_n" ]
set_property -dict { PACKAGE_PIN F4 IOSTANDARD TMDS_33 } [ get_ports "hdmi_clk_p" ]
set_property -dict { PACKAGE_PIN D5 IOSTANDARD TMDS_33 } [ get_ports "hdmi_tx_n[0]" ]
set_property -dict { PACKAGE_PIN D6 IOSTANDARD TMDS_33 } [ get_ports "hdmi_tx_p[0]" ]
set_property -dict { PACKAGE_PIN B1 IOSTANDARD TMDS_33 } [ get_ports "hdmi_tx_n[1]" ]
set_property -dict { PACKAGE_PIN C1 IOSTANDARD TMDS_33 } [ get_ports "hdmi_tx_p[1]" ]
set_property -dict { PACKAGE_PIN A2 IOSTANDARD TMDS_33 } [ get_ports "hdmi_tx_n[2]" ]
set_property -dict { PACKAGE_PIN B2 IOSTANDARD TMDS_33 } [ get_ports "hdmi_tx_p[2]" ]


# Cameras face left

# LEFT CAMERA BOARD on BANK B (DONE)

# B3
set_property -dict {PACKAGE_PIN T8 IOSTANDARD LVCMOS33 PULLTYPE PULLUP} [get_ports "left_i2c_scl" ]
# B5 
set_property -dict {PACKAGE_PIN T7 IOSTANDARD LVCMOS33 PULLTYPE PULLUP} [get_ports "left_i2c_sda" ]
# B9 
set_property -dict {PACKAGE_PIN T5 IOSTANDARD LVCMOS33} [get_ports "left_cam_vsync" ]
# B11
set_property -dict {PACKAGE_PIN R5 IOSTANDARD LVCMOS33} [get_ports "left_cam_hsync" ]
# B15
set_property -dict {PACKAGE_PIN R7 IOSTANDARD LVCMOS33} [get_ports "left_cam_pclk" ]
# B17
set_property -dict {PACKAGE_PIN R6 IOSTANDARD LVCMOS33 DRIVE 24} [get_ports "left_cam_xclk" ]
# B21
set_property -dict {PACKAGE_PIN R8 IOSTANDARD LVCMOS33}  [ get_ports "left_camera_d[7]" ]
# B23
set_property -dict {PACKAGE_PIN P8 IOSTANDARD LVCMOS33}  [ get_ports "left_camera_d[6]" ]
# B27
set_property -dict {PACKAGE_PIN R11 IOSTANDARD LVCMOS33}  [ get_ports "left_camera_d[5]" ]
# B29 
set_property -dict {PACKAGE_PIN R10 IOSTANDARD LVCMOS33}  [ get_ports "left_camera_d[4]" ]
# B33
set_property -dict {PACKAGE_PIN K5 IOSTANDARD LVCMOS33}  [ get_ports "left_camera_d[3]" ]
# B35
set_property -dict {PACKAGE_PIN E6 IOSTANDARD LVCMOS33}  [ get_ports "left_camera_d[2]" ]
# B39
set_property -dict {PACKAGE_PIN P11 IOSTANDARD LVCMOS33}  [ get_ports "left_camera_d[1]" ]
# B41 
set_property -dict {PACKAGE_PIN P10 IOSTANDARD LVCMOS33}  [ get_ports "left_camera_d[0]" ]



# RIGHT CAMERA BOARD on BANK a (NOT DONE)

# A4
set_property -dict {PACKAGE_PIN P9 IOSTANDARD LVCMOS33 PULLTYPE PULLUP} [get_ports "right_i2c_scl" ]
# A6 
set_property -dict {PACKAGE_PIN N9 IOSTANDARD LVCMOS33 PULLTYPE PULLUP} [get_ports "right_i2c_sda" ]
# A10 
set_property -dict {PACKAGE_PIN L2 IOSTANDARD LVCMOS33} [get_ports "right_cam_vsync" ]
# A12
set_property -dict {PACKAGE_PIN L3 IOSTANDARD LVCMOS33} [get_ports "right_cam_hsync" ]
# A16
set_property -dict {PACKAGE_PIN K2 IOSTANDARD LVCMOS33} [get_ports "right_cam_pclk" ]
# A18
set_property -dict {PACKAGE_PIN K3 IOSTANDARD LVCMOS33 DRIVE 24} [get_ports "right_cam_xclk" ]
# A22
set_property -dict {PACKAGE_PIN H3 IOSTANDARD LVCMOS33}  [ get_ports "right_camera_d[7]" ]
# A24
set_property -dict {PACKAGE_PIN J3 IOSTANDARD LVCMOS33}  [ get_ports "right_camera_d[6]" ]
# A28
set_property -dict {PACKAGE_PIN H4 IOSTANDARD LVCMOS33}  [ get_ports "right_camera_d[5]" ]
# A30 
set_property -dict {PACKAGE_PIN H5 IOSTANDARD LVCMOS33}  [ get_ports "right_camera_d[4]" ]
# A34
set_property -dict {PACKAGE_PIN J4 IOSTANDARD LVCMOS33}  [ get_ports "right_camera_d[3]" ]
# A36
set_property -dict {PACKAGE_PIN J5 IOSTANDARD LVCMOS33}  [ get_ports "right_camera_d[2]" ]
# A40
set_property -dict {PACKAGE_PIN D3 IOSTANDARD LVCMOS33}  [ get_ports "right_camera_d[1]" ]
# A42 
set_property -dict {PACKAGE_PIN E3 IOSTANDARD LVCMOS33}  [ get_ports "right_camera_d[0]" ]



#LVDS Pins:

#set_property PACKAGE_PIN L4 [get_ports lvds_1_p]
#set_property IOSTANDARD LVDS_25 [get_ports lvds_1_p]
#set_property PACKAGE_PIN M4 [get_ports lvds_1_n]
#set_property IOSTANDARD LVDS_25 [get_ports lvds_1_n]

# "channel 7"
# set_property PACKAGE_PIN M2 [get_ports lvds_2_p]
# set_property IOSTANDARD LVDS_25 [get_ports lvds_2_p]
# set_property PACKAGE_PIN M1 [get_ports lvds_2_n]
# set_property IOSTANDARD LVDS_25 [get_ports lvds_2_n]

# channel 1
#set_property PACKAGE_PIN N3 [get_ports lvds_3_p]
#set_property IOSTANDARD LVDS_25 [get_ports lvds_3_p]
#set_property PACKAGE_PIN N2 [get_ports lvds_3_n]
#set_property IOSTANDARD LVDS_25 [get_ports lvds_3_n]
#
#set_property PACKAGE_PIN N1 [get_ports lvds_4_p]
#set_property IOSTANDARD LVDS_25 [get_ports lvds_4_p]
#set_property PACKAGE_PIN P1 [get_ports lvds_4_n]
#set_property IOSTANDARD LVDS_25 [get_ports lvds_4_n]
#
# channel 2
#set_property PACKAGE_PIN P4 [get_ports lvds_5_p]
#set_property IOSTANDARD LVDS_25 [get_ports lvds_5_p]
#set_property PACKAGE_PIN P3 [get_ports lvds_5_n]
#set_property IOSTANDARD LVDS_25 [get_ports lvds_5_n]
#
#set_property PACKAGE_PIN M5 [get_ports lvds_6_p]
#set_property IOSTANDARD LVDS_25 [get_ports lvds_6_p]
#set_property PACKAGE_PIN N4 [get_ports lvds_6_n]
#set_property IOSTANDARD LVDS_25 [get_ports lvds_6_n]

# "channel 8"
# set_property PACKAGE_PIN R2 [get_ports lvds_7_p]
# set_property IOSTANDARD LVDS_25 [get_ports lvds_7_p]
# set_property PACKAGE_PIN R1 [get_ports lvds_7_n]
# set_property IOSTANDARD LVDS_25 [get_ports lvds_7_n]

# frame clock
# set_property PACKAGE_PIN R3 [get_ports lvds_8_p]
# set_property IOSTANDARD LVDS_25 [get_ports lvds_8_p]
# set_property PACKAGE_PIN T2 [get_ports lvds_8_n]
# set_property IOSTANDARD LVDS_25 [get_ports lvds_8_n]

#bit clock:
# set_property PACKAGE_PIN T4 [get_ports lvds_9_p]
# set_property IOSTANDARD LVDS_25 [get_ports lvds_9_p]
# set_property PACKAGE_PIN T3 [get_ports lvds_9_n]
# set_property IOSTANDARD LVDS_25 [get_ports lvds_9_n]


# # DDR3 signals
# set_property IO_BUFFER_TYPE NONE [get_ports {ddr3_clk_n}]
# set_property IO_BUFFER_TYPE NONE [get_ports {ddr3_clk_p}]

# # PadFunction: IO_L21P_T3_DQS_15 (SCHEMATIC DDR_CK_P)
# set_property SLEW FAST [get_ports {ddr3_clk_p}]
# set_property IOSTANDARD DIFF_SSTL135 [get_ports {ddr3_clk_p}]

# # PadFunction: IO_L21N_T3_DQS_A18_15 (SCHEMATIC DDR_CLK_N)
# set_property SLEW FAST [get_ports {ddr3_clk_n}]
# set_property IOSTANDARD DIFF_SSTL135 [get_ports {ddr3_clk_n}]
# set_property PACKAGE_PIN G14 [get_ports {ddr3_clk_p}]
# set_property PACKAGE_PIN F14 [get_ports {ddr3_clk_n}]

# # PadFunction: IO_L7P_T1_AD2P_15 (SCHEMATIC DDR_DQ0)
# current_instance -quiet
# set_property SLEW FAST [get_ports {ddr3_dq[0]}]
# set_property IN_TERM UNTUNED_SPLIT_50 [get_ports {ddr3_dq[0]}]
# set_property IOSTANDARD SSTL135 [get_ports {ddr3_dq[0]}]
# set_property PACKAGE_PIN A13 [get_ports {ddr3_dq[0]}]

# # PadFunction: IO_L10N_T1_AD11N_15 (SCHEMATIC DDR_DQ1)
# set_property SLEW FAST [get_ports {ddr3_dq[1]}]
# set_property IN_TERM UNTUNED_SPLIT_50 [get_ports {ddr3_dq[1]}]
# set_property IOSTANDARD SSTL135 [get_ports {ddr3_dq[1]}]
# set_property PACKAGE_PIN B16 [get_ports {ddr3_dq[1]}]

# # PadFunction: IO_L8N_T1_AD10N_15 (SCHEMATIC DDR_DQ2)
# set_property SLEW FAST [get_ports {ddr3_dq[2]}]
# set_property IN_TERM UNTUNED_SPLIT_50 [get_ports {ddr3_dq[2]}]
# set_property IOSTANDARD SSTL135 [get_ports {ddr3_dq[2]}]
# set_property PACKAGE_PIN B14 [get_ports {ddr3_dq[2]}]

# # PadFunction: IO_L11P_T1_SRCC_15 (SCHEMATIC DDR_DQ3)
# set_property SLEW FAST [get_ports {ddr3_dq[3]}]
# set_property IN_TERM UNTUNED_SPLIT_50 [get_ports {ddr3_dq[3]}]
# set_property IOSTANDARD SSTL135 [get_ports {ddr3_dq[3]}]
# set_property PACKAGE_PIN C11 [get_ports {ddr3_dq[3]}]

# # PadFunction: IO_L12N_T1_MRCC_15 (SCHEMATIC DDR_DQ4)
# set_property SLEW FAST [get_ports {ddr3_dq[4]}]
# set_property IN_TERM UNTUNED_SPLIT_50 [get_ports {ddr3_dq[4]}]
# set_property IOSTANDARD SSTL135 [get_ports {ddr3_dq[4]}]
# set_property PACKAGE_PIN C13 [get_ports {ddr3_dq[4]}]

# # PadFunction: IO_L10P_T1_AD11P_15 (SCHEMATIC DDR_DQ5)
# set_property SLEW FAST [get_ports {ddr3_dq[5]}]
# set_property IN_TERM UNTUNED_SPLIT_50 [get_ports {ddr3_dq[5]}]
# set_property IOSTANDARD SSTL135 [get_ports {ddr3_dq[5]}]
# set_property PACKAGE_PIN C16 [get_ports {ddr3_dq[5]}]

# # PadFunction: IO_L1NN_T1_SRCC_15 (SCHEMATIC DDR_DQ6)
# set_property SLEW FAST [get_ports {ddr3_dq[6]}]
# set_property IN_TERM UNTUNED_SPLIT_50 [get_ports {ddr3_dq[6]}]
# set_property IOSTANDARD SSTL135 [get_ports {ddr3_dq[6]}]
# set_property PACKAGE_PIN C12 [get_ports {ddr3_dq[6]}]

# # PadFunction: IO_L8P_T1_AD10P_15 (SCHEMATIC DDR_DQ7)
# set_property SLEW FAST [get_ports {ddr3_dq[7]}]
# set_property IN_TERM UNTUNED_SPLIT_50 [get_ports {ddr3_dq[7]}]
# set_property IOSTANDARD SSTL135 [get_ports {ddr3_dq[7]}]
# set_property PACKAGE_PIN C14 [get_ports {ddr3_dq[7]}]

# # PadFunction: IO_L6P_T0_15 (SCHEMATIC DDR_DQ8)
# set_property SLEW FAST [get_ports {ddr3_dq[8]}]
# set_property IN_TERM UNTUNED_SPLIT_50 [get_ports {ddr3_dq[8]}]
# set_property IOSTANDARD SSTL135 [get_ports {ddr3_dq[8]}]
# set_property PACKAGE_PIN D8 [get_ports {ddr3_dq[8]}]

# # PadFunction: IO_L4N_T0_15 (SCHEMATIC DDR_DQ9)
# set_property SLEW FAST [get_ports {ddr3_dq[9]}]
# set_property IN_TERM UNTUNED_SPLIT_50 [get_ports {ddr3_dq[9]}]
# set_property IOSTANDARD SSTL135 [get_ports {ddr3_dq[9]}]
# set_property PACKAGE_PIN B11 [get_ports {ddr3_dq[9]}]

# # PadFunction: IO_L1P_T0_AD0P_15 (SCHEMATIC DDR_DQ10)
# set_property SLEW FAST [get_ports {ddr3_dq[10]}]
# set_property IN_TERM UNTUNED_SPLIT_50 [get_ports {ddr3_dq[10]}]
# set_property IOSTANDARD SSTL135 [get_ports {ddr3_dq[10]}]
# set_property PACKAGE_PIN C8 [get_ports {ddr3_dq[10]}]

# # PadFunction: IO_L4P_T0_15 (SCHEMATIC DDR_DQ11)
# set_property SLEW FAST [get_ports {ddr3_dq[11]}]
# set_property IN_TERM UNTUNED_SPLIT_50 [get_ports {ddr3_dq[11]}]
# set_property IOSTANDARD SSTL135 [get_ports {ddr3_dq[11]}]
# set_property PACKAGE_PIN B10 [get_ports {ddr3_dq[11]}]

# # PadFunction: IO_L5N_T0_AD9N_15 (SCHEMATIC DDR_DQ12)
# set_property SLEW FAST [get_ports {ddr3_dq[12]}]
# set_property IN_TERM UNTUNED_SPLIT_50 [get_ports {ddr3_dq[12]}]
# set_property IOSTANDARD SSTL135 [get_ports {ddr3_dq[12]}]
# set_property PACKAGE_PIN A12 [get_ports {ddr3_dq[12]}]

# # PadFunction: IO_L2P_T0_AD8P_15 (SCHEMATIC DDR_DQ13)
# set_property SLEW FAST [get_ports {ddr3_dq[13]}]
# set_property IN_TERM UNTUNED_SPLIT_50 [get_ports {ddr3_dq[13]}]
# set_property IOSTANDARD SSTL135 [get_ports {ddr3_dq[13]}]
# set_property PACKAGE_PIN A8 [get_ports {ddr3_dq[13]}]

# # PadFunction: IO_L5P_T0_AD9P_15 (SCHEMATIC DDR_DQ14)
# set_property SLEW FAST [get_ports {ddr3_dq[14]}]
# set_property IN_TERM UNTUNED_SPLIT_50 [get_ports {ddr3_dq[14]}]
# set_property IOSTANDARD SSTL135 [get_ports {ddr3_dq[14]}]
# set_property PACKAGE_PIN B12 [get_ports {ddr3_dq[14]}]

# # PadFunction: IO_L2N_T0_AD8N_15 (SCHEMATIC DDR_DQ15)
# set_property SLEW FAST [get_ports {ddr3_dq[15]}]
# set_property IN_TERM UNTUNED_SPLIT_50 [get_ports {ddr3_dq[15]}]
# set_property IOSTANDARD SSTL135 [get_ports {ddr3_dq[15]}]
# set_property PACKAGE_PIN A9 [get_ports {ddr3_dq[15]}]

# # PadFunction: IO_L23P_T3_FOE_B_15 (SCHEMATIC DDR_A13)
# set_property SLEW FAST [get_ports {ddr3_addr[13]}]
# set_property IOSTANDARD SSTL135 [get_ports {ddr3_addr[13]}]
# set_property PACKAGE_PIN J15 [get_ports {ddr3_addr[13]}]

# # PadFunction: IO_L16N_T2_A27_15 (SCHEMATIC DDR_A12)
# set_property SLEW FAST [get_ports {ddr3_addr[12]}]
# set_property IOSTANDARD SSTL135 [get_ports {ddr3_addr[12]}]
# set_property PACKAGE_PIN F13 [get_ports {ddr3_addr[12]}]

# # PadFunction: IO_L24P_T3_RS1_15 (SCHEMATIC DDR_A11)
# set_property SLEW FAST [get_ports {ddr3_addr[11]}]
# set_property IOSTANDARD SSTL135 [get_ports {ddr3_addr[11]}]
# set_property PACKAGE_PIN H14 [get_ports {ddr3_addr[11]}]

# # PadFunction: IO_L13P_T2_MRCC_15 (SCHEMATIC DDR_A10)
# set_property SLEW FAST [get_ports {ddr3_addr[10]}]
# set_property IOSTANDARD SSTL135 [get_ports {ddr3_addr[10]}]
# set_property PACKAGE_PIN E12 [get_ports {ddr3_addr[10]}]

# # PadFunction: IO_L20N_T3_A19N_15 (SCHEMATIC DDR_A9)
# set_property SLEW FAST [get_ports {ddr3_addr[9]}]
# set_property IOSTANDARD SSTL135 [get_ports {ddr3_addr[9]}]
# set_property PACKAGE_PIN H13 [get_ports {ddr3_addr[9]}]

# # PadFunction: IO_L23N_T3_FWE_B_15 (SCHEMATIC DDR_A8)
# set_property SLEW FAST [get_ports {ddr3_addr[8]}]
# set_property IOSTANDARD SSTL135 [get_ports {ddr3_addr[8]}]
# set_property PACKAGE_PIN J16 [get_ports {ddr3_addr[8]}]

# # PadFunction: IO_L20P_T3_A20_15 (SCHEMATIC DDR_A7)
# set_property SLEW FAST [get_ports {ddr3_addr[7]}]
# set_property IOSTANDARD SSTL135 [get_ports {ddr3_addr[7]}]
# set_property PACKAGE_PIN H12 [get_ports {ddr3_addr[7]}]

# # PadFunction: IO_L22P_T3_A17_15 (SCHEMATIC DDR_A6)
# set_property SLEW FAST [get_ports {ddr3_addr[6]}]
# set_property IOSTANDARD SSTL135 [get_ports {ddr3_addr[6]}]
# set_property PACKAGE_PIN H16 [get_ports {ddr3_addr[6]}]

# # PadFunction: IO_L19N_T3_A21_VREF_15 (SCHEMATIC DDR_A5)
# set_property SLEW FAST [get_ports {ddr3_addr[5]}]
# set_property IOSTANDARD SSTL135 [get_ports {ddr3_addr[5]}]
# set_property PACKAGE_PIN G12 [get_ports {ddr3_addr[5]}]

# # PadFunction: IO_L19P_T3_A22_15 (SCHEMATIC DDR_A4)
# set_property SLEW FAST [get_ports {ddr3_addr[4]}]
# set_property IOSTANDARD SSTL135 [get_ports {ddr3_addr[4]}]
# set_property PACKAGE_PIN H11 [get_ports {ddr3_addr[4]}]

# # PadFunction: IO_L17P_T2_A26_15 (SCHEMATIC DDR_A3)
# set_property SLEW FAST [get_ports {ddr3_addr[3]}]
# set_property IOSTANDARD SSTL135 [get_ports {ddr3_addr[3]}]
# set_property PACKAGE_PIN E16 [get_ports {ddr3_addr[3]}]

# # PadFunction: IO_L24N_T3_RS0_15 (SCHEMATIC DDR_A2)
# set_property SLEW FAST [get_ports {ddr3_addr[2]}]
# set_property IOSTANDARD SSTL135 [get_ports {ddr3_addr[2]}]
# set_property PACKAGE_PIN G15 [get_ports {ddr3_addr[2]}]

# # PadFunction: IO_L22N_T3_A16_15 (SCHEMATIC DDR_A1)
# set_property SLEW FAST [get_ports {ddr3_addr[1]}]
# set_property IOSTANDARD SSTL135 [get_ports {ddr3_addr[1]}]
# set_property PACKAGE_PIN G16 [get_ports {ddr3_addr[1]}]

# # PadFunction: IO_L16P_T2_A28_15 (SCHEMATIC DDR_A0)
# set_property SLEW FAST [get_ports {ddr3_addr[0]}]
# set_property IOSTANDARD SSTL135 [get_ports {ddr3_addr[0]}]
# set_property PACKAGE_PIN F12 [get_ports {ddr3_addr[0]}]

# # PadFunction: IO_L18N_T2_A23_15 (SCHEMATIC DDR_BA2)
# set_property SLEW FAST [get_ports {ddr3_ba[2]}]
# set_property IOSTANDARD SSTL135 [get_ports {ddr3_ba[2]}]
# set_property PACKAGE_PIN E15 [get_ports {ddr3_ba[2]}]

# # PadFunction: IO_L18P_T2_A24_15 (SCHEMATIC DDR_BA1)
# set_property SLEW FAST [get_ports {ddr3_ba[1]}]
# set_property IOSTANDARD SSTL135 [get_ports {ddr3_ba[1]}]
# set_property PACKAGE_PIN F15 [get_ports {ddr3_ba[1]}]

# # PadFunction: IO_L13N_T2_MRCC_15 (SCHEMATIC DDR_BA0)
# set_property SLEW FAST [get_ports {ddr3_ba[0]}]
# set_property IOSTANDARD SSTL135 [get_ports {ddr3_ba[0]}]
# set_property PACKAGE_PIN E13 [get_ports {ddr3_ba[0]}]

# # PadFunction: IO_L14N_T2_SRCC_15 (SCHEMATIC DDR_RAS_B
# set_property SLEW FAST [get_ports ddr3_ras_n]
# set_property IOSTANDARD SSTL135 [get_ports ddr3_ras_n]
# set_property PACKAGE_PIN D11 [get_ports ddr3_ras_n]

# # PadFunction: IO_L15P_T2_DQS_15 (SCHEMATIC DDR_CAS_B)
# set_property SLEW FAST [get_ports ddr3_cas_n]
# set_property IOSTANDARD SSTL135 [get_ports ddr3_cas_n]
# set_property PACKAGE_PIN D14 [get_ports ddr3_cas_n]

# # PadFunction: IO_L14P_T2_SRCC_15 (SCHEMATIC DDR_WE_B)
# set_property SLEW FAST [get_ports ddr3_we_n]
# set_property IOSTANDARD SSTL135 [get_ports ddr3_we_n]
# set_property PACKAGE_PIN E11 [get_ports ddr3_we_n]

# # PadFunction: IO_L12P_T1_MRCC_15 (SCHEMATIC DDR_RESET_B)
# set_property SLEW FAST [get_ports ddr3_reset_n]
# set_property IOSTANDARD SSTL135 [get_ports ddr3_reset_n]
# set_property PACKAGE_PIN D13 [get_ports ddr3_reset_n]

# # PadFunction: IO_L15N_T2_DQS_ADV_B_15 (SCHEMATIC DDR_CKE)
# set_property SLEW FAST [get_ports {ddr3_cke}]
# set_property IOSTANDARD SSTL135 [get_ports {ddr3_cke}]
# set_property PACKAGE_PIN D15 [get_ports {ddr3_cke}]

# # PadFunction: IO_25_15 (SCHEMATIC DDR_ODT)
# set_property SLEW FAST [get_ports {ddr3_odt}]
# set_property IOSTANDARD SSTL135 [get_ports {ddr3_odt}]
# set_property PACKAGE_PIN G11 [get_ports {ddr3_odt}]

# # PadFunction: IO_L7N_T1_AD2N_15 (SCHEMATIC DDR_LDM)
# set_property SLEW FAST [get_ports {ddr3_dm[0]}]
# set_property IOSTANDARD SSTL135 [get_ports {ddr3_dm[0]}]
# set_property PACKAGE_PIN A14 [get_ports {ddr3_dm[0]}]

# # PadFunction: IO_L1N_T0_AD0N_15 (SCHEMATIC DDR_UDM)
# set_property SLEW FAST [get_ports {ddr3_dm[1]}]
# set_property IOSTANDARD SSTL135 [get_ports {ddr3_dm[1]}]
# set_property PACKAGE_PIN C9 [get_ports {ddr3_dm[1]}]

## PadFunction: IO_L12P_T1_MRCC_35 (SCHEMATIC DDR_REF_CLK_P)
#set_property IOSTANDARD LVDS_25 [get_ports sys_clk_p]
#
## PadFunction: IO_L12N_T1_MRCC_35 (SCHEMATIC DDR_REF_CLK_N)
#set_property IOSTANDARD LVDS_25 [get_ports sys_clk_n]
#set_property PACKAGE_PIN C1 [get_ports sys_clk_p]
#set_property PACKAGE_PIN B1 [get_ports sys_clk_n]

# # PadFunction: IO_L9P_T1_DQS_AD3P_15 (SCHEMATIC DDR_DQS0_P)
# set_property SLEW FAST [get_ports {ddr3_dqs_p[0]}]
# set_property IN_TERM UNTUNED_SPLIT_50 [get_ports {ddr3_dqs_p[0]}]
# set_property IOSTANDARD DIFF_SSTL135 [get_ports {ddr3_dqs_p[0]}]
# set_property PACKAGE_PIN B15 [get_ports {ddr3_dqs_p[0]}]

# # PadFunction: IO_L9N_T1_DQS_AD3N_15 (SCHEMATIC DDR_DQS0_N)
# set_property SLEW FAST [get_ports {ddr3_dqs_n[0]}]
# set_property IN_TERM UNTUNED_SPLIT_50 [get_ports {ddr3_dqs_n[0]}]
# set_property IOSTANDARD DIFF_SSTL135 [get_ports {ddr3_dqs_n[0]}]
# set_property PACKAGE_PIN A15 [get_ports {ddr3_dqs_n[0]}]

# # PadFunction: IO_L3P_T0_DQS_AD1P_15 (SCHEMATIC DDR_DQS1_P)
# set_property SLEW FAST [get_ports {ddr3_dqs_p[1]}]
# set_property IN_TERM UNTUNED_SPLIT_50 [get_ports {ddr3_dqs_p[1]}]
# set_property IOSTANDARD DIFF_SSTL135 [get_ports {ddr3_dqs_p[1]}]
# set_property PACKAGE_PIN B9 [get_ports {ddr3_dqs_p[1]}]

# # PadFunction: IO_L3N_T0_DQS_AD1N_15 (SCHEMATIC DDR_DQS1_N)
# set_property SLEW FAST [get_ports {ddr3_dqs_n[1]}]
# set_property IN_TERM UNTUNED_SPLIT_50 [get_ports {ddr3_dqs_n[1]}]
# set_property IOSTANDARD DIFF_SSTL135 [get_ports {ddr3_dqs_n[1]}]
# set_property PACKAGE_PIN A10 [get_ports {ddr3_dqs_n[1]}]

set_property INTERNAL_VREF 0.675 [get_iobanks 15]



set_property CLOCK_DEDICATED_ROUTE FALSE [get_nets inst_AdcLVDS/inst_AdcClock/clk_in1_clk_wiz_0]
