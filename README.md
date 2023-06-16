<h1>Ethernet (MAC Layer) source code (in Verilog) for a GigabitEthernet communication using RGMII(Reduced Gigabit Media Independent Interface) interface. </h1>

<div align="center"><img src="https://github.com/sorintanase100/eth_rgmii/blob/main/IEEE_802_3_Ethernet_Frame_Format.png" alt="ETH_RMII"></div>

<pre>
The code comprises 3 main parts :<br>
    - Main module (Top) <= Where the signals are mapped to constraints , the payload is generated and other modules are wrapped together.<br>
        Details : <br>
            There are 2 others additionals codes :<br>
                - Buttons (buttons.v) <= where signals are mapped to constraints and used to generate a number defined on each button (there are 5) and also , to generate a different type of payload.<br>
    -Tx module (packet_gen.v) <= where packets are generated usign a FSM (Full State Machine) for each field of Ethernet packet structure and passed through a buffer (FIFO).<br>
        Details : <br>
    -Rx module (packet_recv.v) <= where packets are received usign a FSM (Full State Machine) for each field of Ethernet packet structure and passed through a buffer (FIFO). <br>
        Details :

The code works only for Genesys 2 ! 
</pre>
