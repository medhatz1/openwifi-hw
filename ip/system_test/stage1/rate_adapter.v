`timescale 1ns/1ps
// Stage 1 helper: paces openofdm_tx to 20 Msps (one sample every 5 clocks at 100 MHz)
// and feeds openofdm_rx as a continuous sample stream (zeros when the transmitter is idle).
// In the full system this job is done by tx_intf (DAC side) and rx_intf (ADC side).
module rate_adapter #(parameter integer CLK_PER_SAMPLE = 5) (
  input  wire        clk,
  input  wire        rstn,
  input  wire [15:0] tx_i,
  input  wire [15:0] tx_q,
  input  wire        tx_valid,
  output wire        tx_hold,          // to openofdm_tx result_iq_hold
  output reg  [31:0] sample_out,       // to openofdm_rx sample_in = {I, Q}
  output reg         sample_strobe     // to openofdm_rx sample_in_strobe
);
  reg [7:0] cnt;
  wire take = (cnt == CLK_PER_SAMPLE-1);
  assign tx_hold = ~take;              // transmitter may hand over one sample only in the "take" cycle
  always @(posedge clk) begin
    if (!rstn) begin
      cnt <= 0; sample_out <= 0; sample_strobe <= 0;
    end else begin
      cnt <= take ? 0 : cnt + 1;
      sample_strobe <= take;
      if (take) sample_out <= tx_valid ? {tx_i, tx_q} : 32'd0;
    end
  end
endmodule
