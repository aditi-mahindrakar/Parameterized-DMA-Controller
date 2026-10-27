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
    integer i, transfers, write_wait;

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

    // 10 ns clock period
    always #5 clk = ~clk;

    // Memory model: immediate reads, delayed writes
    always @(negedge clk) begin
        if (reset) begin
            rd_ready = 0;
            wr_ready = 0;
            rd_data = 0;
            write_wait = 0;
        end else begin
            rd_ready = rd_req;

            if (rd_req)
                rd_data = memory[rd_addr];

            if (!wr_req) begin
                wr_ready = 0;
                write_wait = 0;
            end else if (write_wait < 2) begin
                wr_ready = 0;
                write_wait = write_wait + 1;
            end else begin
                wr_ready = 1;
            end
        end
    end

    // Record accepted writes
    always @(posedge clk) begin
        if (!reset && wr_req && wr_ready) begin
            memory[wr_addr] <= wr_data;
            transfers <= transfers + 1;
            $display("WRITE: address=%0d data=%h",
                     wr_addr, wr_data);
        end
    end

    initial begin
        $dumpfile("sim/dma_controller.vcd");
        $dumpvars(0, dma_controller_tb);

        clk = 0;
        reset = 1;
        start = 0;
        src_addr = 8'd10;
        dst_addr = 8'd100;
        transfer_count = 8'd3;
        rd_data = 0;
        rd_ready = 0;
        wr_ready = 0;
        transfers = 0;
        write_wait = 0;

        for (i = 0; i < 256; i = i + 1)
            memory[i] = 32'h0;

        memory[10] = 32'hA1A1_0001;
        memory[11] = 32'hB2B2_0002;
        memory[12] = 32'hC3C3_0003;

        repeat (2) @(negedge clk);
        reset = 0;

        @(negedge clk);
        start = 1;

        @(negedge clk);
        start = 0;

        wait(done == 1'b1);
        #1;

        $display("Transfers completed: %0d", transfers);

        if (transfers == 3 &&
            memory[100] == 32'hA1A1_0001 &&
            memory[101] == 32'hB2B2_0002 &&
            memory[102] == 32'hC3C3_0003) begin
            $display("PASS: All three DMA transfers verified.");
        end else begin
            $display("FAIL: DMA transfer verification failed.");
            $display("memory[100]=%h", memory[100]);
            $display("memory[101]=%h", memory[101]);
            $display("memory[102]=%h", memory[102]);
        end

        // Test invalid transfer count: zero
        @(negedge clk);
        transfer_count = 8'd0;
        start = 1;

        @(negedge clk);
        start = 0;

        // Wait for the error pulse
        wait (error == 1'b1);
        #1;

        if (transfers == 3) begin
            $display("PASS: Zero transfer count rejected.");
        end else begin
            $display("FAIL: Unexpected write during zero-count test.");
        end

        $finish; 
    end

    initial begin
        #2000;
        $display("FAIL: Simulation timeout.");
        $finish;
    end

endmodule
