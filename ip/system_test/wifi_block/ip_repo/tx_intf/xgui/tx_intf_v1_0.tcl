# Definitional proc to organize widgets for parameters.
proc init_gui { IPINST } {
  ipgui::add_param $IPINST -name "Component_Name"
  #Adding Page
  set Page_0 [ipgui::add_page $IPINST -name "Page 0"]
  ipgui::add_param $IPINST -name "CSI_FUZZER_WIDTH" -parent ${Page_0}
  ipgui::add_param $IPINST -name "C_M00_AXIS_TDATA_WIDTH" -parent ${Page_0}
  ipgui::add_param $IPINST -name "C_S00_AXIS_TDATA_WIDTH" -parent ${Page_0}
  ipgui::add_param $IPINST -name "C_S00_AXI_ADDR_WIDTH" -parent ${Page_0}
  ipgui::add_param $IPINST -name "C_S00_AXI_DATA_WIDTH" -parent ${Page_0}
  ipgui::add_param $IPINST -name "DAC_PACK_DATA_WIDTH" -parent ${Page_0}
  ipgui::add_param $IPINST -name "IQ_DATA_WIDTH" -parent ${Page_0}
  ipgui::add_param $IPINST -name "MAX_NUM_DMA_SYMBOL" -parent ${Page_0}
  ipgui::add_param $IPINST -name "WAIT_COUNT_BITS" -parent ${Page_0}
  ipgui::add_param $IPINST -name "WIFI_TX_BRAM_ADDR_WIDTH" -parent ${Page_0}
  ipgui::add_param $IPINST -name "WIFI_TX_BRAM_DATA_WIDTH" -parent ${Page_0}
  ipgui::add_param $IPINST -name "WIFI_TX_BRAM_WEN_WIDTH" -parent ${Page_0}


}

proc update_PARAM_VALUE.CSI_FUZZER_WIDTH { PARAM_VALUE.CSI_FUZZER_WIDTH } {
	# Procedure called to update CSI_FUZZER_WIDTH when any of the dependent parameters in the arguments change
}

proc validate_PARAM_VALUE.CSI_FUZZER_WIDTH { PARAM_VALUE.CSI_FUZZER_WIDTH } {
	# Procedure called to validate CSI_FUZZER_WIDTH
	return true
}

proc update_PARAM_VALUE.C_M00_AXIS_TDATA_WIDTH { PARAM_VALUE.C_M00_AXIS_TDATA_WIDTH } {
	# Procedure called to update C_M00_AXIS_TDATA_WIDTH when any of the dependent parameters in the arguments change
}

proc validate_PARAM_VALUE.C_M00_AXIS_TDATA_WIDTH { PARAM_VALUE.C_M00_AXIS_TDATA_WIDTH } {
	# Procedure called to validate C_M00_AXIS_TDATA_WIDTH
	return true
}

proc update_PARAM_VALUE.C_S00_AXIS_TDATA_WIDTH { PARAM_VALUE.C_S00_AXIS_TDATA_WIDTH } {
	# Procedure called to update C_S00_AXIS_TDATA_WIDTH when any of the dependent parameters in the arguments change
}

proc validate_PARAM_VALUE.C_S00_AXIS_TDATA_WIDTH { PARAM_VALUE.C_S00_AXIS_TDATA_WIDTH } {
	# Procedure called to validate C_S00_AXIS_TDATA_WIDTH
	return true
}

proc update_PARAM_VALUE.C_S00_AXI_ADDR_WIDTH { PARAM_VALUE.C_S00_AXI_ADDR_WIDTH } {
	# Procedure called to update C_S00_AXI_ADDR_WIDTH when any of the dependent parameters in the arguments change
}

proc validate_PARAM_VALUE.C_S00_AXI_ADDR_WIDTH { PARAM_VALUE.C_S00_AXI_ADDR_WIDTH } {
	# Procedure called to validate C_S00_AXI_ADDR_WIDTH
	return true
}

proc update_PARAM_VALUE.C_S00_AXI_DATA_WIDTH { PARAM_VALUE.C_S00_AXI_DATA_WIDTH } {
	# Procedure called to update C_S00_AXI_DATA_WIDTH when any of the dependent parameters in the arguments change
}

proc validate_PARAM_VALUE.C_S00_AXI_DATA_WIDTH { PARAM_VALUE.C_S00_AXI_DATA_WIDTH } {
	# Procedure called to validate C_S00_AXI_DATA_WIDTH
	return true
}

proc update_PARAM_VALUE.DAC_PACK_DATA_WIDTH { PARAM_VALUE.DAC_PACK_DATA_WIDTH } {
	# Procedure called to update DAC_PACK_DATA_WIDTH when any of the dependent parameters in the arguments change
}

proc validate_PARAM_VALUE.DAC_PACK_DATA_WIDTH { PARAM_VALUE.DAC_PACK_DATA_WIDTH } {
	# Procedure called to validate DAC_PACK_DATA_WIDTH
	return true
}

