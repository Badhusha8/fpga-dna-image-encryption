// ============================================================
// Module: fsm_control
// Description: FSM coordinating the encryption pipeline.
//              States: IDLE -> LOAD -> ENCRYPT -> OUTPUT -> DONE
//              Controls line buffer read enable and pipeline flow.
// Author: Ibrahim Badhusha M H
// Project: FPGA-Based Secure Transmission of Biomedical Images
// ============================================================

module fsm_control #(
    parameter IMG_WIDTH  = 512,
    parameter IMG_HEIGHT = 512,
    parameter MODE_ENC   = 1'b0,    // 0 = encrypt, 1 = decrypt
    parameter MODE_DEC   = 1'b1
)(
    input  wire        clk,
    input  wire        rst_n,
    input  wire        start,           // pulse to begin processing
    input  wire        mode,            // 0=encrypt, 1=decrypt
    input  wire        buf_empty,       // line buffer empty flag
    input  wire [2:0]  line_count,      // complete rows in buffer
    input  wire        axis_s_tvalid,   // AXI slave has data
    input  wire        axis_m_tready,   // AXI master ready

    output reg         buf_rd_en,       // line buffer read enable
    output reg         enc_valid,       // signal to encryption pipeline
    output reg         dec_valid,       // signal to decryption pipeline
    output reg         processing,      // system busy flag
    output reg         done             // processing complete
);

    // FSM state encoding
    localparam IDLE    = 3'd0;
    localparam LOAD    = 3'd1;
    localparam ENCRYPT = 3'd2;
    localparam OUTPUT  = 3'd3;
    localparam DONE    = 3'd4;

    reg [2:0] state, next_state;

    // Pixel counter
    reg [19:0] pixel_count;   // 512*512 = 262144 pixels max
    localparam TOTAL_PIXELS = IMG_WIDTH * IMG_HEIGHT;

    // State register
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n)
            state <= IDLE;
        else
            state <= next_state;
    end

    // Next state logic
    always @(*) begin
        next_state = state;
        case (state)
            IDLE:
                if (start)
                    next_state = LOAD;

            LOAD:
                // Wait until at least 1 row is buffered
                if (line_count >= 1)
                    next_state = ENCRYPT;

            ENCRYPT:
                if (pixel_count >= TOTAL_PIXELS - 1)
                    next_state = OUTPUT;

            OUTPUT:
                if (axis_m_tready)
                    next_state = DONE;

            DONE:
                next_state = IDLE;

            default:
                next_state = IDLE;
        endcase
    end

    // Output logic and pixel counter
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            buf_rd_en   <= 1'b0;
            enc_valid   <= 1'b0;
            dec_valid   <= 1'b0;
            processing  <= 1'b0;
            done        <= 1'b0;
            pixel_count <= 0;
        end else begin
            // Default outputs
            buf_rd_en  <= 1'b0;
            enc_valid  <= 1'b0;
            dec_valid  <= 1'b0;
            done       <= 1'b0;

            case (state)
                IDLE: begin
                    processing  <= 1'b0;
                    pixel_count <= 0;
                end

                LOAD: begin
                    processing <= 1'b1;
                end

                ENCRYPT: begin
                    if (!buf_empty) begin
                        buf_rd_en <= 1'b1;
                        if (mode == MODE_ENC)
                            enc_valid <= 1'b1;
                        else
                            dec_valid <= 1'b1;
                        pixel_count <= pixel_count + 1;
                    end
                end

                OUTPUT: begin
                    // Pipeline draining — valid signals handled upstream
                end

                DONE: begin
                    done       <= 1'b1;
                    processing <= 1'b0;
                end
            endcase
        end
    end

endmodule

