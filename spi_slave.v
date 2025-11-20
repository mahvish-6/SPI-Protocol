`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 09.11.2025
// Design Name: 
// Module Name: spi_slave
// Description: 32-bit version (fully working with spi_master)
//////////////////////////////////////////////////////////////////////////////////

module spi_slave (
    input  wire       Sclk,       // Serial clock from master
    input  wire       SS,         // Slave select (active low)
    input  wire       MOSI,       // Master Out Slave In
    output reg        MISO,       // Master In Slave Out
    input  wire [1:0] MODE,       // SPI Mode (0-3)
    input  wire       rst,        // Reset
    input  wire [31:0] TxData,    // Data to send to master
    output reg [31:0] RxData,     // Data received from master
    output reg        RxValid     // High when a full word received
);

    // Decode CPOL and CPHA
    wire CPOL = (MODE == 2) || (MODE == 3);
    wire CPHA = (MODE == 1) || (MODE == 3);

    reg [31:0] rx_shift, tx_shift;
    reg [5:0] bit_cnt, bit_cnt_delayed;  // 0-31 for 32 bits

    // Bit counter
    always @(posedge Sclk or posedge rst) begin
        if (rst)
            bit_cnt <= 0;
        else if (!SS) begin
            if (bit_cnt == 6'd32)
                bit_cnt <= 0;
            else
                bit_cnt <= bit_cnt + 1'b1;
        end
    end

    always @(negedge Sclk)
        bit_cnt_delayed <= bit_cnt;

    // RxValid and RxData
    always @(bit_cnt, bit_cnt_delayed) begin
        case (MODE)
            0: if (bit_cnt == 6'd32) begin
                    RxData  <= rx_shift;
                    RxValid <= 1;
               end
            1,2: if (bit_cnt_delayed == 6'd31) begin
                    RxData  <= rx_shift;
                    RxValid <= 1;
               end
            3: if (bit_cnt == 6'd31) begin
                    RxData  <= rx_shift;
                    RxValid <= 1;
               end
            default: RxValid <= 0;
        endcase
    end

    // Edge detection registers
    reg prev_sclk, prev_SS;
    always @(posedge Sclk or negedge Sclk or posedge rst) begin
        if (rst) begin
            prev_sclk <= CPOL;
            prev_SS   <= 1'b1;
        end else begin
            prev_sclk <= Sclk;
            prev_SS   <= SS;
        end
    end

    wire pos_edge    = (~prev_sclk & Sclk);
    wire neg_edge    = (prev_sclk & ~Sclk);
    wire neg_edge_ss = (prev_SS & ~SS);

    // ✅ Shift logic triggered by both edges of Sclk
    always @(posedge Sclk or negedge Sclk or posedge rst) begin
        if (rst) begin
            tx_shift <= 0;
            rx_shift <= 0;
            MISO     <= 1'b0;
        end else if (neg_edge_ss) begin
            tx_shift <= TxData; // Load data on SS falling
        end else if (!SS) begin
            case ({CPOL, CPHA})
                // Mode 0 and 3: sample on posedge, shift on negedge
                2'b00, 2'b11: begin
                    if (neg_edge) begin
                        tx_shift <= {tx_shift[30:0], 1'b0};
                        MISO <= tx_shift[31];
                    end
                    if (pos_edge)
                        rx_shift <= {rx_shift[30:0], MOSI};
                end
                // Mode 1 and 2: sample on negedge, shift on posedge
                2'b01, 2'b10: begin
                    if (pos_edge) begin
                        tx_shift <= {tx_shift[30:0], 1'b0};
                        MISO <= tx_shift[31];
                    end
                    if (neg_edge)
                        rx_shift <= {rx_shift[30:0], MOSI};
                end
            endcase
        end else begin
            MISO <= 1'bz; // High-Z when not selected
        end
    end

endmodule


