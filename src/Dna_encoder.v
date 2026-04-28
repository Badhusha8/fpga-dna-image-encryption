// ============================================================
// Module: dna_encoder
// Description: Converts 8-bit grayscale pixel to 32-bit DNA
//              sequence. Each 2-bit chunk maps to a nucleotide:
//              00->A (8'h41), 01->T (8'h54), 10->C (8'h43), 11->G (8'h47)
// Author: Ibrahim Badhusha M H
// Project: FPGA-Based Secure Transmission of Biomedical Images
// ============================================================

module dna_encoder (
    input  wire        clk,
    input  wire        rst_n,
    input  wire        valid_in,
    input  wire [7:0]  pixel_in,
    output reg         valid_out,
    output reg  [31:0] dna_out      // 4 nucleotides, each 8-bit ASCII
);

    // DNA nucleotide ASCII codes
    localparam DNA_A = 8'h41;   // 'A' = 00
    localparam DNA_T = 8'h54;   // 'T' = 01
    localparam DNA_C = 8'h43;   // 'C' = 10
    localparam DNA_G = 8'h47;   // 'G' = 11

    // Function: map 2-bit value to DNA nucleotide ASCII
    function [7:0] map_dna;
        input [1:0] bits;
        case (bits)
            2'b00: map_dna = DNA_A;
            2'b01: map_dna = DNA_T;
            2'b10: map_dna = DNA_C;
            2'b11: map_dna = DNA_G;
        endcase
    endfunction

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            dna_out   <= 32'h0;
            valid_out <= 1'b0;
        end else begin
            valid_out <= valid_in;
            if (valid_in) begin
                // Split 8-bit pixel into 4 x 2-bit segments
                // pixel_in[7:6] -> MSB nucleotide (dna_out[31:24])
                // pixel_in[5:4] -> second nucleotide (dna_out[23:16])
                // pixel_in[3:2] -> third nucleotide  (dna_out[15:8])
                // pixel_in[1:0] -> LSB nucleotide    (dna_out[7:0])
                dna_out[31:24] <= map_dna(pixel_in[7:6]);
                dna_out[23:16] <= map_dna(pixel_in[5:4]);
                dna_out[15:8]  <= map_dna(pixel_in[3:2]);
                dna_out[7:0]   <= map_dna(pixel_in[1:0]);
            end
        end
    end

endmodule
