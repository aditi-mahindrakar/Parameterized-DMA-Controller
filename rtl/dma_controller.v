`timescale 1ns/1ps

module dma_controller (
    input wire clk,
    input wire reset,
    input wire start,

    input wire [7:0] src_addr,
    input wire [7:0] dst_addr,
    input wire [7:0] transfer_count,

    output wire busy,
    output reg done,
    output reg error,

    output wire rd_req,
    output wire [7:0] rd_addr,
    input wire [31:0] rd_data,
    input wire rd_ready,

    output wire wr_req,
    output wire [7:0] wr_addr,
    output wire [31:0] wr_data,
    input wire wr_ready
);


    // FSM state definitions
    localparam IDLE  = 2'b00;
    localparam READ  = 2'b01;
    localparam WRITE = 2'b10;
    localparam DONE  = 2'b11;

    // Internal registers
    reg [1:0] state;
    reg [7:0] src_addr_reg;
    reg [7:0] dst_addr_reg;
    reg [7:0] remaining;
    reg [31:0] data_reg;

    // Continuous assignments
    assign busy = (state == READ) || (state == WRITE);
    assign rd_req = (state == READ);
    assign rd_addr = src_addr_reg;
    assign wr_req = (state == WRITE);
    assign wr_addr = dst_addr_reg;
    assign wr_data = data_reg;

    // Sequential FSM logic
    always @(posedge clk) begin
        if (reset) begin
            state        <= IDLE;
            src_addr_reg <= 8'd0;
            dst_addr_reg <= 8'd0;
            remaining    <= 8'd0;
            data_reg     <= 32'd0;
            done         <= 1'b0;
            error        <= 1'b0;
        end else begin
            done  <= 1'b0;
            error <= 1'b0;

            case (state)
                IDLE: begin
                    if (start) begin
                        if (transfer_count == 8'd0) begin
                            error <= 1'b1;
                        end else begin
                            src_addr_reg <= src_addr;
                            dst_addr_reg <= dst_addr;
                            remaining    <= transfer_count;
                            state        <= READ;
                        end
                    end
                end

                READ: begin
                    if (rd_req && rd_ready) begin
                        data_reg <= rd_data;
                        state    <= WRITE;
                    end
                end

                WRITE: begin
                    if (wr_req && wr_ready) begin
                        src_addr_reg <= src_addr_reg + 1'b1;
                        dst_addr_reg <= dst_addr_reg + 1'b1;
                        remaining    <= remaining - 1'b1;

                        if (remaining == 8'd1)
                            state <= DONE;
                        else
                            state <= READ;
                    end
                end

                DONE: begin
                    done  <= 1'b1;
                    state <= IDLE;
                end

                default: begin
                    state <= IDLE;
                end
            endcase
        end
    end

endmodule
