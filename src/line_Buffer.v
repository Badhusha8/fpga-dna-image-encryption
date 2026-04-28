// ============================================================
// Module: line_buffer
// Description: 4-row x 512-pixel FIFO line buffer.
//              Stores incoming pixel rows and releases them
//              in order (FIFO). Used to buffer image rows
//              before encryption pipeline.
// Author: Ibrahim Badhusha M H
// Project: FPGA-Based Secure Transmission of Biomedical Images
// ============================================================

module line_buffer #(
    parameter IMG_WIDTH  = 512,     // pixels per row
    parameter NUM_LINES  = 4,       // number of rows to buffer
    parameter DATA_WIDTH = 8        // bits per pixel
)(
    input  wire                  clk,
    input  wire                  rst_n,

    // Write interface
    input  wire                  wr_en,
    input  wire [DATA_WIDTH-1:0] wr_data,

    // Read interface
    input  wire                  rd_en,
    output reg  [DATA_WIDTH-1:0] rd_data,
    output reg                   rd_valid,

    // Status
    output wire                  full,
    output wire                  empty,
    output reg  [$clog2(NUM_LINES):0] line_count  // number of complete rows buffered
);

    localparam DEPTH = IMG_WIDTH * NUM_LINES;  // 512 * 4 = 2048 entries

    // Internal FIFO memory
    reg [DATA_WIDTH-1:0] mem [0:DEPTH-1];

    reg [$clog2(DEPTH)-1:0] wr_ptr;
    reg [$clog2(DEPTH)-1:0] rd_ptr;
    reg [$clog2(DEPTH):0]   count;      // total pixel count

    // Pixel position counter within current write row
    reg [$clog2(IMG_WIDTH)-1:0] wr_col;

    assign full  = (count == DEPTH);
    assign empty = (count == 0);

    // Write logic
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            wr_ptr     <= 0;
            wr_col     <= 0;
            line_count <= 0;
        end else if (wr_en && !full) begin
            mem[wr_ptr] <= wr_data;
            wr_ptr      <= wr_ptr + 1;

            // Track completed rows
            if (wr_col == IMG_WIDTH - 1) begin
                wr_col     <= 0;
                line_count <= line_count + 1;
            end else begin
                wr_col <= wr_col + 1;
            end
        end
    end

    // Read logic
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            rd_ptr   <= 0;
            rd_data  <= 0;
            rd_valid <= 1'b0;
        end else begin
            rd_valid <= 1'b0;
            if (rd_en && !empty) begin
                rd_data  <= mem[rd_ptr];
                rd_ptr   <= rd_ptr + 1;
                rd_valid <= 1'b1;
            end
        end
    end

    // Pixel count tracker
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            count <= 0;
        end else begin
            case ({wr_en && !full, rd_en && !empty})
                2'b10: count <= count + 1;
                2'b01: count <= count - 1;
                default: count <= count;
            endcase
        end
    end

endmodule

