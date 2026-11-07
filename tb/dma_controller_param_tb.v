
`timescale 1ns/1ps

module dma_controller_param_tb;

    // Clock and reset
    reg clk;
    reg reset;
    reg start;

    // DMA inputs
    reg [15:0] src_addr;
    reg [15:0] dst_addr;
    reg [15:0] transfer_count;

    // DMA outputs
    wire busy;
    wire done;
    wire error;

    wire rd_req;
    wire [15:0] rd_addr;
    reg [63:0] rd_data;
    reg rd_ready;

    wire wr_req;
    wire [15:0] wr_addr;
    wire [63:0] wr_data;
    wire wr_ready;

    integer write_count;

    // Expected data
    localparam DATA1 = 64'hAAAA_BBBB_CCCC_DDDD;
    localparam DATA2 = 64'h1111_2222_3333_4444;

    // Instantiate parameterized DMA controller
    dma_controller #(
        .ADDR_WIDTH(16),
        .DATA_WIDTH(64),
        .COUNT_WIDTH(16)
    ) dut (
        .clk(clk),
        .reset(reset),
        .start(start),

        .src_addr(src_addr),
        .dst_addr(dst_addr),
        .transfer_count(transfer_count),

        .busy(busy),
        .done(done),
        .error(error),

        .rd_req(rd_req),
        .rd_addr(rd_addr),
        .rd_data(rd_data),
        .rd_ready(rd_ready),

        .wr_req(wr_req),
        .wr_addr(wr_addr),
        .wr_data(wr_data),
        .wr_ready(wr_ready)
    );

    // Clock generation: 10 ns period
    always #5 clk = ~clk;

    // Write side is always ready
    assign wr_ready = 1'b1;

    // Read response model
    always @(negedge clk) begin
        if (reset) begin
            rd_ready <= 1'b0;
            rd_data  <= 64'd0;
        end
        else if (rd_req) begin
            rd_ready <= 1'b1;

            case (rd_addr)
                16'h1234: rd_data <= DATA1;
                16'h1235: rd_data <= DATA2;
                default:  rd_data <= 64'd0;
            endcase
        end
        else begin
            rd_ready <= 1'b0;
        end
    end

    // Monitor accepted writes
    always @(posedge clk) begin
        if (reset) begin
            write_count = 0;
        end
        else if (wr_req && wr_ready) begin
            write_count = write_count + 1;

            $display(
                "WRITE: address=%h data=%h",
                wr_addr, wr_data
            );

            case (write_count)
                1: begin
                    if (wr_addr !== 16'hABCD ||
                        wr_data !== DATA1)
                        $fatal(1, "First write mismatch!");
                end

                2: begin
                    if (wr_addr !== 16'hABCE ||
                        wr_data !== DATA2)
                        $fatal(1, "Second write mismatch!");
                end

                default:
                    $fatal(1, "Unexpected extra write!");
            endcase
        end
    end

    // Main test sequence
    initial begin

        $dumpfile("sim/dma_param.vcd");
        $dumpvars(0, dma_controller_param_tb);

        clk = 0;
        reset = 1;
        start = 0;

        src_addr = 16'h1234;
        dst_addr = 16'hABCD;
        transfer_count = 16'd2;

        rd_data = 64'd0;
        rd_ready = 0;
        write_count = 0;

        // Apply reset
        repeat (2) @(negedge clk);
        reset = 0;

        // Start DMA transfer
        @(negedge clk);
        start = 1;

        @(negedge clk);
        start = 0;

        // Wait for DMA completion
        wait(done == 1'b1);
        #1;

        // Final checks
        if (write_count != 2)
            $fatal(1, "Expected two writes, got %0d", write_count);

        if (error !== 1'b0)
            $fatal(1, "Unexpected DMA error!");

        if (busy !== 1'b0)
            $fatal(1, "DMA still busy after completion!");

        $display("--------------------------------");
        $display("PASS: 16-bit address verified");
        $display("PASS: 64-bit data verified");
        $display("PASS: 16-bit transfer count verified");
        $display("PASS: Two-word parameterized DMA transfer");
        $display("--------------------------------");

        $finish;
    end

    // Simulation timeout
    initial begin
        #2000;
        $fatal(1, "Simulation timeout!");
    end

endmodule
