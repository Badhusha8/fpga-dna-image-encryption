// ============================================================
// Module: xor_encrypt
// Description: Applies XOR encryption on 32-bit DNA sequence
//              using a hardcoded 8-bit key replicated across
//              all 4 nucleotide bytes.
// Key: 8'hA5 (10100101) - good bit distribution
// Author: Ibrahim Badhusha M H
// Project: FPGA-Based Secure Transmission of Biomedical Images
// ============================================================

module xor_encrypt (
    input  wire        clk,
    input  wire        rst_n,
    input  wire        valid_in,
    input  wire [31:0] dna_in,
    output reg         valid_out,
    output reg  [31:0] enc_out
);

    // Hardcoded XOR key replicated for all 4 bytes
    localparam [31:0] XOR_KEY = {4{8'hA5}};  // 32'hA5A5A5A5

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            enc_out   <= 32'h0;
            valid_out <= 1'b0;
        end else begin
            valid_out <= valid_in;
            if (valid_in) begin
                enc_out <= dna_in ^ XOR_KEY;
            end
        end
    end

endmodule
