`timescale 1ns/1ps
// Testbench: openofdm_tx -> side_ch (block design tx_sidech)
// 1. transmits the 100-byte MCS7 test packet
// 2. side_ch captures the transmitter IQ (iq_source_select = 1)
// 3. reads the capture out of m00_axis and writes both sides to files for comparison
module tb_tx_sidech;

localparam VEC = "C:/Users/20103/Desktop/openwifi-hw/ip/openofdm_tx/unit_test/test_vec/ht_tx_intf_mem_mcs7_gi1_aggr0_byte100.mem";
localparam OUT = "C:/Users/20103/Desktop/openwifi-hw/ip/tx_sidech_tb/";
localparam integer IQ_LEN = 1100;   // samples to capture (packet = 1008)
localparam integer PRE    = 4;      // pre-trigger samples

reg clk = 0, resetn = 0;
always #5 clk = ~clk;               // 100 MHz

// transmitter side
reg  [63:0] Memory [0:1023];
reg  [63:0] bram_din = 0;
wire [9:0]  bram_addr;
reg         phy_tx_start = 0;
always @(posedge clk) bram_din <= Memory[bram_addr];

// AXI-Lite masters (0 = openofdm_tx, 1 = side_ch)
reg  [6:0]  awaddr0=0, awaddr1=0, araddr1=0;
reg  [31:0] wdata0=0, wdata1=0;
reg awvalid0=0, wvalid0=0, bready0=0, awvalid1=0, wvalid1=0, bready1=0, arvalid1=0, rready1=0;
wire awready0, wready0, bvalid0, awready1, wready1, bvalid1, arready1, rvalid1;
wire [31:0] rdata1;

// side_ch output stream
wire [63:0] m_tdata; wire m_tvalid, m_tlast;
reg  m_tready = 1;

tx_sidech_wrapper dut (
  .clk(clk), .resetn(resetn),
  .bram_addr_0(bram_addr), .bram_din_0(bram_din),
  .phy_tx_start_0(phy_tx_start), .result_iq_hold_0(1'b0),
  .s00_axi_0_awaddr(awaddr0), .s00_axi_0_awprot(3'd0), .s00_axi_0_awvalid(awvalid0), .s00_axi_0_awready(awready0),
  .s00_axi_0_wdata(wdata0), .s00_axi_0_wstrb(4'hf), .s00_axi_0_wvalid(wvalid0), .s00_axi_0_wready(wready0),
  .s00_axi_0_bresp(), .s00_axi_0_bvalid(bvalid0), .s00_axi_0_bready(bready0),
  .s00_axi_0_araddr(7'd0), .s00_axi_0_arprot(3'd0), .s00_axi_0_arvalid(1'b0), .s00_axi_0_arready(),
  .s00_axi_0_rdata(), .s00_axi_0_rresp(), .s00_axi_0_rvalid(), .s00_axi_0_rready(1'b0),
  .s00_axi_1_awaddr(awaddr1), .s00_axi_1_awprot(3'd0), .s00_axi_1_awvalid(awvalid1), .s00_axi_1_awready(awready1),
  .s00_axi_1_wdata(wdata1), .s00_axi_1_wstrb(4'hf), .s00_axi_1_wvalid(wvalid1), .s00_axi_1_wready(wready1),
  .s00_axi_1_bresp(), .s00_axi_1_bvalid(bvalid1), .s00_axi_1_bready(bready1),
  .s00_axi_1_araddr(araddr1), .s00_axi_1_arprot(3'd0), .s00_axi_1_arvalid(arvalid1), .s00_axi_1_arready(arready1),
  .s00_axi_1_rdata(rdata1), .s00_axi_1_rresp(), .s00_axi_1_rvalid(rvalid1), .s00_axi_1_rready(rready1),
  .m00_axis_0_tdata(m_tdata), .m00_axis_0_tlast(m_tlast), .m00_axis_0_tready(m_tready),
  .m00_axis_0_tstrb(), .m00_axis_0_tvalid(m_tvalid),
  .s00_axis_0_tdata(64'd0), .s00_axis_0_tlast(1'b0), .s00_axis_0_tready(), .s00_axis_0_tstrb(8'd0), .s00_axis_0_tvalid(1'b0)
);

// transmitter output, probed inside the block design
wire        tx_valid = dut.tx_sidech_i.openofdm_tx_0.result_iq_valid;
wire [15:0] tx_i     = dut.tx_sidech_i.openofdm_tx_0.result_i;
wire [15:0] tx_q     = dut.tx_sidech_i.openofdm_tx_0.result_q;
wire        tx_done  = dut.tx_sidech_i.openofdm_tx_0.phy_tx_done;

task axi_wr0(input [4:0] reg_idx, input [31:0] val); begin
  @(posedge clk); awaddr0 <= {reg_idx,2'b00}; wdata0 <= val; awvalid0 <= 1; wvalid0 <= 1; bready0 <= 1;
  wait (awready0 && wready0); @(posedge clk); awvalid0 <= 0; wvalid0 <= 0;
  wait (bvalid0); @(posedge clk); bready0 <= 0;
end endtask
task axi_wr1(input [4:0] reg_idx, input [31:0] val); begin
  @(posedge clk); awaddr1 <= {reg_idx,2'b00}; wdata1 <= val; awvalid1 <= 1; wvalid1 <= 1; bready1 <= 1;
  wait (awready1 && wready1); @(posedge clk); awvalid1 <= 0; wvalid1 <= 0;
  wait (bvalid1); @(posedge clk); bready1 <= 0;
end endtask
task axi_rd1(input [4:0] reg_idx, output [31:0] val); begin
  @(posedge clk); araddr1 <= {reg_idx,2'b00}; arvalid1 <= 1; rready1 <= 1;
  wait (arready1); @(posedge clk); arvalid1 <= 0;
  wait (rvalid1); val = rdata1; @(posedge clk); rready1 <= 0;
end endtask

integer fd_tx, fd_sc, n_tx = 0, n_sc = 0, cyc = 0;
always @(posedge clk) cyc <= cyc + 1;
reg [31:0] rd;

always @(posedge clk) if (tx_valid) begin
  $fwrite(fd_tx, "%0d %0d %0d\n", $signed(tx_i), $signed(tx_q), cyc); n_tx = n_tx + 1;
end
always @(posedge clk) if (m_tvalid && m_tready) begin
  $fwrite(fd_sc, "%016h %0d\n", m_tdata, m_tlast); n_sc = n_sc + 1;
end

initial begin
  $readmemh(VEC, Memory);
  fd_tx = $fopen({OUT, "tx_iq.txt"}, "w");
  fd_sc = $fopen({OUT, "sidech_out.txt"}, "w");
  repeat (20) @(posedge clk); resetn = 1; repeat (20) @(posedge clk);

  // transmitter: scrambler seeds as in dot11_tx_tb
  axi_wr0(1, 32'h7f); axi_wr0(2, 32'h7f);

  // side channel: IQ capture of the transmitter output
  axi_wr1(4,  32'h10);     // disable_tx_pkt_need_ack_check = 1
  axi_wr1(5,  32'h02);     // iq_source_select = 1 (openofdm_tx)
  axi_wr1(8,  22);         // trigger = phy_tx_started
  axi_wr1(11, PRE);        // pre_trigger_len
  axi_wr1(12, IQ_LEN);     // iq_len_target
  axi_wr1(1,  32'h01);     // m_axis_start_mode = 1 (start when reg2 is written)
  axi_wr1(3,  32'h11);     // iq_capture = 1, iq_capture_cfg[0] = 1 -> word = {iq1, iq0}
  repeat (50) @(posedge clk);

  // send one packet
  phy_tx_start <= 1; repeat (3) @(posedge clk); phy_tx_start <= 0;
  wait (tx_done); repeat (200) @(posedge clk);
  axi_rd1(20, rd); $display("### TX samples: %0d   side_ch FIFO words: %0d", n_tx, rd);

  // read the capture: header + IQ_LEN+1 samples
  axi_wr1(2, rd);
  wait (m_tvalid && m_tready && m_tlast); repeat (20) @(posedge clk);
  $display("### side_ch words read from m00_axis: %0d", n_sc);
  $fclose(fd_tx); $fclose(fd_sc);
  $finish;
end

initial begin #2000000; $display("### TIMEOUT"); $finish; end
endmodule