proc update_PARAM_VALUE.IQ_DATA_WIDTH { PARAM_VALUE.IQ_DATA_WIDTH } {
	# Procedure called to update IQ_DATA_WIDTH when any of the dependent parameters in the arguments change
}

proc validate_PARAM_VALUE.IQ_DATA_WIDTH { PARAM_VALUE.IQ_DATA_WIDTH } {
	# Procedure called to validate IQ_DATA_WIDTH
	return true
}

proc update_PARAM_VALUE.MAX_NUM_DMA_SYMBOL { PARAM_VALUE.MAX_NUM_DMA_SYMBOL } {
	# Procedure called to update MAX_NUM_DMA_SYMBOL when any of the dependent parameters in the arguments change
}

proc validate_PARAM_VALUE.MAX_NUM_DMA_SYMBOL { PARAM_VALUE.MAX_NUM_DMA_SYMBOL } {
	# Procedure called to validate MAX_NUM_DMA_SYMBOL
	return true
}

proc update_PARAM_VALUE.WAIT_COUNT_BITS { PARAM_VALUE.WAIT_COUNT_BITS } {
	# Procedure called to update WAIT_COUNT_BITS when any of the dependent parameters in the arguments change
}

proc validate_PARAM_VALUE.WAIT_COUNT_BITS { PARAM_VALUE.WAIT_COUNT_BITS } {
	# Procedure called to validate WAIT_COUNT_BITS
	return true
}

proc update_PARAM_VALUE.WIFI_TX_BRAM_ADDR_WIDTH { PARAM_VALUE.WIFI_TX_BRAM_ADDR_WIDTH } {
	# Procedure called to update WIFI_TX_BRAM_ADDR_WIDTH when any of the dependent parameters in the arguments change
}

proc validate_PARAM_VALUE.WIFI_TX_BRAM_ADDR_WIDTH { PARAM_VALUE.WIFI_TX_BRAM_ADDR_WIDTH } {
	# Procedure called to validate WIFI_TX_BRAM_ADDR_WIDTH
	return true
}

proc update_PARAM_VALUE.WIFI_TX_BRAM_DATA_WIDTH { PARAM_VALUE.WIFI_TX_BRAM_DATA_WIDTH } {
	# Procedure called to update WIFI_TX_BRAM_DATA_WIDTH when any of the dependent parameters in the arguments change
}

proc validate_PARAM_VALUE.WIFI_TX_BRAM_DATA_WIDTH { PARAM_VALUE.WIFI_TX_BRAM_DATA_WIDTH } {
	# Procedure called to validate WIFI_TX_BRAM_DATA_WIDTH
	return true
}

proc update_PARAM_VALUE.WIFI_TX_BRAM_WEN_WIDTH { PARAM_VALUE.WIFI_TX_BRAM_WEN_WIDTH } {
	# Procedure called to update WIFI_TX_BRAM_WEN_WIDTH when any of the dependent parameters in the arguments change
}

proc validate_PARAM_VALUE.WIFI_TX_BRAM_WEN_WIDTH { PARAM_VALUE.WIFI_TX_BRAM_WEN_WIDTH } {
	# Procedure called to validate WIFI_TX_BRAM_WEN_WIDTH
	return true
}


proc update_MODELPARAM_VALUE.DAC_PACK_DATA_WIDTH { MODELPARAM_VALUE.DAC_PACK_DATA_WIDTH PARAM_VALUE.DAC_PACK_DATA_WIDTH } {
	# Procedure called to set VHDL generic/Verilog parameter value(s) based on TCL parameter value
	set_property value [get_property value ${PARAM_VALUE.DAC_PACK_DATA_WIDTH}] ${MODELPARAM_VALUE.DAC_PACK_DATA_WIDTH}
}

proc update_MODELPARAM_VALUE.IQ_DATA_WIDTH { MODELPARAM_VALUE.IQ_DATA_WIDTH PARAM_VALUE.IQ_DATA_WIDTH } {
	# Procedure called to set VHDL generic/Verilog parameter value(s) based on TCL parameter value
	set_property value [get_property value ${PARAM_VALUE.IQ_DATA_WIDTH}] ${MODELPARAM_VALUE.IQ_DATA_WIDTH}
}

proc update_MODELPARAM_VALUE.CSI_FUZZER_WIDTH { MODELPARAM_VALUE.CSI_FUZZER_WIDTH PARAM_VALUE.CSI_FUZZER_WIDTH } {
	# Procedure called to set VHDL generic/Verilog parameter value(s) based on TCL parameter value
	set_property value [get_property value ${PARAM_VALUE.CSI_FUZZER_WIDTH}] ${MODELPARAM_VALUE.CSI_FUZZER_WIDTH}
}

