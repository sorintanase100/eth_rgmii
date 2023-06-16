`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 15.11.2021 16:17:08
// Design Name: 
// Module Name: ethernet_tb
// Project Name: 
// Target Devices: 
// Tool Versions: 
// Description: 
// 
// Dependencies: 
// 
// Revision:
// Revision 0.01 - File Created
// Additional Comments:
// 
//////////////////////////////////////////////////////////////////////////////////


module ethernet_tb;
    
   // Clock definition
   parameter CLK_PERIOD = 2.5; // 200 Mhz (counter is in ns)
   parameter RST_COUNT = 10; //Clock cycles that reset is high
   
   reg clk_n = 0;
   reg clk_p = 1;
   reg rst;
   reg [4:0] BTN;
   wire [7:0] txd;
   reg  [7:0] txd2;
   wire [3:0] ETH_TXD;
   wire [3:0] ETH_TXD_buf;
   reg ETH_RXC = 1;
   
   always begin
      clk_n   = #(CLK_PERIOD) ~clk_n;
      clk_p   = ~ clk_n;
   end
   always begin
    ETH_RXC = #4 ~ETH_RXC;
   end
   
   // reset definition
   initial begin
      rst = 1;
      #(RST_COUNT*CLK_PERIOD)@(posedge clk_p)
        rst = 0;
      #20000 BTN = 'b10000;
      #20000 BTN = 'b01000;
      #20000 BTN = 'b00010;
      #20000 BTN = 'b00100;
      #20000 BTN = 'b00001;
      #20000 BTN = 'b00010;
   end
    always@(posedge ETH_RXC) begin
        txd2 = $random;
    end
    assign txd = txd2;
    
// ETH_TXD[3:0]
   generate
      genvar i;
      for (i = 0; i < 4; i = i + 1) begin : gen_tx_data
        ODDR #(
          .DDR_CLK_EDGE("SAME_EDGE")
        ) rgmii_txd_buf (
          .Q (ETH_TXD_buf[i]),
          .C (ETH_RXC),
          .CE(1'b1),
          .D1(txd[i]),
          .D2(txd[i+4]),
          .R(eth_rst),
          .S(1'b0)
          );
        OBUF rgmii_txd_out (
          .O(ETH_TXD[i]),     // Buffer output (connect directly to top-level port)
          .I(ETH_TXD_buf[i])      // Buffer input
          );
      end
  endgenerate
 

 ethernet_top ethernet_top_i(
    .CLK_N(clk_n),
    .CLK_P(clk_p),
    .RST_N(~rst),
    .BTN(BTN),
    .ETH_RXD(ETH_TXD),
    .ETH_RXC(ETH_RXC)
    );
    
endmodule
