`timescale 1ns / 1ps

module eth_rst_gen(
    input clk,
    input rst,
    output eth_clk_out,
    output eth_rst_out,
    output eth_clk_90,
    output ETH_PHYRST_N
    );

    wire locked;
    reg eth_rst;
    wire eth_clk;

 
    // 125M clk gen
  clk_wiz_0 gen_125M
   (
    .clk_out1(eth_clk),         // output clk_out_125MHz
    .clk_out2(eth_clk_90),     // output clk_out_125MHz_90 degree phase
    .reset(rst),            // input reset
    .locked(locked),           // output locked
    .clk_in1(clk)            // input clk_in1
    );        
    
`ifdef XILINX_SIMULATOR
   // So simulation doesn't have to wait so long to come out of reset
   parameter WAIT_CYCLES_125M = 50;
`else
   // synthesis uses full 40ms
   parameter WAIT_CYCLES_125M = 5000000; // 40ms ( perioada a doua ceasuri )
`endif
   reg [31:0] wait_counter_125M;

    // Generate output reset signals in 50M domain
    always@(posedge eth_clk) begin
        // remain in reset until global reset is released
        if (rst) begin
            eth_rst <= 1'b1;
            wait_counter_125M <= 'b0;
        end
        else begin
            // PLL locked - Inseamna ca ceasurile de iesire sunt stabile si utilizabile
            if (locked) begin
                // Ramai in asteptare(rst) pana generezi tactul
                if (wait_counter_125M < WAIT_CYCLES_125M-1) begin
                    eth_rst <= 1'b1;
                    wait_counter_125M <= wait_counter_125M + 1'b1;
                end
                else begin
                    eth_rst <= 0;
                end
            end
            // Daca semnalele nu sunt stabile , ramai in asteptarea(rst)
            else begin
                eth_rst <= 1'b1;
                wait_counter_125M <= 'b0;
            end
        end
    end

    assign ETH_PHYRST_N = ~eth_rst;
    assign eth_clk_out = eth_clk;
    assign eth_rst_out = eth_rst;

endmodule
