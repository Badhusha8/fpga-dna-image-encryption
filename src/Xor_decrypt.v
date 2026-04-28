// ============================================================
// Module: xor_decrypt
// Description: Decrypts 32-bit encrypted DNA sequence back to
//              original 8-bit pixel. XOR is self-inverse but
//              implemented as a separate reverse pipeline stage
//              for architectural clarity.
//              Pipeline: enc_in -> XOR -> dna_decode -> pixel_out
// Author: Ibrahim Badhusha M H
// Project: FPGA-Based Secure Transmission of Biomedical Images
// ============================================================

module xor_decrypt (
    input  wire        clk,
    input  wire        rst_n,
    input  wire        valid_in,
    input  wire [31:0] enc_in,
    output reg         valid_out,
    output reg  [7:0]  pixel_out
);

    localparam [31:0] XOR_KEY = {4{8'hA5}};

    // DNA nucleotide ASCII codes
    localparam DNA_A = 8'h41;
    localparam DNA_T = 8'h54;
    localparam DNA_C = 8'h43;
    localparam DNA_G = 8'h47;

    // Pipeline stage 1: XOR to recover DNA sequence
    reg [31:0] dna_recovered;
    reg        stage1_valid;

    // Pipeline stage 2: decode DNA back to pixel
    function [1:0] dna_to_bits;
        input [7:0] nucleotide;
        case (nucleotide)
            DNA_A:   dna_to_bits = 2'b00;
            DNA_T:   dna_to_bits = 2'b01;
            DNA_C:   dna_to_bits = 2'b10;
            DNA_G:   dna_to_bits = 2'b11;
            default: dna_to_bits = 2'b00;
        endcase
    endfunction

    // Stage 1: XOR decryption
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            dna_recovered <= 32'h0;
            stage1_valid  <= 1'b0;
        end else begin
            stage1_valid  <= valid_in;
            if (valid_in)
                dna_recovered <= enc_in ^ XOR_KEY;
        end
    end

    // Stage 2: DNA decode back to 8-bit pixel
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            pixel_out <= 8'h0;
            valid_out <= 1'b0;
        end else begin
            valid_out <= stage1_valid;
            if (stage1_valid) begin
                pixel_out <= {
                    dna_to_bits(dna_recovered[31:24]),
                    dna_to_bits(dna_recovered[23:16]),
                    dna_to_bits(dna_recovered[15:8]),
                    dna_to_bits(dna_recovered[7:0])
                };
            end
        end
    end

endmodule
