`timescale 1ns / 1ps

module ethernet_top(
    input CLK_P,
    input CLK_N,
    input RST_N,// ramane la fel - e pt buton
    
    //Ethernet
    output ETH_MDC,
    inout ETH_MDIO,
    output ETH_PHYRST_N,// ETH_PHYRST_N
    //input ETH_INT_B, // ETH_INT_B
    //input ETH_PME_B, // Nefolosit
    
    input ETH_RXC,  // rx_clock
    input ETH_RX_CTL, // input RX_CTL ~ ETH_DV + ETH_RX ( RX_DV fron crescator , RX_DV^RX_ERR front descrescator )
    inout [3:0] ETH_RXD, // rx_data
    
    output ETH_TXC, // tx_clock
    output ETH_TX_CTL, // TX_CTL - ETH_TX_EN + ETH_TX_ERR ( TX_EN front crescator , TX_EN^TX_ERR front descrescator )
    output [3:0] ETH_TXD, // tx_data
    
    
    //Pushbuttons
    input [4:0] BTN
    
	//7-Segment Display
	/*output [6:0] SEG,
	output [7:0] AN,
	output DP*/
);
    
    // Generate 200 MHz clock from Genesys2' 200MHZ differential clock
    wire clk;
    IBUFGDS #(
        .DIFF_TERM   ("FALSE"),
        .IBUF_LOW_PWR("TRUE" ),
        .IOSTANDARD  ("LVDS" )
    ) get_clk (
        .O(clk),
        .I(CLK_P),
        .IB(CLK_N)
    );

    wire rst;

    rst_gen rst_gen_i(
        .clk_in(clk),
        .rst_in(~RST_N),
        .rst_out(rst)
    );

    wire eth_clk_tx;
    wire eth_clk_tx_90;
    wire eth_rst;
    
    //create 90 degrees phase shifted version of i_eth_clk
     //this will give us 2ns of data setup time
     //satisifying the 1.8ns of data setup time required
    /*
     ____      ____
    |    |____|    |____     ....     eth clk tx:

      -t- = 2ns
       ____      ____
    __|    |____|    |____   ....     eth_clk_tx_90:
    */
    
    eth_rst_gen eth_rst_gen_i(
        .clk(clk),
        .rst(rst),
        .eth_clk_out(eth_clk_tx),
        .eth_rst_out(eth_rst),
        .eth_clk_90(eth_clk_tx_90),
        .ETH_PHYRST_N(ETH_PHYRST_N)
    );
    //create 90 degrees phase shifted version of eth_rxc
     //this will give us 2ns of data setup time
     //satisifying the 1.8ns of data setup time required
    /*
     ____      ____
    |    |____|    |____     ....     eth clk_rx:

      -t- = 2ns
       ____      ____
    __|    |____|    |____   ....     eth_clk_rx_90:
    */
    
    wire eth_clk_rx;
    
    IBUFG BUFG_RXC (
      .O(eth_clk_rx), // 1-bit output: Clock output
      .I(ETH_RXC)  // 1-bit input: Clock input
   );
      /*IBUF #(
      .IBUF_LOW_PWR("TRUE"),  // Low power (TRUE) vs. performance (FALSE) setting for referenced I/O standards
      .IOSTANDARD("DEFAULT")  // Specify the input I/O standard
   ) IBUF_inst (
      .O(eth_clk_rx),     // Buffer output
      .I(ETH_RXC)      // Buffer input (connect directly to top-level port)
   );
    */
    wire eth_clk_rx_90;
    wire locked_rx;
   clk_wiz_1 rx_clk_90
   ( 
     .clk_rx(eth_clk_rx),           
     .reset(rst), 
     .locked_rx(locked_rx),
     .clk_rx_90(eth_clk_rx_90)
   );
    
    wire [3:0] eth_rxd; // eth_rxd[2:3] used for Auto-Negotiation
    wire eth_rx_ctl;
    assign eth_rx_ctl = ETH_RX_CTL;

    // Boot Mode config
    // Mode 11
    // LED 2 - RX_Delay = 2 ns
    //assign ETH_RXD[1] = (eth_rst) ? 1'b1 : eth_crsdv; // TX_Delay = 2 ns
    assign ETH_RXD[0] = (eth_rst) ? 1'b0 : 1'bz;
    assign ETH_RXD[1] = (eth_rst) ? 1'b0 : 1'bz;
    assign ETH_RXD[2] = (eth_rst) ? 1'b1 : 1'bz; // AN[0]
    assign ETH_RXD[3] = (eth_rst) ? 1'b1 : 1'bz;// AN[1]
    
    assign eth_rxd = ETH_RXD;
    
  
    // No mdio interface
    assign ETH_MDC = 0;
    //assign ETH_RXC = eth_clk_90;
    wire [7:0] txd;
    wire tx_en;
    wire eth_clk_tx_buf;
    
    ODDR #(
        .DDR_CLK_EDGE("SAME_EDGE"), // "OPPOSITE_EDGE", "SAME_EDGE"
                                              //    or "SAME_EDGE_PIPELINED"
        .INIT(1'b0),            // Initial value of Q = 1'b0 or 1'b1
        .SRTYPE("SYNC")           // Set/Reset type: "SYNC" or "ASYNC"
    ) r_ddr_txck (
        .Q(eth_clk_tx_buf),          // 1-bit output for positive edge of clock
        .C(eth_clk_tx_90),         // 1-bit primary clock input
        .CE(1'b1),                 // 1-bit clock enable input
        .D1(1'b1),                // 1-bit DDR data input
        .D2(1'b0),                // 1-bit DDR data input
        .R(1'b0),                   // 1-bit reset
        .S(1'b0)                   // 1-bit set
    );
    
    // Buffer for output clk
    
   OBUF OBUF_txc (
      .O(ETH_TXC),     // Buffer output (connect directly to top-level port)
      .I(eth_clk_tx_buf)      // Buffer input
   );
// ODDR - Double Data Rate for transmitting on both edges
      wire [3:0] ETH_TXD_buf;
      wire ETH_TX_CTL_buf;
// ETH_TXD[3:0]
   generate
      genvar i;
      for (i = 0; i < 4; i = i + 1) begin : gen_tx_data
        ODDR #(
          .DDR_CLK_EDGE("SAME_EDGE")
        ) rgmii_txd_buf (
          .Q (ETH_TXD_buf[i]),
          .C (eth_clk_tx),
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
// ETH_TX_CTL
    wire tx_err = 0;
    ODDR #(
        .DDR_CLK_EDGE("SAME_EDGE") // "OPPOSITE_EDGE", "SAME_EDGE"
                                              //    or "SAME_EDGE_PIPELINED"
    ) r_ddr_txen (
        .Q(ETH_TX_CTL_buf),          // 1-bit output for positive edge of clock
        .C(eth_clk_tx),                  // 1-bit primary clock input
        .CE(1'b1),                 // 1-bit clock enable input
        .D1(tx_en),                // 1-bit DDR data input
        .D2(tx_en^tx_err),                // 1-bit DDR data input
        .R(eth_rst),                   // 1-bit reset
        .S(1'b0)                   // 1-bit set
    );
    OBUF OBUF_tx_ctl (
      .O(ETH_TX_CTL),     // Buffer output (connect directly to top-level port)
      .I(ETH_TX_CTL_buf)      // Buffer input
   );
// IDDR - DDR for receiver on both edges
   wire [7:0] ETH_RXD_buf;
   wire [7:0] rxd;
   wire [1:0] ETH_RX_CTL_buf;
   wire rx_ctl_0;
   wire rx_ctl_1;
// ETH_RXD[3:0] 
generate
    genvar j;
    for (j = 0; j < 4 ; j = j + 1) begin : gen_rx_data
     IDDR #(
      .DDR_CLK_EDGE("SAME_EDGE"), // "OPPOSITE_EDGE", "SAME_EDGE" 
                                      //    or "SAME_EDGE_PIPELINED" 
      .INIT_Q1(1'b0), // Initial value of Q1: 1'b0 or 1'b1
      .INIT_Q2(1'b0), // Initial value of Q2: 1'b0 or 1'b1
      .SRTYPE("SYNC") // Set/Reset type: "SYNC" or "ASYNC" 
   ) IDDR_rxd_buf (
      .Q1(ETH_RXD_buf[j+4]), // 1-bit output for positive edge of clock
      .Q2(ETH_RXD_buf[j]), // 1-bit output for negative edge of clock
      .C(eth_clk_rx_90),   // 1-bit clock input
      .CE(1'b1), // 1-bit clock enable input
      .D(eth_rxd[j]),   // 1-bit DDR data input
      .R(eth_rst),   // 1-bit reset
      .S(1'b0)    // 1-bit set
   );
   end
endgenerate
generate
    genvar k;
    for (k = 0 ; k < 8 ; k = k + 1) begin
    IBUF rgmii_rxd_out (
          .O(rxd[k]),     // Buffer output (connect directly to top-level port)
          .I(ETH_RXD_buf[k])      // Buffer input
          );
    end
endgenerate

// ETH_RX_CTL

IDDR #(
      .DDR_CLK_EDGE("SAME_EDGE"), // "OPPOSITE_EDGE", "SAME_EDGE" 
                                      //    or "SAME_EDGE_PIPELINED" 
      .INIT_Q1(1'b0), // Initial value of Q1: 1'b0 or 1'b1
      .INIT_Q2(1'b0), // Initial value of Q2: 1'b0 or 1'b1
      .SRTYPE("SYNC") // Set/Reset type: "SYNC" or "ASYNC" 
   ) IDDR_inst (
      .Q1(ETH_RX_CTL_buf[0]), // 1-bit output for positive edge of clock
      .Q2(ETH_RX_CTL_buf[1]), // 1-bit output for negative edge of clock
      .C(eth_clk_rx_90),   // 1-bit clock input
      .CE(1'b1), // 1-bit clock enable input
      .D(eth_rx_ctl),   // 1-bit DDR data input     // ETH_RXC !
      .R(eth_rst),   // 1-bit reset
      .S(1'b0)    // 1-bit set
   );
IBUF rgmii_rx_ctl1_out (
          .O(rx_ctl_0),     // Buffer output (connect directly to top-level port)
          .I(ETH_RX_CTL_buf[0])      // Buffer input
          );
IBUF rgmii_ctl2_out (
          .O(rx_ctl_1),     // Buffer output (connect directly to top-level port)
          .I(ETH_RX_CTL_buf[1])      // Buffer input
          );
   wire rx_dv ;
   wire rx_err;
   assign rx_dv = rx_ctl_0;
   assign rx_err = rx_ctl_0 ^ rx_ctl_1;
    // Cronometru pentru a genera periodic pachete
    reg  packet_enable;
    reg [63:0] packet_timer;

    // Daca se simuleaza , sa se trimita pachete mai rar
`ifdef XILINX_SIMULATOR
   parameter packet_max = 2_500; //2500 ceasuri => 2500*8 ns => 20 ms
