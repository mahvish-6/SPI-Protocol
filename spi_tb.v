`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 09.11.2025 19:01:42
// Design Name: 
// Module Name: spi_tb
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


module spi_tb;
    reg clk, rst, start;
    reg [1:0] mode;
    reg [31:0] master_tx, slave_tx;
    wire [31:0] master_rx, slave_rx;
    wire sclk, ss, mosi, miso;
    wire finish;
    wire slave_rxvalid;
    
    spi_master uut_master(
        .clk(clk),
        .rst(rst),
        .start(start),
        .mode(mode),
        .txdata(master_tx),
        .rxdata(master_rx),
        .sclk(sclk),
        .ss(ss),
        .mosi(mosi),
        .miso(miso),
        .finish(finish)
    );
    
    spi_slave uut_slave(
        .Sclk(sclk),
        .SS(ss),
        .MOSI(mosi),
        .MISO(miso),
        .MODE(mode),
        .rst(rst),
        .TxData(slave_tx),
        .RxData(slave_rx),
        .RxValid(slave_rxvalid)
    );
    
    initial clk = 0;
    always #5 clk = ~clk;
    
    initial begin
        rst = 1;
        start = 0;
        mode = 2'b00;
        master_tx = 32'hA55AF00D;
        slave_tx = 32'h55AAC0DE;
        #20;
        rst = 0;
        #20;
        
        $display("SPI Transfer Starts");
        start = 1;
        #10;
        start = 0;
        
        #20000;
        
        $display("Master Tx : %h", master_tx);
        $display("Master Rx : %h", master_rx);
        $display("Slave Tx : %h", slave_tx);
        $display("Slave Rx : %h", slave_rx);
        
        if (master_tx == slave_rx && master_rx == slave_tx)
            $display("SPI Transfer Successful");
        else
            $display("Dats Mismatch");
            
        #50;
        $stop;
    end
        
endmodule
