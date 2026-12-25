
################################################################
# This is a generated script based on design: sys_stage4
#
# Though there are limitations about the generated script,
# the main purpose of this utility is to make learning
# IP Integrator Tcl commands easier.
################################################################

namespace eval _tcl {
proc get_script_folder {} {
   set script_path [file normalize [info script]]
   set script_folder [file dirname $script_path]
   return $script_folder
}
}
variable script_folder
set script_folder [_tcl::get_script_folder]

################################################################
# Check if script is running in correct Vivado version.
################################################################
set scripts_vivado_version 2025.1
set current_vivado_version [version -short]

if { [string first $scripts_vivado_version $current_vivado_version] == -1 } {
   puts ""
   if { [string compare $scripts_vivado_version $current_vivado_version] > 0 } {
      catch {common::send_gid_msg -ssname BD::TCL -id 2042 -severity "ERROR" " This script was generated using Vivado <$scripts_vivado_version> and is being run in <$current_vivado_version> of Vivado. Sourcing the script failed since it was created with a future version of Vivado."}

   } else {
     catch {common::send_gid_msg -ssname BD::TCL -id 2041 -severity "ERROR" "This script was generated using Vivado <$scripts_vivado_version> and is being run in <$current_vivado_version> of Vivado. Please run the script in Vivado <$scripts_vivado_version> then open the design in Vivado <$current_vivado_version>. Upgrade the design by running \"Tools => Report => Report IP Status...\", then run write_bd_tcl to create an updated script."}

   }

   return 1
}

################################################################
# START
################################################################

# To test this script, run the following commands from Vivado Tcl console:
# source sys_stage4_script.tcl


# The design that will be created by this Tcl script contains the following 
# module references:
# rx_iq_dma_in

# Please add the sources of those modules before sourcing this Tcl script.

set bCheckIPsPassed 1
##################################################################
# CHECK IPs
##################################################################
set bCheckIPs 1
if { $bCheckIPs == 1 } {
   set list_check_ips "\ 
xilinx.com:ip:axi_dma:7.1\
xilinx.com:ip:xlconstant:1.1\
openwifi.local:user:openofdm_rx:1.0\
openwifi.local:user:openofdm_tx:1.0\
xilinx.com:ip:proc_sys_reset:5.0\
openwifi.local:user:rx_intf:1.0\
openwifi.local:user:side_ch:1.0\
openwifi.local:user:tx_intf:1.0\
xilinx.com:ip:xlconcat:2.1\
xilinx.com:ip:xlslice:1.0\
openwifi.local:user:xpu:1.0\
"

   set list_ips_missing ""
   common::send_gid_msg -ssname BD::TCL -id 2011 -severity "INFO" "Checking if the following IPs exist in the project's IP catalog: $list_check_ips ."

   foreach ip_vlnv $list_check_ips {
      set ip_obj [get_ipdefs -all $ip_vlnv]
      if { $ip_obj eq "" } {
         lappend list_ips_missing $ip_vlnv
      }
   }

   if { $list_ips_missing ne "" } {
      catch {common::send_gid_msg -ssname BD::TCL -id 2012 -severity "ERROR" "The following IPs are not found in the IP Catalog:\n  $list_ips_missing\n\nResolution: Please add the repository containing the IP(s) to the project." }
      set bCheckIPsPassed 0
   }

}

##################################################################
# CHECK Modules
##################################################################
set bCheckModules 1
if { $bCheckModules == 1 } {
   set list_check_mods "\ 
rx_iq_dma_in\
"

   set list_mods_missing ""
   common::send_gid_msg -ssname BD::TCL -id 2020 -severity "INFO" "Checking if the following modules exist in the project's sources: $list_check_mods ."

   foreach mod_vlnv $list_check_mods {
      if { [can_resolve_reference $mod_vlnv] == 0 } {
         lappend list_mods_missing $mod_vlnv
      }
   }

   if { $list_mods_missing ne "" } {
      catch {common::send_gid_msg -ssname BD::TCL -id 2021 -severity "ERROR" "The following module(s) are not found in the project: $list_mods_missing" }
      common::send_gid_msg -ssname BD::TCL -id 2022 -severity "INFO" "Please add source files for the missing module(s) above."
      set bCheckIPsPassed 0
   }
}

if { $bCheckIPsPassed != 1 } {
  common::send_gid_msg -ssname BD::TCL -id 2023 -severity "WARNING" "Will not continue with creation of design due to the error(s) above."
  return 3
}

##################################################################
# DESIGN PROCs
##################################################################


