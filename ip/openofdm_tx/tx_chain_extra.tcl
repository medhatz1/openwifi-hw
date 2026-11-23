set P /dot11_tx_tb/dot11_tx_inst
set g [add_wave_group "0b_Preamble_ROM"]
add_wave -into $g -radix unsigned $P/preamble_addr
add_wave -into $g -radix hex $P/l_stf $P/l_ltf
set g [add_wave_group "9b_pkt_fifo"]
add_wave -into $g $P/pkt_fifo_ivalid $P/pkt_fifo_ovalid $P/fifo_turn
add_wave -into $g -radix hex $P/pkt_fifo_odata
add_wave -into $g -radix unsigned $P/pkt_iq_sent $P/CP_iq_sent
set_property DISPLAY_HEIGHT 80 [get_waves $P/result_i]
set_property DISPLAY_HEIGHT 80 [get_waves $P/result_q]
set_property WAVEFORM_STYLE analog [get_waves $P/result_i]
set_property WAVEFORM_STYLE analog [get_waves $P/result_q]
save_wave_config C:/Users/20103/Desktop/openwifi-hw/ip/openofdm_tx/TX_chain.wcfg
