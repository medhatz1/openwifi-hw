`timescale 1ns/1ps
// Minimal AXI-Lite master for testbenches: call  <inst>.wr(reg_index, value)  /  <inst>.rd(reg_index, value)
module axil_master #(parameter integer AW = 7) (
  input  wire clk,
  output reg  [AW-1:0] awaddr = 0, output reg awvalid = 0, input wire awready,
  output reg  [31:0] wdata = 0,  output reg wvalid = 0,  input wire wready,
  input  wire bvalid, output reg bready = 0,
  output reg  [AW-1:0] araddr = 0, output reg arvalid = 0, input wire arready,
  input  wire [31:0] rdata, input wire rvalid, output reg rready = 0
);
  task wr(input [5:0] r, input [31:0] v); begin
    @(posedge clk); awaddr <= r*4; wdata <= v; awvalid <= 1; wvalid <= 1; bready <= 1;
    wait (awready && wready); @(posedge clk); awvalid <= 0; wvalid <= 0;
    wait (bvalid); @(posedge clk); bready <= 0;
  end endtask
  task rd(input [5:0] r, output [31:0] v); begin
    @(posedge clk); araddr <= r*4; arvalid <= 1; rready <= 1;
    wait (arready); @(posedge clk); arvalid <= 0;
    wait (rvalid); v = rdata; @(posedge clk); rready <= 0;
  end endtask
endmodule
