# Register map of the wifi block as the PS sees it (same as stage5 / pynq_common.py): {slave segment, offset, range}
set WIFI_ADDR {
    {/axi_dma_0/S_AXI_LITE/Reg 0x40400000 0x00010000}
    {/axi_dma_1/S_AXI_LITE/Reg 0x40410000 0x00010000}
    {/openofdm_rx_0/s00_axi/reg0 0x40003000 0x00001000}
    {/openofdm_tx_0/s00_axi/reg0 0x40000000 0x00001000}
    {/rx_intf_0/s00_axi/reg0 0x40002000 0x00001000}
    {/side_ch_0/s00_axi/reg0 0x40005000 0x00001000}
    {/tx_intf_0/s00_axi/reg0 0x40001000 0x00001000}
    {/xpu_0/s00_axi/reg0 0x40004000 0x00001000}
}