`else
    parameter packet_max = 125_000; // 100 ms
`endif

   // parameter PACKET_PAYLOAD_BYTES = 'h0806; //Nr de octeti din payload
    parameter WORD_BYTES=1; // Nr de octeti dintr-un cuvant 
    parameter ARP_BYTES = 46;
	parameter ICMP_BYTES = 46;
	parameter UDP_BYTES = 46;
	
	wire [47:0] DEST_MAC;
	
	reg [ARP_BYTES*8-1:0] arp_frame = 'h0000000000000000000000000000000000000201A8C00100000000000301A8C00200000000000100040600080100; //little endian
    reg [ICMP_BYTES*8-1:0] icmp_frame ='h0000000000000000000000000000000000006800020095F700080201A8C00301A8C079B70140004000002E000045; //little endian  
    reg [UDP_BYTES*8-1:0] udp_frame  ='h000000000000000000000000000000000000647C1A00000000000201A8C00301A8C069B71140004000002E000045;; //little endian
    
	
	wire arp_enable;
	wire icmp_enable;
	wire udp_enable;
	wire length_64_enable;
	wire length_256_enable;
	
	wire [15:0] DATA_BYTES;
	wire [15:0] Ethertype;
	
	
	buttons buttons_i
	(
	.clk(eth_clk_tx),
	.rst(eth_rst),
	.BTN(BTN),
	.enable(packet_enable),
	.arp_enable(arp_enable),
	.icmp_enable(icmp_enable),
	.udp_enable(udp_enable),
	.length_64_enable(length_64_enable),
	.length_256_enable(length_256_enable),
	.length(DATA_BYTES),
	.Ethertype(Ethertype)
	);
	
	/*assign DATA_BYTES = (PACKET_PAYLOAD_BYTES == 'h0806 && arp_enable) ? 28 :
	                    (PACKET_PAYLOAD_BYTES == 'h0800 && icmp_enable) ? 60 :
	                    (PACKET_PAYLOAD_BYTES == 'h0800 && udp_enable) ? 128 :
	                     PACKET_PAYLOAD_BYTES;*/
	                                         
	
	// !! De generat pachetele respective !! 
	/* CODUL DE ARP , ARP_CACHE , ICMP , UDP + inca un cod pentru switch si valorile pentru arp_enable si restul */
	
    reg  [WORD_BYTES*8-1:0] packet_data;

    wire [WORD_BYTES*8-1:0] s_axis_tdata;
    wire       s_axis_tvalid;
    wire       s_axis_tready;
    wire       s_axis_tlast;
	
	parameter SYMBOL_WIDTH = 8;
	/*
	arp_gen arp_gen_i
	(
	.clk(eth_tx_clk),
	.rst(eth_rst),
	.arp_enable(arp_enable),
	.arp_data(arp_data),
	.SHA(),
	.SPA()
	);
	*/
	
	/* La fel si la ICMP ++ */
	


    // Se incrementeaza cronometrul ,iar cand atinge valoarea impusa , genereaza alt pachet
    always@(posedge eth_clk_tx) begin
        if (eth_rst) begin
            packet_timer <= 'b0;
            packet_enable <= 1'b0;
            packet_data <= 'b0;
        end
        else if (s_axis_tready) begin
            packet_enable <= 'b0;

            if (packet_timer == packet_max) begin // cand se genereaza payloadul , se realizeaza transmisia.
                packet_timer <= 'b0;
                packet_enable <= 1'b1;
                
                arp_frame = 'h0000000000000000000000000000000000000201A8C00100000000000301A8C00200000000000100040600080100; //little endian
                icmp_frame ='h0000000000000000000000000000000000006900020094F700080201A8C00301A8C079B70140004000002E000045; //little endian  
                udp_frame  ='h000000000000000000000000000000000000647C1A00000000000201A8C00301A8C069B71140004000002E000045;; //little endian
           
            end
            else begin
                packet_timer <= packet_timer + 1'b1; // pe fiecare ceas se incrementeaza ( timpul de generare a unui payload)
            
            end
            if (s_axis_tvalid && s_axis_tready) begin
                
				if(arp_enable && DATA_BYTES == 46) begin
					packet_data <= arp_frame[WORD_BYTES*8-1:0];
					arp_frame   <= arp_frame >> 8*WORD_BYTES;
				end
				else if (icmp_enable && DATA_BYTES == 46) begin
					packet_data <= icmp_frame[WORD_BYTES*8-1:0];
					icmp_frame  <= icmp_frame >> 8*WORD_BYTES;
				end
				else if (udp_enable && DATA_BYTES == 46) begin
					packet_data <= udp_frame[WORD_BYTES*8-1:0];
					udp_frame  <= udp_frame >> 8*WORD_BYTES;
				end 					
				else begin
					packet_data <= packet_data + 1'b1; // valoarea datelor
					/*packet_data = $random;*/
					
				end
            end
        end
    end
    
    
    
    assign s_axis_tlast = packet_timer == DATA_BYTES-1; //  ! ultimul simbol din payload
    assign s_axis_tvalid = packet_timer < DATA_BYTES ? 1'b1 : 1'b0; //transmisie valida cat timp se genereaza payload-ul
   
	
    assign s_axis_tdata = packet_data;
                           
    wire s_axis_rfirst;
    wire s_axis_rlast;
    wire [WORD_BYTES*8-1:0] s_axis_rdata ;
    wire s_axis_rvalid;
    wire s_axis_rready;
  
    wire arp_en_tx;
    wire [47:0] SHA_reply;
	wire [31:0] SPA_reply;
    
    assign DEST_MAC = (arp_enable) ? (arp_en_tx ? SHA_reply : 48'hffffffffffff) : 48'h002b67324222;
    
    packet_gen
    #(
    .SOURCE_MAC(48'h000000000002),
    .WORD_BYTES(WORD_BYTES),
	.MII_WIDTH(SYMBOL_WIDTH)
    )
    packet_gen_i
    (
        .clk(eth_clk_tx),
        .rst(eth_rst),
        .DEST_MAC(DEST_MAC),
		.PACKET_PAYLOAD_LENGTH(DATA_BYTES),
		.Ethertype(Ethertype),
		.arp_enable(arp_enable||arp_en_tx),
		.icmp_enable(icmp_enable),
		.udp_enable(udp_enable),
        .s_axis_tdata(s_axis_tdata),
        .s_axis_tvalid(s_axis_tvalid),
        .s_axis_tlast(s_axis_tlast),
        .s_axis_tready(s_axis_tready),
        .tx_en(tx_en),
        .txd(txd)
    );
	
	
	// RECEPTIE
	 
	wire [31:0] packets_counter;
	wire [31:0] packets_err_counter;
	wire [31:0] packets_valid_counter;
	
	
	 packet_recv
     #(
     .WORD_BYTES(WORD_BYTES),
	 .SYMBOL_WIDTH(SYMBOL_WIDTH)
	 )
	 packet_recv_i
     (
        .clk(eth_clk_rx),
        .rst(eth_rst),
        .s_axis_rdata(s_axis_rdata),  //rdata - 8 biti  
        .s_axis_rfirst(s_axis_rfirst),
        .s_axis_rvalid(s_axis_rvalid),
        .s_axis_rlast(s_axis_rlast),
        .s_axis_rready(s_axis_rready),
		.packets_counter(packets_counter),
		.packets_err_counter(packets_err_counter),
		.packets_valid_counter(packets_valid_counter),
		.arp_en_tx(arp_en_tx),
		.SHA_reply(SHA_reply),
		.SPA_reply(SPA_reply),
		.rx_dv(rx_dv),
        .rx_err(rx_err),
        .rxd(rxd)
      );
      
 
	
	// Afisor 7 segmente
	
	/*
	seg7display seg7display_i
	(
		.x(packets_counter),
		.clk(eth_clk),
		.seg(SEG),
		.an(AN),
		.dp(DP)
	);
*/
endmodule
