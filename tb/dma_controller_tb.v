
`timescale 1ns/1ps

module dma_controller_tb;

    reg clk;
    reg reset;
    reg start;

    reg [7:0] src_addr;
    reg [7:0] dst_addr;
    reg [7:0] transfer_count;

    reg [31:0] rd_data;
    reg rd_ready;
    reg wr_ready;

    wire busy;
    wire done;
    wire error;

    wire rd_req;
    wire [7:0] rd_addr;

    wire wr_req;
    wire [7:0] wr_addr;
    wire [31:0] wr_data;

    reg [31:0] memory [0:255];
    integer i;
    integer transfers;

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

    always #5 clk = ~clk;

    // Simple memory response model
    always @(negedge clk) begin
        if (reset) begin
            rd_ready = 0;
            wr_ready = 0;
            rd_data = 0;
        end else begin
            rd_ready = rd_req;
            wr_ready = wr_req;

            if (rd_req)
                rd_data = memory[rd_addr];
        end
    end

    // Record completed writes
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
        end

        $finish;
    end

    initial begin
        #2000;
        $display("FAIL: Simulation timeout.");
        $finish;
    end

endmodule