proc update_MODELPARAM_VALUE.WIFI_TX_BRAM_DATA_WIDTH { MODELPARAM_VALUE.WIFI_TX_BRAM_DATA_WIDTH PARAM_VALUE.WIFI_TX_BRAM_DATA_WIDTH } {
	# Procedure called to set VHDL generic/Verilog parameter value(s) based on TCL parameter value
	set_property value [get_property value ${PARAM_VALUE.WIFI_TX_BRAM_DATA_WIDTH}] ${MODELPARAM_VALUE.WIFI_TX_BRAM_DATA_WIDTH}
}

proc update_MODELPARAM_VALUE.WIFI_TX_BRAM_ADDR_WIDTH { MODELPARAM_VALUE.WIFI_TX_BRAM_ADDR_WIDTH PARAM_VALUE.WIFI_TX_BRAM_ADDR_WIDTH } {
	# Procedure called to set VHDL generic/Verilog parameter value(s) based on TCL parameter value
	set_property value [get_property value ${PARAM_VALUE.WIFI_TX_BRAM_ADDR_WIDTH}] ${MODELPARAM_VALUE.WIFI_TX_BRAM_ADDR_WIDTH}
}

proc update_MODELPARAM_VALUE.WIFI_TX_BRAM_WEN_WIDTH { MODELPARAM_VALUE.WIFI_TX_BRAM_WEN_WIDTH PARAM_VALUE.WIFI_TX_BRAM_WEN_WIDTH } {
	# Procedure called to set VHDL generic/Verilog parameter value(s) based on TCL parameter value
	set_property value [get_property value ${PARAM_VALUE.WIFI_TX_BRAM_WEN_WIDTH}] ${MODELPARAM_VALUE.WIFI_TX_BRAM_WEN_WIDTH}
}

proc update_MODELPARAM_VALUE.C_S00_AXI_DATA_WIDTH { MODELPARAM_VALUE.C_S00_AXI_DATA_WIDTH PARAM_VALUE.C_S00_AXI_DATA_WIDTH } {
	# Procedure called to set VHDL generic/Verilog parameter value(s) based on TCL parameter value
	set_property value [get_property value ${PARAM_VALUE.C_S00_AXI_DATA_WIDTH}] ${MODELPARAM_VALUE.C_S00_AXI_DATA_WIDTH}
}

proc update_MODELPARAM_VALUE.C_S00_AXI_ADDR_WIDTH { MODELPARAM_VALUE.C_S00_AXI_ADDR_WIDTH PARAM_VALUE.C_S00_AXI_ADDR_WIDTH } {
	# Procedure called to set VHDL generic/Verilog parameter value(s) based on TCL parameter value
	set_property value [get_property value ${PARAM_VALUE.C_S00_AXI_ADDR_WIDTH}] ${MODELPARAM_VALUE.C_S00_AXI_ADDR_WIDTH}
}

proc update_MODELPARAM_VALUE.C_S00_AXIS_TDATA_WIDTH { MODELPARAM_VALUE.C_S00_AXIS_TDATA_WIDTH PARAM_VALUE.C_S00_AXIS_TDATA_WIDTH } {
	# Procedure called to set VHDL generic/Verilog parameter value(s) based on TCL parameter value
	set_property value [get_property value ${PARAM_VALUE.C_S00_AXIS_TDATA_WIDTH}] ${MODELPARAM_VALUE.C_S00_AXIS_TDATA_WIDTH}
}

proc update_MODELPARAM_VALUE.C_M00_AXIS_TDATA_WIDTH { MODELPARAM_VALUE.C_M00_AXIS_TDATA_WIDTH PARAM_VALUE.C_M00_AXIS_TDATA_WIDTH } {
	# Procedure called to set VHDL generic/Verilog parameter value(s) based on TCL parameter value
	set_property value [get_property value ${PARAM_VALUE.C_M00_AXIS_TDATA_WIDTH}] ${MODELPARAM_VALUE.C_M00_AXIS_TDATA_WIDTH}
}

proc update_MODELPARAM_VALUE.WAIT_COUNT_BITS { MODELPARAM_VALUE.WAIT_COUNT_BITS PARAM_VALUE.WAIT_COUNT_BITS } {
	# Procedure called to set VHDL generic/Verilog parameter value(s) based on TCL parameter value
	set_property value [get_property value ${PARAM_VALUE.WAIT_COUNT_BITS}] ${MODELPARAM_VALUE.WAIT_COUNT_BITS}
}

proc update_MODELPARAM_VALUE.MAX_NUM_DMA_SYMBOL { MODELPARAM_VALUE.MAX_NUM_DMA_SYMBOL PARAM_VALUE.MAX_NUM_DMA_SYMBOL } {
	# Procedure called to set VHDL generic/Verilog parameter value(s) based on TCL parameter value
	set_property value [get_property value ${PARAM_VALUE.MAX_NUM_DMA_SYMBOL}] ${MODELPARAM_VALUE.MAX_NUM_DMA_SYMBOL}
}