# Hierarchical cell: wifi
proc create_hier_cell_wifi { parentCell nameHier } {

  variable script_folder

  if { $parentCell eq "" || $nameHier eq "" } {
     catch {common::send_gid_msg -ssname BD::TCL -id 2092 -severity "ERROR" "create_hier_cell_wifi() - Empty argument(s)!"}
     return
  }

  # Get object for parentCell
  set parentObj [get_bd_cells $parentCell]
  if { $parentObj == "" } {
     catch {common::send_gid_msg -ssname BD::TCL -id 2090 -severity "ERROR" "Unable to find parent cell <$parentCell>!"}
     return
  }

  # Make sure parentObj is hier blk
  set parentType [get_property TYPE $parentObj]
  if { $parentType ne "hier" } {
     catch {common::send_gid_msg -ssname BD::TCL -id 2091 -severity "ERROR" "Parent <$parentObj> has TYPE = <$parentType>. Expected to be <hier>."}
     return
  }

  # Save current instance; Restore later
  set oldCurInst [current_bd_instance .]

  # Set parent object as current
  current_bd_instance $parentObj

  # Create cell and set as current instance
  set hier_obj [create_bd_cell -type hier $nameHier]
  current_bd_instance $hier_obj

  # Create interface pins
  create_bd_intf_pin -mode Master -vlnv xilinx.com:interface:aximm_rtl:1.0 M_AXI

  create_bd_intf_pin -mode Slave -vlnv xilinx.com:interface:aximm_rtl:1.0 S_AXI


  # Create pins
  create_bd_pin -dir I -type clk clk_100
  create_bd_pin -dir I -type clk clk_40
  create_bd_pin -dir I -type rst resetn

  # Create instance: axi_dma_0, and set properties
  set axi_dma_0 [ create_bd_cell -type ip -vlnv xilinx.com:ip:axi_dma:7.1 axi_dma_0 ]
  set_property -dict [list \
    CONFIG.c_include_mm2s_dre {1} \
    CONFIG.c_include_s2mm_dre {1} \
    CONFIG.c_include_sg {1} \
    CONFIG.c_m_axi_mm2s_data_width {64} \
    CONFIG.c_m_axis_mm2s_tdata_width {64} \
    CONFIG.c_mm2s_burst_size {256} \
    CONFIG.c_s2mm_burst_size {256} \
    CONFIG.c_sg_include_stscntrl_strm {0} \
  ] $axi_dma_0


  # Create instance: axi_dma_1, and set properties
  set axi_dma_1 [ create_bd_cell -type ip -vlnv xilinx.com:ip:axi_dma:7.1 axi_dma_1 ]
  set_property -dict [list \
    CONFIG.c_include_mm2s_dre {1} \
    CONFIG.c_include_s2mm_dre {1} \
    CONFIG.c_include_sg {1} \
    CONFIG.c_m_axi_mm2s_data_width {64} \
    CONFIG.c_m_axis_mm2s_tdata_width {64} \
    CONFIG.c_mm2s_burst_size {256} \
    CONFIG.c_s2mm_burst_size {256} \
    CONFIG.c_sg_include_stscntrl_strm {0} \
  ] $axi_dma_1


  # Create instance: axi_mem_intercon, and set properties
  set axi_mem_intercon [ create_bd_cell -type ip -vlnv xilinx.com:ip:axi_interconnect:2.1 axi_mem_intercon ]
  set_property -dict [list \
    CONFIG.NUM_MI {1} \
    CONFIG.NUM_SI {6} \
  ] $axi_mem_intercon


  # Create instance: const_dac_ready_0, and set properties
  set const_dac_ready_0 [ create_bd_cell -type ip -vlnv xilinx.com:ip:xlconstant:1.1 const_dac_ready_0 ]
  set_property -dict [list \
    CONFIG.CONST_VAL {1} \
    CONFIG.CONST_WIDTH {1} \
  ] $const_dac_ready_0


  # Create instance: const_gpio_status_rf_0, and set properties
  set const_gpio_status_rf_0 [ create_bd_cell -type ip -vlnv xilinx.com:ip:xlconstant:1.1 const_gpio_status_rf_0 ]
  set_property -dict [list \
    CONFIG.CONST_VAL {0} \
    CONFIG.CONST_WIDTH {8} \
  ] $const_gpio_status_rf_0


  # Create instance: openofdm_rx_0, and set properties
  set openofdm_rx_0 [ create_bd_cell -type ip -vlnv openwifi.local:user:openofdm_rx:1.0 openofdm_rx_0 ]

  # Create instance: openofdm_tx_0, and set properties
  set openofdm_tx_0 [ create_bd_cell -type ip -vlnv openwifi.local:user:openofdm_tx:1.0 openofdm_tx_0 ]

  # Create instance: ps7_axi_periph, and set properties
  set ps7_axi_periph [ create_bd_cell -type ip -vlnv xilinx.com:ip:axi_interconnect:2.1 ps7_axi_periph ]
  set_property CONFIG.NUM_MI {8} $ps7_axi_periph


  # Create instance: rst_adc, and set properties
  set rst_adc [ create_bd_cell -type ip -vlnv xilinx.com:ip:proc_sys_reset:5.0 rst_adc ]

  # Create instance: rst_ps7_100M, and set properties
  set rst_ps7_100M [ create_bd_cell -type ip -vlnv xilinx.com:ip:proc_sys_reset:5.0 rst_ps7_100M ]

  # Create instance: rx_intf_0, and set properties
  set rx_intf_0 [ create_bd_cell -type ip -vlnv openwifi.local:user:rx_intf:1.0 rx_intf_0 ]

  # Create instance: rx_iq_dma_in_0, and set properties
  set block_name rx_iq_dma_in
  set block_cell_name rx_iq_dma_in_0
  if { [catch {set rx_iq_dma_in_0 [create_bd_cell -type module -reference $block_name $block_cell_name] } errmsg] } {
     catch {common::send_gid_msg -ssname BD::TCL -id 2095 -severity "ERROR" "Unable to add referenced block <$block_name>. Please add the files for ${block_name}'s definition into the project."}
     return 1
   } elseif { $rx_iq_dma_in_0 eq "" } {
     catch {common::send_gid_msg -ssname BD::TCL -id 2096 -severity "ERROR" "Unable to referenced block <$block_name>. Please add the files for ${block_name}'s definition into the project."}
     return 1
   }
  
  # Create instance: side_ch_0, and set properties
  set side_ch_0 [ create_bd_cell -type ip -vlnv openwifi.local:user:side_ch:1.0 side_ch_0 ]

  # Create instance: tx_intf_0, and set properties
  set tx_intf_0 [ create_bd_cell -type ip -vlnv openwifi.local:user:tx_intf:1.0 tx_intf_0 ]

  # Create instance: xlconcat_0, and set properties
  set xlconcat_0 [ create_bd_cell -type ip -vlnv xilinx.com:ip:xlconcat:2.1 xlconcat_0 ]
  set_property -dict [list \
    CONFIG.IN0_WIDTH {16} \
    CONFIG.IN1_WIDTH {16} \
    CONFIG.NUM_PORTS {2} \
  ] $xlconcat_0


  # Create instance: xlslice_0, and set properties
  set xlslice_0 [ create_bd_cell -type ip -vlnv xilinx.com:ip:xlslice:1.0 xlslice_0 ]
  set_property -dict [list \
    CONFIG.DIN_FROM {31} \
    CONFIG.DIN_TO {16} \
    CONFIG.DIN_WIDTH {32} \
    CONFIG.DOUT_WIDTH {16} \
  ] $xlslice_0


  # Create instance: xlslice_1, and set properties
  set xlslice_1 [ create_bd_cell -type ip -vlnv xilinx.com:ip:xlslice:1.0 xlslice_1 ]
  set_property -dict [list \
    CONFIG.DIN_FROM {15} \
    CONFIG.DIN_TO {0} \
    CONFIG.DIN_WIDTH {32} \
    CONFIG.DOUT_WIDTH {16} \
  ] $xlslice_1


  # Create instance: xpu_0, and set properties
  set xpu_0 [ create_bd_cell -type ip -vlnv openwifi.local:user:xpu:1.0 xpu_0 ]

  # Create interface connections
  connect_bd_intf_net -intf_net axi_dma_0_M_AXIS_MM2S [get_bd_intf_pins axi_dma_0/M_AXIS_MM2S] [get_bd_intf_pins tx_intf_0/s00_axis]
  connect_bd_intf_net -intf_net axi_dma_0_M_AXI_MM2S [get_bd_intf_pins axi_dma_0/M_AXI_MM2S] [get_bd_intf_pins axi_mem_intercon/S01_AXI]
  connect_bd_intf_net -intf_net axi_dma_0_M_AXI_S2MM [get_bd_intf_pins axi_dma_0/M_AXI_S2MM] [get_bd_intf_pins axi_mem_intercon/S02_AXI]
  connect_bd_intf_net -intf_net axi_dma_0_M_AXI_SG [get_bd_intf_pins axi_dma_0/M_AXI_SG] [get_bd_intf_pins axi_mem_intercon/S00_AXI]
  connect_bd_intf_net -intf_net axi_dma_1_M_AXIS_MM2S [get_bd_intf_pins axi_dma_1/M_AXIS_MM2S] [get_bd_intf_pins rx_iq_dma_in_0/s00_axis]
  connect_bd_intf_net -intf_net axi_dma_1_M_AXI_MM2S [get_bd_intf_pins axi_dma_1/M_AXI_MM2S] [get_bd_intf_pins axi_mem_intercon/S04_AXI]
  connect_bd_intf_net -intf_net axi_dma_1_M_AXI_S2MM [get_bd_intf_pins axi_dma_1/M_AXI_S2MM] [get_bd_intf_pins axi_mem_intercon/S05_AXI]
  connect_bd_intf_net -intf_net axi_dma_1_M_AXI_SG [get_bd_intf_pins axi_dma_1/M_AXI_SG] [get_bd_intf_pins axi_mem_intercon/S03_AXI]
  connect_bd_intf_net -intf_net axi_mem_intercon_M00_AXI [get_bd_intf_pins M_AXI] [get_bd_intf_pins axi_mem_intercon/M00_AXI]
  connect_bd_intf_net -intf_net ps7_M_AXI_GP0 [get_bd_intf_pins S_AXI] [get_bd_intf_pins ps7_axi_periph/S00_AXI]
  connect_bd_intf_net -intf_net ps7_axi_periph_M00_AXI [get_bd_intf_pins ps7_axi_periph/M00_AXI] [get_bd_intf_pins openofdm_tx_0/s00_axi]
  connect_bd_intf_net -intf_net ps7_axi_periph_M01_AXI [get_bd_intf_pins ps7_axi_periph/M01_AXI] [get_bd_intf_pins tx_intf_0/s00_axi]
  connect_bd_intf_net -intf_net ps7_axi_periph_M02_AXI [get_bd_intf_pins ps7_axi_periph/M02_AXI] [get_bd_intf_pins rx_intf_0/s00_axi]
  connect_bd_intf_net -intf_net ps7_axi_periph_M03_AXI [get_bd_intf_pins ps7_axi_periph/M03_AXI] [get_bd_intf_pins openofdm_rx_0/s00_axi]
  connect_bd_intf_net -intf_net ps7_axi_periph_M04_AXI [get_bd_intf_pins ps7_axi_periph/M04_AXI] [get_bd_intf_pins xpu_0/s00_axi]
  connect_bd_intf_net -intf_net ps7_axi_periph_M05_AXI [get_bd_intf_pins ps7_axi_periph/M05_AXI] [get_bd_intf_pins side_ch_0/s00_axi]
  connect_bd_intf_net -intf_net ps7_axi_periph_M06_AXI [get_bd_intf_pins ps7_axi_periph/M06_AXI] [get_bd_intf_pins axi_dma_0/S_AXI_LITE]
  connect_bd_intf_net -intf_net ps7_axi_periph_M07_AXI [get_bd_intf_pins ps7_axi_periph/M07_AXI] [get_bd_intf_pins axi_dma_1/S_AXI_LITE]
  connect_bd_intf_net -intf_net rx_intf_0_m00_axis [get_bd_intf_pins rx_intf_0/m00_axis] [get_bd_intf_pins axi_dma_1/S_AXIS_S2MM]
  connect_bd_intf_net -intf_net side_ch_0_m00_axis [get_bd_intf_pins side_ch_0/m00_axis] [get_bd_intf_pins axi_dma_0/S_AXIS_S2MM]

  # Create port connections
  connect_bd_net -net Net1  [get_bd_pins rst_adc/peripheral_reset] \
  [get_bd_pins rx_intf_0/adc_rst] \
  [get_bd_pins tx_intf_0/dac_rst] \
  [get_bd_pins rx_iq_dma_in_0/adc_rst]
  connect_bd_net -net const_dac_ready_0_dout  [get_bd_pins const_dac_ready_0/dout] \
  [get_bd_pins tx_intf_0/dac_ready]
  connect_bd_net -net const_gpio_status_rf_0_dout  [get_bd_pins const_gpio_status_rf_0/dout] \
  [get_bd_pins rx_intf_0/gpio_status_rf]
  connect_bd_net -net openofdm_rx_0_byte_count  [get_bd_pins openofdm_rx_0/byte_count] \
  [get_bd_pins rx_intf_0/byte_count] \
  [get_bd_pins xpu_0/byte_count]
  connect_bd_net -net openofdm_rx_0_byte_out  [get_bd_pins openofdm_rx_0/byte_out] \
  [get_bd_pins rx_intf_0/byte_in] \
  [get_bd_pins xpu_0/byte_in]
  connect_bd_net -net openofdm_rx_0_byte_out_strobe  [get_bd_pins openofdm_rx_0/byte_out_strobe] \
  [get_bd_pins rx_intf_0/byte_in_strobe] \
  [get_bd_pins xpu_0/byte_in_strobe]
  connect_bd_net -net openofdm_rx_0_csi  [get_bd_pins openofdm_rx_0/csi] \
  [get_bd_pins side_ch_0/csi]
  connect_bd_net -net openofdm_rx_0_csi_valid  [get_bd_pins openofdm_rx_0/csi_valid] \
  [get_bd_pins side_ch_0/csi_valid]
  connect_bd_net -net openofdm_rx_0_demod_is_ongoing  [get_bd_pins openofdm_rx_0/demod_is_ongoing] \
  [get_bd_pins side_ch_0/demod_is_ongoing] \
  [get_bd_pins xpu_0/demod_is_ongoing]
  connect_bd_net -net openofdm_rx_0_equalizer  [get_bd_pins openofdm_rx_0/equalizer] \
  [get_bd_pins side_ch_0/equalizer]
  connect_bd_net -net openofdm_rx_0_equalizer_valid  [get_bd_pins openofdm_rx_0/equalizer_valid] \
  [get_bd_pins side_ch_0/equalizer_valid]
  connect_bd_net -net openofdm_rx_0_fcs_ok  [get_bd_pins openofdm_rx_0/fcs_ok] \
  [get_bd_pins rx_intf_0/fcs_ok] \
  [get_bd_pins side_ch_0/fcs_ok] \
  [get_bd_pins xpu_0/fcs_ok]
  connect_bd_net -net openofdm_rx_0_fcs_out_strobe  [get_bd_pins openofdm_rx_0/fcs_out_strobe] \
  [get_bd_pins rx_intf_0/fcs_in_strobe] \
  [get_bd_pins side_ch_0/fcs_in_strobe] \
  [get_bd_pins tx_intf_0/fcs_in_strobe] \
  [get_bd_pins xpu_0/fcs_in_strobe]
  connect_bd_net -net openofdm_rx_0_ht_aggr  [get_bd_pins openofdm_rx_0/ht_aggr] \
  [get_bd_pins rx_intf_0/ht_aggr] \
  [get_bd_pins xpu_0/rx_ht_aggr]
  connect_bd_net -net openofdm_rx_0_ht_aggr_last  [get_bd_pins openofdm_rx_0/ht_aggr_last] \
  [get_bd_pins rx_intf_0/ht_aggr_last] \
  [get_bd_pins xpu_0/rx_ht_aggr_last]
  connect_bd_net -net openofdm_rx_0_ht_sgi  [get_bd_pins openofdm_rx_0/ht_sgi] \
  [get_bd_pins rx_intf_0/ht_sgi]
  connect_bd_net -net openofdm_rx_0_ht_unsupport  [get_bd_pins openofdm_rx_0/ht_unsupport] \
  [get_bd_pins rx_intf_0/ht_unsupport] \
  [get_bd_pins side_ch_0/ht_unsupport] \
  [get_bd_pins xpu_0/ht_unsupport]
  connect_bd_net -net openofdm_rx_0_long_preamble_detected  [get_bd_pins openofdm_rx_0/long_preamble_detected] \
  [get_bd_pins side_ch_0/long_preamble_detected]
  connect_bd_net -net openofdm_rx_0_n_bit_in_last_sym  [get_bd_pins openofdm_rx_0/n_bit_in_last_sym] \
  [get_bd_pins xpu_0/n_bit_in_last_sym]
  connect_bd_net -net openofdm_rx_0_n_ofdm_sym  [get_bd_pins openofdm_rx_0/n_ofdm_sym] \
  [get_bd_pins xpu_0/n_ofdm_sym]
  connect_bd_net -net openofdm_rx_0_ofdm_symbol_eq_out_pulse  [get_bd_pins openofdm_rx_0/ofdm_symbol_eq_out_pulse] \
  [get_bd_pins side_ch_0/ofdm_symbol_eq_out_pulse]
  connect_bd_net -net openofdm_rx_0_phase_offset_taken  [get_bd_pins openofdm_rx_0/phase_offset_taken] \
  [get_bd_pins side_ch_0/phase_offset_taken]
  connect_bd_net -net openofdm_rx_0_phy_len_valid  [get_bd_pins openofdm_rx_0/phy_len_valid] \
  [get_bd_pins xpu_0/phy_len_valid]
  connect_bd_net -net openofdm_rx_0_pkt_header_valid  [get_bd_pins openofdm_rx_0/pkt_header_valid] \
  [get_bd_pins rx_intf_0/pkt_header_valid] \
  [get_bd_pins side_ch_0/pkt_header_valid] \
  [get_bd_pins xpu_0/pkt_header_valid]
  connect_bd_net -net openofdm_rx_0_pkt_header_valid_strobe  [get_bd_pins openofdm_rx_0/pkt_header_valid_strobe] \
  [get_bd_pins rx_intf_0/pkt_header_valid_strobe] \
  [get_bd_pins side_ch_0/pkt_header_valid_strobe] \
  [get_bd_pins xpu_0/pkt_header_valid_strobe]
  connect_bd_net -net openofdm_rx_0_pkt_len  [get_bd_pins openofdm_rx_0/pkt_len] \
  [get_bd_pins rx_intf_0/pkt_len] \
  [get_bd_pins side_ch_0/pkt_len] \
  [get_bd_pins xpu_0/pkt_len]
  connect_bd_net -net openofdm_rx_0_pkt_rate  [get_bd_pins openofdm_rx_0/pkt_rate] \
  [get_bd_pins rx_intf_0/pkt_rate] \
  [get_bd_pins side_ch_0/pkt_rate] \
  [get_bd_pins xpu_0/pkt_rate]
  connect_bd_net -net openofdm_rx_0_short_preamble_detected  [get_bd_pins openofdm_rx_0/short_preamble_detected] \
  [get_bd_pins side_ch_0/short_preamble_detected]
  connect_bd_net -net openofdm_tx_0_bram_addr  [get_bd_pins openofdm_tx_0/bram_addr] \
  [get_bd_pins tx_intf_0/bram_addr]
  connect_bd_net -net openofdm_tx_0_phy_tx_done  [get_bd_pins openofdm_tx_0/phy_tx_done] \
  [get_bd_pins side_ch_0/phy_tx_done] \
  [get_bd_pins tx_intf_0/tx_end_from_acc] \
  [get_bd_pins xpu_0/phy_tx_done]
  connect_bd_net -net openofdm_tx_0_phy_tx_started  [get_bd_pins openofdm_tx_0/phy_tx_started] \
  [get_bd_pins side_ch_0/phy_tx_started] \
  [get_bd_pins tx_intf_0/tx_start_from_acc] \
  [get_bd_pins xpu_0/phy_tx_started]
  connect_bd_net -net openofdm_tx_0_result_i  [get_bd_pins openofdm_tx_0/result_i] \
  [get_bd_pins tx_intf_0/rf_i_from_acc] \
  [get_bd_pins xlconcat_0/In0]
  connect_bd_net -net openofdm_tx_0_result_iq_valid  [get_bd_pins openofdm_tx_0/result_iq_valid] \
  [get_bd_pins side_ch_0/openofdm_tx_iq_valid] \
  [get_bd_pins tx_intf_0/rf_iq_valid_from_acc]
  connect_bd_net -net openofdm_tx_0_result_q  [get_bd_pins openofdm_tx_0/result_q] \
  [get_bd_pins tx_intf_0/rf_q_from_acc] \
  [get_bd_pins xlconcat_0/In1]
  connect_bd_net -net ps7_FCLK_CLK0  [get_bd_pins clk_100] \
  [get_bd_pins ps7_axi_periph/ACLK] \
  [get_bd_pins ps7_axi_periph/S00_ACLK] \
  [get_bd_pins rst_ps7_100M/slowest_sync_clk] \
  [get_bd_pins openofdm_rx_0/s00_axi_aclk] \
  [get_bd_pins openofdm_tx_0/clk] \
  [get_bd_pins openofdm_tx_0/s00_axi_aclk] \
  [get_bd_pins rx_intf_0/m00_axis_aclk] \
  [get_bd_pins rx_intf_0/s00_axi_aclk] \
  [get_bd_pins side_ch_0/m00_axis_aclk] \
  [get_bd_pins side_ch_0/s00_axi_aclk] \
  [get_bd_pins side_ch_0/s00_axis_aclk] \
  [get_bd_pins tx_intf_0/s00_axi_aclk] \
  [get_bd_pins tx_intf_0/s00_axis_aclk] \
  [get_bd_pins xpu_0/s00_axi_aclk] \
  [get_bd_pins ps7_axi_periph/M00_ACLK] \
  [get_bd_pins ps7_axi_periph/M01_ACLK] \
  [get_bd_pins ps7_axi_periph/M02_ACLK] \
  [get_bd_pins ps7_axi_periph/M03_ACLK] \
  [get_bd_pins ps7_axi_periph/M04_ACLK] \
  [get_bd_pins ps7_axi_periph/M05_ACLK] \
  [get_bd_pins ps7_axi_periph/M06_ACLK] \
  [get_bd_pins axi_dma_1/s_axi_lite_aclk] \
  [get_bd_pins ps7_axi_periph/M07_ACLK] \
  [get_bd_pins axi_mem_intercon/ACLK] \
  [get_bd_pins axi_dma_0/m_axi_sg_aclk] \
  [get_bd_pins axi_mem_intercon/S00_ACLK] \
  [get_bd_pins axi_mem_intercon/M00_ACLK] \
  [get_bd_pins axi_dma_0/m_axi_mm2s_aclk] \
  [get_bd_pins axi_dma_0/m_axi_s2mm_aclk] \
  [get_bd_pins axi_dma_1/m_axi_sg_aclk] \
  [get_bd_pins axi_dma_1/m_axi_mm2s_aclk] \
  [get_bd_pins axi_dma_1/m_axi_s2mm_aclk] \
  [get_bd_pins xpu_0/ps_clk] \
  [get_bd_pins axi_mem_intercon/S01_ACLK] \
  [get_bd_pins axi_mem_intercon/S02_ACLK] \
  [get_bd_pins axi_mem_intercon/S03_ACLK] \
  [get_bd_pins axi_mem_intercon/S04_ACLK] \
  [get_bd_pins axi_mem_intercon/S05_ACLK] \
  [get_bd_pins rx_iq_dma_in_0/s00_axis_aclk] \
  [get_bd_pins axi_dma_0/s_axi_lite_aclk]
  connect_bd_net -net ps7_FCLK_CLK1  [get_bd_pins clk_40] \
  [get_bd_pins rx_intf_0/adc_clk] \
  [get_bd_pins tx_intf_0/dac_clk] \
  [get_bd_pins rx_iq_dma_in_0/adc_clk] \
  [get_bd_pins rst_adc/slowest_sync_clk]
  connect_bd_net -net ps7_FCLK_RESET0_N  [get_bd_pins resetn] \
  [get_bd_pins rst_ps7_100M/ext_reset_in] \
  [get_bd_pins rst_adc/ext_reset_in]
  connect_bd_net -net rst_ps7_100M_peripheral_aresetn  [get_bd_pins rst_ps7_100M/peripheral_aresetn] \
  [get_bd_pins ps7_axi_periph/S00_ARESETN] \
  [get_bd_pins ps7_axi_periph/M00_ARESETN] \
  [get_bd_pins ps7_axi_periph/ARESETN] \
  [get_bd_pins openofdm_rx_0/s00_axi_aresetn] \
  [get_bd_pins openofdm_tx_0/phy_tx_arestn] \
  [get_bd_pins openofdm_tx_0/s00_axi_aresetn] \
  [get_bd_pins rx_intf_0/m00_axis_aresetn] \
  [get_bd_pins rx_intf_0/s00_axi_aresetn] \
  [get_bd_pins side_ch_0/m00_axis_aresetn] \
  [get_bd_pins side_ch_0/s00_axi_aresetn] \
  [get_bd_pins side_ch_0/s00_axis_aresetn] \
  [get_bd_pins tx_intf_0/s00_axi_aresetn] \
  [get_bd_pins tx_intf_0/s00_axis_aresetn] \
  [get_bd_pins xpu_0/s00_axi_aresetn] \
  [get_bd_pins ps7_axi_periph/M01_ARESETN] \
  [get_bd_pins ps7_axi_periph/M02_ARESETN] \
  [get_bd_pins ps7_axi_periph/M03_ARESETN] \
  [get_bd_pins ps7_axi_periph/M04_ARESETN] \
  [get_bd_pins ps7_axi_periph/M05_ARESETN] \
  [get_bd_pins axi_dma_0/axi_resetn] \
  [get_bd_pins ps7_axi_periph/M06_ARESETN] \
  [get_bd_pins axi_dma_1/axi_resetn] \
  [get_bd_pins ps7_axi_periph/M07_ARESETN] \
  [get_bd_pins axi_mem_intercon/S00_ARESETN] \
  [get_bd_pins axi_mem_intercon/M00_ARESETN] \
  [get_bd_pins axi_mem_intercon/ARESETN] \
  [get_bd_pins axi_mem_intercon/S01_ARESETN] \
  [get_bd_pins axi_mem_intercon/S02_ARESETN] \
  [get_bd_pins axi_mem_intercon/S03_ARESETN] \
  [get_bd_pins axi_mem_intercon/S04_ARESETN] \
  [get_bd_pins axi_mem_intercon/S05_ARESETN] \
  [get_bd_pins rx_iq_dma_in_0/s00_axis_aresetn]
  connect_bd_net -net rx_intf_0_gpio_status_bb  [get_bd_pins rx_intf_0/gpio_status_bb] \
  [get_bd_pins side_ch_0/gpio_status] \
  [get_bd_pins xpu_0/gpio_status]
  connect_bd_net -net rx_intf_0_sample0  [get_bd_pins rx_intf_0/sample0] \
  [get_bd_pins openofdm_rx_0/sample_in] \
  [get_bd_pins side_ch_0/sample0_in] \
  [get_bd_pins xlslice_0/Din] \
  [get_bd_pins xlslice_1/Din]
  connect_bd_net -net rx_intf_0_sample1  [get_bd_pins rx_intf_0/sample1] \
  [get_bd_pins side_ch_0/sample1_in]
  connect_bd_net -net rx_intf_0_sample_strobe  [get_bd_pins rx_intf_0/sample_strobe] \
  [get_bd_pins openofdm_rx_0/sample_in_strobe] \
  [get_bd_pins side_ch_0/sample_in_strobe] \
  [get_bd_pins xpu_0/ddc_iq_valid]
  connect_bd_net -net rx_iq_dma_in_0_adc_data  [get_bd_pins rx_iq_dma_in_0/adc_data] \
  [get_bd_pins rx_intf_0/adc_data]
  connect_bd_net -net rx_iq_dma_in_0_adc_valid  [get_bd_pins rx_iq_dma_in_0/adc_valid] \
  [get_bd_pins rx_intf_0/adc_valid]
  connect_bd_net -net tx_intf_0_bram_addr_to_xpu  [get_bd_pins tx_intf_0/bram_addr_to_xpu] \
  [get_bd_pins xpu_0/bram_addr]
  connect_bd_net -net tx_intf_0_cts_toself_bb_is_ongoing  [get_bd_pins tx_intf_0/cts_toself_bb_is_ongoing] \
  [get_bd_pins xpu_0/cts_toself_bb_is_ongoing]
  connect_bd_net -net tx_intf_0_cts_toself_rf_is_ongoing  [get_bd_pins tx_intf_0/cts_toself_rf_is_ongoing] \
  [get_bd_pins xpu_0/cts_toself_rf_is_ongoing]
  connect_bd_net -net tx_intf_0_data_to_acc  [get_bd_pins tx_intf_0/data_to_acc] \
  [get_bd_pins openofdm_tx_0/bram_din]
  connect_bd_net -net tx_intf_0_douta  [get_bd_pins tx_intf_0/douta] \
  [get_bd_pins xpu_0/douta]
  connect_bd_net -net tx_intf_0_high_trigger  [get_bd_pins tx_intf_0/high_trigger] \
  [get_bd_pins xpu_0/high_trigger]
  connect_bd_net -net tx_intf_0_iq0_for_check  [get_bd_pins tx_intf_0/iq0_for_check] \
  [get_bd_pins rx_intf_0/iq0_from_tx_intf] \
  [get_bd_pins side_ch_0/tx_intf_iq0]
  connect_bd_net -net tx_intf_0_iq1_for_check  [get_bd_pins tx_intf_0/iq1_for_check] \
  [get_bd_pins rx_intf_0/iq1_from_tx_intf] \
  [get_bd_pins side_ch_0/tx_intf_iq1]
  connect_bd_net -net tx_intf_0_iq_valid_for_check  [get_bd_pins tx_intf_0/iq_valid_for_check] \
  [get_bd_pins rx_intf_0/iq_valid_from_tx_intf] \
  [get_bd_pins side_ch_0/tx_intf_iq_valid]
  connect_bd_net -net tx_intf_0_phy_tx_start  [get_bd_pins tx_intf_0/phy_tx_start] \
  [get_bd_pins openofdm_tx_0/phy_tx_start] \
  [get_bd_pins side_ch_0/phy_tx_start] \
  [get_bd_pins xpu_0/phy_tx_start]
  connect_bd_net -net tx_intf_0_quit_retrans  [get_bd_pins tx_intf_0/quit_retrans] \
  [get_bd_pins xpu_0/quit_retrans]
  connect_bd_net -net tx_intf_0_reset_backoff  [get_bd_pins tx_intf_0/reset_backoff] \
  [get_bd_pins xpu_0/reset_backoff]
  connect_bd_net -net tx_intf_0_tx_hold  [get_bd_pins tx_intf_0/tx_hold] \
  [get_bd_pins openofdm_tx_0/result_iq_hold]
  connect_bd_net -net tx_intf_0_tx_iq_fifo_empty  [get_bd_pins tx_intf_0/tx_iq_fifo_empty] \
  [get_bd_pins xpu_0/tx_iq_fifo_empty]
  connect_bd_net -net tx_intf_0_tx_pkt_need_ack  [get_bd_pins tx_intf_0/tx_pkt_need_ack] \
  [get_bd_pins side_ch_0/tx_pkt_need_ack] \
  [get_bd_pins xpu_0/tx_pkt_need_ack]
  connect_bd_net -net tx_intf_0_tx_pkt_retrans_limit  [get_bd_pins tx_intf_0/tx_pkt_retrans_limit] \
  [get_bd_pins xpu_0/tx_pkt_retrans_limit]
  connect_bd_net -net tx_intf_0_tx_queue_idx_to_xpu  [get_bd_pins tx_intf_0/tx_queue_idx_to_xpu] \
  [get_bd_pins xpu_0/tx_queue_idx]
  connect_bd_net -net tx_intf_0_use_ht_aggr  [get_bd_pins tx_intf_0/use_ht_aggr] \
  [get_bd_pins xpu_0/tx_ht_aggr]
  connect_bd_net -net xlconcat_0_dout  [get_bd_pins xlconcat_0/dout] \
  [get_bd_pins side_ch_0/openofdm_tx_iq0]
  connect_bd_net -net xlslice_0_Dout  [get_bd_pins xlslice_0/Dout] \
  [get_bd_pins xpu_0/ddc_i]
  connect_bd_net -net xlslice_1_Dout  [get_bd_pins xlslice_1/Dout] \
  [get_bd_pins xpu_0/ddc_q]
  connect_bd_net -net xpu_0_FC_DI  [get_bd_pins xpu_0/FC_DI] \
  [get_bd_pins side_ch_0/FC_DI]
  connect_bd_net -net xpu_0_FC_DI_valid  [get_bd_pins xpu_0/FC_DI_valid] \
  [get_bd_pins side_ch_0/FC_DI_valid]
  connect_bd_net -net xpu_0_ack_tx_flag  [get_bd_pins xpu_0/ack_tx_flag] \
  [get_bd_pins tx_intf_0/ack_tx_flag]
  connect_bd_net -net xpu_0_addr1  [get_bd_pins xpu_0/addr1] \
  [get_bd_pins side_ch_0/addr1]
  connect_bd_net -net xpu_0_addr1_valid  [get_bd_pins xpu_0/addr1_valid] \
  [get_bd_pins side_ch_0/addr1_valid]
  connect_bd_net -net xpu_0_addr2  [get_bd_pins xpu_0/addr2] \
  [get_bd_pins side_ch_0/addr2]
  connect_bd_net -net xpu_0_addr2_valid  [get_bd_pins xpu_0/addr2_valid] \
  [get_bd_pins side_ch_0/addr2_valid]
  connect_bd_net -net xpu_0_addr3  [get_bd_pins xpu_0/addr3] \
  [get_bd_pins side_ch_0/addr3]
  connect_bd_net -net xpu_0_addr3_valid  [get_bd_pins xpu_0/addr3_valid] \
  [get_bd_pins side_ch_0/addr3_valid]
  connect_bd_net -net xpu_0_addra  [get_bd_pins xpu_0/addra] \
  [get_bd_pins tx_intf_0/addra_from_xpu]
  connect_bd_net -net xpu_0_backoff_done  [get_bd_pins xpu_0/backoff_done] \
  [get_bd_pins tx_intf_0/backoff_done]
  connect_bd_net -net xpu_0_band  [get_bd_pins xpu_0/band] \
  [get_bd_pins tx_intf_0/band]
  connect_bd_net -net xpu_0_block_rx_dma_to_ps  [get_bd_pins xpu_0/block_rx_dma_to_ps] \
  [get_bd_pins rx_intf_0/block_rx_dma_to_ps] \
  [get_bd_pins side_ch_0/block_rx_dma_to_ps]
  connect_bd_net -net xpu_0_block_rx_dma_to_ps_valid  [get_bd_pins xpu_0/block_rx_dma_to_ps_valid] \
  [get_bd_pins rx_intf_0/block_rx_dma_to_ps_valid] \
  [get_bd_pins side_ch_0/block_rx_dma_to_ps_valid]
  connect_bd_net -net xpu_0_ch_idle_final  [get_bd_pins xpu_0/ch_idle_final] \
  [get_bd_pins side_ch_0/ch_idle_final]
  connect_bd_net -net xpu_0_channel  [get_bd_pins xpu_0/channel] \
  [get_bd_pins tx_intf_0/channel] \
  [get_bd_pins openofdm_rx_0/Fc_in_MHz]
  connect_bd_net -net xpu_0_cw  [get_bd_pins xpu_0/cw] \
  [get_bd_pins tx_intf_0/cw]
  connect_bd_net -net xpu_0_dina  [get_bd_pins xpu_0/dina] \
  [get_bd_pins tx_intf_0/dina_from_xpu]
  connect_bd_net -net xpu_0_gpio_status_lock_by_sig_valid  [get_bd_pins xpu_0/gpio_status_lock_by_sig_valid] \
  [get_bd_pins rx_intf_0/gpio_status_lock_by_sig_valid]
  connect_bd_net -net xpu_0_mac_addr  [get_bd_pins xpu_0/mac_addr] \
  [get_bd_pins tx_intf_0/mac_addr]
  connect_bd_net -net xpu_0_mute_adc_out_to_bb  [get_bd_pins xpu_0/mute_adc_out_to_bb] \
  [get_bd_pins rx_intf_0/mute_adc_out_to_bb]
  connect_bd_net -net xpu_0_num_slot_random  [get_bd_pins xpu_0/num_slot_random] \
  [get_bd_pins tx_intf_0/num_slot_random]
  connect_bd_net -net xpu_0_pkt_for_me  [get_bd_pins xpu_0/pkt_for_me] \
  [get_bd_pins side_ch_0/pkt_for_me]
  connect_bd_net -net xpu_0_retrans_in_progress  [get_bd_pins xpu_0/retrans_in_progress] \
  [get_bd_pins side_ch_0/retrans_in_progress] \
  [get_bd_pins tx_intf_0/retrans_in_progress]
  connect_bd_net -net xpu_0_rssi_half_db  [get_bd_pins xpu_0/rssi_half_db] \
  [get_bd_pins openofdm_rx_0/rssi_half_db] \
  [get_bd_pins side_ch_0/rssi_half_db]
  connect_bd_net -net xpu_0_rssi_half_db_lock_by_sig_valid  [get_bd_pins xpu_0/rssi_half_db_lock_by_sig_valid] \
  [get_bd_pins rx_intf_0/rssi_half_db_lock_by_sig_valid]
  connect_bd_net -net xpu_0_slice_en  [get_bd_pins xpu_0/slice_en] \
  [get_bd_pins tx_intf_0/slice_en]
  connect_bd_net -net xpu_0_start_retrans  [get_bd_pins xpu_0/start_retrans] \
  [get_bd_pins tx_intf_0/start_retrans]
  connect_bd_net -net xpu_0_start_tx_ack  [get_bd_pins xpu_0/start_tx_ack] \
  [get_bd_pins tx_intf_0/start_tx_ack]
  connect_bd_net -net xpu_0_tsf_pulse_1M  [get_bd_pins xpu_0/tsf_pulse_1M] \
  [get_bd_pins rx_intf_0/tsf_pulse_1M] \
  [get_bd_pins tx_intf_0/tsf_pulse_1M]
  connect_bd_net -net xpu_0_tsf_runtime_val  [get_bd_pins xpu_0/tsf_runtime_val] \
  [get_bd_pins rx_intf_0/tsf_runtime_val] \
  [get_bd_pins side_ch_0/tsf_runtime_val] \
  [get_bd_pins tx_intf_0/tsf_runtime_val]
  connect_bd_net -net xpu_0_tx_bb_is_ongoing  [get_bd_pins xpu_0/tx_bb_is_ongoing] \
  [get_bd_pins side_ch_0/tx_bb_is_ongoing] \
  [get_bd_pins tx_intf_0/tx_bb_is_ongoing]
  connect_bd_net -net xpu_0_tx_control_state  [get_bd_pins xpu_0/tx_control_state] \
  [get_bd_pins side_ch_0/tx_control_state]
  connect_bd_net -net xpu_0_tx_control_state_idle  [get_bd_pins xpu_0/tx_control_state_idle] \
  [get_bd_pins tx_intf_0/tx_control_state_idle]
  connect_bd_net -net xpu_0_tx_rf_is_ongoing  [get_bd_pins xpu_0/tx_rf_is_ongoing] \
  [get_bd_pins side_ch_0/tx_rf_is_ongoing]
  connect_bd_net -net xpu_0_tx_status  [get_bd_pins xpu_0/tx_status] \
  [get_bd_pins tx_intf_0/tx_status]
  connect_bd_net -net xpu_0_tx_try_complete  [get_bd_pins xpu_0/tx_try_complete] \
  [get_bd_pins tx_intf_0/tx_try_complete]
  connect_bd_net -net xpu_0_wea  [get_bd_pins xpu_0/wea] \
  [get_bd_pins tx_intf_0/wea_from_xpu]

  # Restore current instance
  current_bd_instance $oldCurInst
}


proc available_tcl_procs { } {
   puts "##################################################################"
   puts "# Available Tcl procedures to recreate hierarchical blocks:"
   puts "#"
   puts "#    create_hier_cell_wifi parentCell nameHier"
   puts "#"
   puts "##################################################################"
}

available_tcl_procs
