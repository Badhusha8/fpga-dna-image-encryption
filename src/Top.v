// ============================================================
// Module: top
// Description: Top-level module integrating AXI4-Stream
//              interfaces, line buffer, FSM control, DNA encoder,
//              XOR encrypt/decrypt pipeline.
//              Target: Zynq-7000 PL (Programmable Logic)
// Author: Ibrahim Badhusha M H
// Project: FPGA-Based Secure Transmission of Biomedical Images
// ============================================================

module top #(
    parameter IMG_WIDTH  = 512,
    parameter IMG_HEIGHT = 512
)(
    input  wire        clk,
    input  wire        rst_n,
    input  wire        start,
    input  wire        mode,        // 0 = encrypt, 1 = decrypt

    // AXI4-Stream Slave (pixel data IN from DMA)
    input  wire [7:0]  s_axis_tdata,
    input  wire        s_axis_tvalid,
    output wire        s_axis_tready,

    // AXI4-Stream Master (encrypted/decrypted data OUT to DMA)
    output wire [31:0] m_axis_tdata,
    output wire        m_axis_tvalid,
    input  wire        m_axis_tready,

    // Status
    output wire        processing,
    output wire        done
);

    // -----------------------------------------------------------
    // Internal wires
    // -----------------------------------------------------------

    // Line buffer
    wire        buf_wr_en;
    wire        buf_rd_en;
    wire [7:0]  buf_rd_data;
    wire        buf_rd_valid;
    wire        buf_full;
    wire        buf_empty;
    wire [2:0]  line_count;

    // DNA encoder output
    wire [31:0] dna_encoded;
    wire        dna_valid;

    // Encrypt output
    wire [31:0] enc_out;
    wire        enc_valid_out;

    // Decrypt output
    wire [7:0]  dec_pixel_out;
    wire        dec_valid_out;

    // FSM control signals
    wire        fsm_buf_rd_en;
    wire        fsm_enc_valid;
    wire        fsm_dec_valid;

    // -----------------------------------------------------------
    // AXI4-Stream Slave — accept pixels when buffer not full
    // -----------------------------------------------------------
    assign s_axis_tready = !buf_full;
    assign buf_wr_en     = s_axis_tvalid && s_axis_tready;

    // -----------------------------------------------------------
    // Line Buffer — 4 rows x 512 pixels
    // -----------------------------------------------------------
    line_buffer #(
        .IMG_WIDTH  (IMG_WIDTH),
        .NUM_LINES  (4),
        .DATA_WIDTH (8)
    ) u_line_buffer (
        .clk        (clk),
        .rst_n      (rst_n),
        .wr_en      (buf_wr_en),
        .wr_data    (s_axis_tdata),
        .rd_en      (fsm_buf_rd_en),
        .rd_data    (buf_rd_data),
        .rd_valid   (buf_rd_valid),
        .full       (buf_full),
        .empty      (buf_empty),
        .line_count (line_count)
    );

    // -----------------------------------------------------------
    // FSM Control
    // -----------------------------------------------------------
    fsm_control #(
        .IMG_WIDTH  (IMG_WIDTH),
        .IMG_HEIGHT (IMG_HEIGHT)
    ) u_fsm (
        .clk          (clk),
        .rst_n        (rst_n),
        .start        (start),
        .mode         (mode),
        .buf_empty    (buf_empty),
        .line_count   (line_count),
        .axis_s_tvalid(s_axis_tvalid),
        .axis_m_tready(m_axis_tready),
        .buf_rd_en    (fsm_buf_rd_en),
        .enc_valid    (fsm_enc_valid),
        .dec_valid    (fsm_dec_valid),
        .processing   (processing),
        .done         (done)
    );

    // -----------------------------------------------------------
    // ENCRYPT PATH: DNA Encoder -> XOR Encrypt
    // -----------------------------------------------------------
    dna_encoder u_dna_enc (
        .clk       (clk),
        .rst_n     (rst_n),
        .valid_in  (buf_rd_valid && (mode == 1'b0)),
        .pixel_in  (buf_rd_data),
        .valid_out (dna_valid),
        .dna_out   (dna_encoded)
    );

    xor_encrypt u_xor_enc (
        .clk       (clk),
        .rst_n     (rst_n),
        .valid_in  (dna_valid),
        .dna_in    (dna_encoded),
        .valid_out (enc_valid_out),
        .enc_out   (enc_out)
    );

    // -----------------------------------------------------------
    // DECRYPT PATH: XOR Decrypt (reverse pipeline)
    // -----------------------------------------------------------
    xor_decrypt u_xor_dec (
        .clk       (clk),
        .rst_n     (rst_n),
        .valid_in  (buf_rd_valid && (mode == 1'b1)),
        .enc_in    ({buf_rd_data, 24'h0}),  // decrypt mode: 8-bit in, padded
        .valid_out (dec_valid_out),
        .pixel_out (dec_pixel_out)
    );

    // -----------------------------------------------------------
    // AXI4-Stream Master output mux (encrypt or decrypt result)
    // -----------------------------------------------------------
    assign m_axis_tdata  = (mode == 1'b0) ? enc_out :
                                             {24'h0, dec_pixel_out};
    assign m_axis_tvalid = (mode == 1'b0) ? enc_valid_out : dec_valid_out;

endmodule
