
`timescale 1ns/1ps

module dma_controller #(
    parameter ADDR_WIDTH  = 8,
    parameter DATA_WIDTH  = 32,
    parameter COUNT_WIDTH = 8
) (
    input wire clk,
    input wire reset,
    input wire start,

    input wire [ADDR_WIDTH-1:0] src_addr,
    input wire [ADDR_WIDTH-1:0] dst_addr,
    input wire [COUNT_WIDTH-1:0] transfer_count,

    output wire busy,
    output reg done,
    output reg error,

    output wire rd_req,
    output wire [ADDR_WIDTH-1:0] rd_addr,
    input wire [DATA_WIDTH-1:0] rd_data,
    input wire rd_ready,

    output wire wr_req,
    output wire [ADDR_WIDTH-1:0] wr_addr,
    output wire [DATA_WIDTH-1:0] wr_data,
    input wire wr_ready
);

    // FSM state definitions
    localparam IDLE  = 2'b00;
    localparam READ  = 2'b01;
    localparam WRITE = 2'b10;
    localparam DONE  = 2'b11;

    // Internal registers
    reg [1:0] state;

    reg [ADDR_WIDTH-1:0] src_addr_reg;
    reg [ADDR_WIDTH-1:0] dst_addr_reg;

    reg [COUNT_WIDTH-1:0] remaining;
    reg [DATA_WIDTH-1:0] data_reg;

    // Control and data assignments
    assign busy = (state == READ) || (state == WRITE);

    assign rd_req  = (state == READ);
    assign rd_addr = src_addr_reg;

    assign wr_req  = (state == WRITE);
    assign wr_addr = dst_addr_reg;
    assign wr_data = data_reg;

    // DMA controller FSM
    always @(posedge clk) begin
        if (reset) begin
            state        <= IDLE;
            src_addr_reg <= {ADDR_WIDTH{1'b0}};
            dst_addr_reg <= {ADDR_WIDTH{1'b0}};
            remaining    <= {COUNT_WIDTH{1'b0}};
            data_reg     <= {DATA_WIDTH{1'b0}};
            done         <= 1'b0;
            error        <= 1'b0;
        end else begin

            done  <= 1'b0;
            error <= 1'b0;

            case (state)

                // IDLE state
                IDLE: begin
                    if (start) begin
                        if (transfer_count == {COUNT_WIDTH{1'b0}}) begin
                            error <= 1'b1;
                        end else begin
                            src_addr_reg <= src_addr;
                            dst_addr_reg <= dst_addr;
                            remaining    <= transfer_count;
                            state        <= READ;
                        end
                    end
                end

                // READ state
                READ: begin
                    if (rd_req && rd_ready) begin
                        data_reg <= rd_data;
                        state    <= WRITE;
                    end
                end

                // WRITE state
                WRITE: begin
                    if (wr_req && wr_ready) begin
                        src_addr_reg <= src_addr_reg + 1'b1;
                        dst_addr_reg <= dst_addr_reg + 1'b1;
                        remaining    <= remaining - 1'b1;

                        if (remaining ==
                            {{(COUNT_WIDTH-1){1'b0}}, 1'b1})
                            state <= DONE;
                        else
                            state <= READ;
                    end
                end

                // DONE state
                DONE: begin
                    done  <= 1'b1;
                    state <= IDLE;
                end

                // Default recovery
                default: begin
                    state <= IDLE;
                end

            endcase
        end
    end

endmodule
