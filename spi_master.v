`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 22.10.2025 12:59:48
// Design Name: 
// Module Name: spi_master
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



module spi_master(
    input wire clk,
    input wire rst,
    input wire start,
    input wire [1:0] mode,
    input wire [31:0] txdata,
    output reg [31:0] rxdata,
    output reg sclk,
    output reg ss,
    output reg mosi,
    input wire miso,
    output reg finish
    );
    
    wire cpol = (mode == 2 || mode == 3);
    wire cpha = (mode == 1 || mode == 3);
    
    // Mode 0 (00): sample on posedge, shift on negedge
    // Mode 1 (01): sample on negedge, shift on posedge
    // Mode 2 (10): sample on negedge, shift on posedge
    // Mode 3 (11): sample on posedge, shift on negedge
    
    wire sample_on_pos = (mode == 2'b00 || mode == 2'b11);
    wire shift_on_pos = (mode == 2'b01 || mode == 2'b10);
    
    localparam st_idle = 2'd0;
    localparam st_load = 2'd1;
    localparam st_shift = 2'd2;
    localparam st_done = 2'd3;
    
    reg [1:0] state, nextstate;
    
    reg [7:0] div_cnt;
    reg prev_sclk;
    
    reg [31:0] tx_shift;
    reg [31:0] rx_shift;
    reg [5:0] bit_cnt;
    reg start_d, start_edge;
    
    always @(posedge clk) begin
        if (rst) begin
            start_d <= 1'b0;
            start_edge <= 1'b0;
        end else begin
            start_d <= start;
            start_edge <= ~start_d & start;
        end 
    end
        
    always @(posedge clk) begin
        if (rst) begin
            div_cnt <= 8'b0;
            sclk <= cpol;
         end else begin
            if (state == st_shift) begin
                if (div_cnt == 3) begin
                    div_cnt <= 0;
                    sclk <= ~sclk;
                end else begin
                    div_cnt <= div_cnt + 1;
                end
            end else begin
                div_cnt <= 0;
                sclk <= cpol;
            end
        end
    end         
    
    always @(posedge clk) begin
        if (rst)
            prev_sclk <= cpol;
        else
            prev_sclk <= sclk;
    end
    
    wire sclk_posedge = (~prev_sclk & sclk);
    wire sclk_negedge = (prev_sclk & ~sclk);
    
    always @(*) begin
        nextstate = state;
        case(state)
            st_idle: if (start_edge) nextstate = st_load;
            st_load: nextstate = st_shift;
            st_shift: if (bit_cnt == 6'd32 && ((sample_on_pos && sclk_posedge) || 
                         (!sample_on_pos && sclk_negedge))) nextstate = st_done;
            st_done: nextstate = st_idle;
            default: nextstate = st_idle;
        endcase
    end
    
    always @(posedge clk) begin
        if (rst) begin
            state <= st_idle;
            ss <= 1'b1;
            mosi <= 1'b0;
            bit_cnt <= 6'd0;
            rxdata <= 32'd0;
            tx_shift <= 32'd0;
            rx_shift <= 32'd0;
            finish <= 1'b0;
        end else begin
            state <= nextstate;
            finish <= 1'b0;
            
            case(nextstate) 
                st_idle: begin
                    ss <= 1'b1;
                    bit_cnt <= 6'd0;
                end
                
                st_load: begin
                    ss <= 1'b0;
                    tx_shift <= txdata;
                    rx_shift <= 32'd0;
                    bit_cnt <= 6'd0;
                    mosi <= txdata[31];
                end
                
                st_shift: begin
                    //sample
                    if (sample_on_pos && sclk_posedge) begin
                        rx_shift <= {rx_shift[30:0], miso};
                        bit_cnt <= bit_cnt + 1;
                    end else if (!sample_on_pos && sclk_negedge) begin
                        rx_shift <= {rx_shift[30:0], miso};
                        bit_cnt <= bit_cnt + 1;
                    end
                    
                    ///shift
                    if (shift_on_pos && sclk_posedge) begin
                        tx_shift <= {tx_shift[30:0], 1'b0};
                        mosi <= tx_shift[30];
                    end else if (!shift_on_pos && sclk_negedge) begin
                        tx_shift <= {tx_shift[30:0], 1'b0};
                        mosi <= tx_shift[30];
                    end
                end
                
                st_done: begin
                    ss <= 1'b1;
                    rxdata <= rx_shift;
                    finish <= 1'b1;
                end
            endcase
        end
    end
                          
endmodule
