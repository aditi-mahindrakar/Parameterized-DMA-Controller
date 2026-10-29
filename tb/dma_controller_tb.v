
`timescale 1ns/1ps

module dma_controller_tb;

    reg clk, reset, start;
    reg [7:0] src_addr, dst_addr, transfer_count;
    reg [31:0] rd_data;
    reg rd_ready, wr_ready;

    wire busy, done, error;
    wire rd_req, wr_req;
    wire [7:0] rd_addr, wr_addr;
    wire [31:0] wr_data;

    reg [31:0] memory [0:255];

    integer i;
    integer transfers;
    integer write_wait;

    // Device under test (DUT)
    dma_controller dut (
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

    // Generate a clock with a 10 ns period
    always #5 clk = ~clk;

    // Memory response model
    // Reads respond immediately; writes respond after two
    // falling clock edges.
    always @(negedge clk) begin
        if (reset) begin
            rd_ready  = 1'b0;
            wr_ready  = 1'b0;
            rd_data   = 32'd0;
            write_wait = 0;
        end else begin
            // Read response
            rd_ready = rd_req;

            if (rd_req)
                rd_data = memory[rd_addr];

            // Delayed write response
            if (!wr_req) begin
                wr_ready   = 1'b0;
                write_wait = 0;
            end else if (write_wait < 2) begin
                wr_ready   = 1'b0;
                write_wait = write_wait + 1;
            end else begin
                wr_ready = 1'b1;
            end
        end
    end

    // Record successful writes
    always @(posedge clk) begin
        if (reset) begin
            transfers <= 0;
        end else if (wr_req && wr_ready) begin
            memory[wr_addr] <= wr_data;
            transfers <= transfers + 1;

            $display("WRITE: address=%0d data=%h",
                     wr_addr, wr_data);
        end
    end

    // Main test sequence
    initial begin
        $dumpfile("sim/dma_controller.vcd");
        $dumpvars(0, dma_controller_tb);

        clk = 1'b0;
        reset = 1'b1;
        start = 1'b0;

        src_addr = 8'd10;
        dst_addr = 8'd100;
        transfer_count = 8'd3;

        rd_data = 32'd0;
        rd_ready = 1'b0;
        wr_ready = 1'b0;
        transfers = 0;
        write_wait = 0;

        // Initialize all memory locations
        for (i = 0; i < 256; i = i + 1)
            memory[i] = 32'h0;

        // Source data for the three-word transfer
        memory[10] = 32'hA1A1_0001;
        memory[11] = 32'hB2B2_0002;
        memory[12] = 32'hC3C3_0003;

        // Apply reset
        repeat (2) @(negedge clk);
        reset = 1'b0;

        // TEST 1: Transfer three words
        @(negedge clk);
        start = 1'b1;

        @(negedge clk);
        start = 1'b0;

        wait(done == 1'b1);
        #1;

        if (transfers == 3 &&
            memory[100] == 32'hA1A1_0001 &&
            memory[101] == 32'hB2B2_0002 &&
            memory[102] == 32'hC3C3_0003) begin
            $display("PASS: Three-word DMA transfer verified.");
        end else begin
            $display("FAIL: Three-word DMA transfer failed.");
            $display("Transfers=%0d", transfers);
        end

        // TEST 2: Reject a zero transfer count
        @(negedge clk);
        transfer_count = 8'd0;
        start = 1'b1;

        @(negedge clk);
        start = 1'b0;

        // Wait for the error pulse
        wait(error == 1'b1);
        #1;

        if (transfers == 3) begin
            $display("PASS: Zero transfer count rejected.");
        end else begin
            $display("FAIL: Unexpected write during zero-count test.");
        end

        // TEST 3: Transfer exactly one word
        @(negedge clk);
        src_addr = 8'd20;
        dst_addr = 8'd120;
        transfer_count = 8'd1;
        memory[20] = 32'hDEAD_BEEF;
        start = 1'b1;

        @(negedge clk);
        start = 1'b0;

        wait(done == 1'b1);
        #1;

        if (transfers == 4 &&
            memory[120] == 32'hDEAD_BEEF) begin
            $display("PASS: Single-word DMA transfer verified.");
        end else begin
            $display("FAIL: Single-word DMA transfer failed.");
            $display("Transfers=%0d, memory[120]=%h",
                     transfers, memory[120]);
        end

        $display("All requested tests completed.");
        $finish;
    end

    // Independent timeout watchdog
    initial begin
        #2000;
        $display("FAIL: Simulation timeout.");
        $finish;
    end

endmodule
