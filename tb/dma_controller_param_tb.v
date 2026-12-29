
`timescale 1ns/1ps

module dma_controller_param_tb;

    // ==============================================
    // Signal declarations
    // ==============================================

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

    // Read interface
    wire rd_req;
    wire [15:0] rd_addr;
    reg [63:0] rd_data;
    reg rd_ready;

    // Write interface
    wire wr_req;
    wire [15:0] wr_addr;
    wire [63:0] wr_data;
    wire wr_ready;

    // Transaction counters and test selection
    integer write_count;
    integer read_count;
    integer test_mode;

    // Expected data for two-word transfer
    localparam [63:0] DATA1 = 64'hAAAA_BBBB_CCCC_DDDD;
    localparam [63:0] DATA2 = 64'h1111_2222_3333_4444;

    // Configuration for 300-word transfer
    localparam LONG_COUNT = 300;
    localparam [15:0] LONG_SRC = 16'h2000;
    localparam [15:0] LONG_DST = 16'h4000;
    localparam [63:0] DATA_BASE = 64'hABCD_1234_5678_0000;


    // ==============================================
    // Instantiate parameterized DMA controller
    // ==============================================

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


    // ==============================================
    // Clock generation
    // ==============================================

    // Clock period = 10 ns
    // Clock frequency = 100 MHz
    always #5 clk = ~clk;


    // ==============================================
    // Write response model
    // ==============================================

    // Write side is always ready
    assign wr_ready = 1'b1;


    // ==============================================
    // Read response model
    // ==============================================

    always @(negedge clk) begin

        if (reset) begin

            rd_ready <= 1'b0;
            rd_data  <= 64'd0;

        end
        else if (rd_req) begin

            rd_ready <= 1'b1;

            // Original two-word transfer
            if (test_mode == 0) begin

                case (rd_addr)

                    16'h1234: rd_data <= DATA1;
                    16'h1235: rd_data <= DATA2;

                    default:
                        $fatal(1,
                            "Unexpected source address in two-word test!");

                endcase

            end

            // Extended 300-word transfer
            else if (test_mode == 1) begin

                if (rd_addr >= LONG_SRC &&
                    rd_addr < LONG_SRC + LONG_COUNT)

                    rd_data <= DATA_BASE +
                               (rd_addr - LONG_SRC);

                else
                    $fatal(1,
                        "Unexpected source address: %h",
                        rd_addr);

            end

        end
        else begin

            rd_ready <= 1'b0;

        end

    end


    // ==============================================
    // Monitor accepted read transactions
    // ==============================================

    always @(posedge clk) begin

        if (reset) begin

            read_count = 0;

        end
        else if (rd_req && rd_ready) begin

            // Check original two-word transfer
            if (test_mode == 0) begin

                case (read_count)

                    0: begin
                        if (rd_addr !== 16'h1234)
                            $fatal(1,
                                "First read address mismatch!");
                    end

                    1: begin
                        if (rd_addr !== 16'h1235)
                            $fatal(1,
                                "Second read address mismatch!");
                    end

                    default:
                        $fatal(1, "Unexpected extra read!");

                endcase

            end

            // Check extended 300-word transfer
            else if (test_mode == 1) begin

                if (read_count >= LONG_COUNT)
                    $fatal(1, "Unexpected extra read!");

                if (rd_addr !==
                    (LONG_SRC + 16'(read_count)))

                    $fatal(1,
                        "Read address mismatch at word %0d",
                        read_count + 1);

            end

            read_count = read_count + 1;

        end

    end


    // ==============================================
    // Monitor accepted write transactions
    // ==============================================

    always @(posedge clk) begin

        if (reset) begin

            write_count = 0;

        end
        else if (wr_req && wr_ready) begin

            write_count = write_count + 1;

            // Check original two-word transfer
            if (test_mode == 0) begin

                $display(
                    "WRITE: address=%h data=%h",
                    wr_addr, wr_data
                );

                case (write_count)

                    1: begin

                        if (wr_addr !== 16'hABCD ||
                            wr_data !== DATA1)

                            $fatal(1,
                                "First write mismatch!");

                    end

                    2: begin

                        if (wr_addr !== 16'hABCE ||
                            wr_data !== DATA2)

                            $fatal(1,
                                "Second write mismatch!");

                    end

                    default:
                        $fatal(1, "Unexpected extra write!");

                endcase

            end

            // Check extended 300-word transfer
            else if (test_mode == 1) begin

                if (write_count > LONG_COUNT)
                    $fatal(1, "Unexpected extra write!");

                // Verify destination address
                if (wr_addr !==
                    (LONG_DST + 16'(write_count - 1)))

                    $fatal(1,
                        "Write address mismatch at word %0d",
                        write_count);

                // Verify 64-bit data integrity
                if (wr_data !==
                    (DATA_BASE + (write_count - 1)))

                    $fatal(1,
                        "Write data mismatch at word %0d",
                        write_count);

                // Display first and every 50th transaction
                if (write_count == 1 ||
                    write_count % 50 == 0)

                    $display(
                        "WRITE %0d: address=%h data=%h",
                        write_count, wr_addr, wr_data
                    );

            end

        end

    end


    // ==============================================
    // Main test sequence
    // ==============================================

    initial begin

        // Generate waveform file
        $dumpfile("sim/dma_param.vcd");
        $dumpvars(0, dma_controller_param_tb);

        // Initialize signals
        clk = 0;
        reset = 1;
        start = 0;

        src_addr = 16'h1234;
        dst_addr = 16'hABCD;
        transfer_count = 16'd2;

        rd_data = 64'd0;
        rd_ready = 0;

        write_count = 0;
        read_count = 0;
        test_mode = 0;


        // ==========================================
        // TEST 1: Two-word parameterized DMA transfer
        // ==========================================

        $display("--------------------------------");
        $display("Starting two-word DMA transfer");
        $display("--------------------------------");

        // Apply reset
        repeat (2) @(negedge clk);
        #1;
        reset = 0;

        // Start DMA transfer
        @(negedge clk);
        start = 1;

        @(negedge clk);
        start = 0;

        // Wait for completion
        wait(done == 1'b1);
        #1;

        // Verify transaction counts
        if (read_count !== 2)
            $fatal(1,
                "Expected two reads, got %0d",
                read_count);

        if (write_count !== 2)
            $fatal(1,
                "Expected two writes, got %0d",
                write_count);

        // Verify completion status
        if (error !== 1'b0)
            $fatal(1, "Unexpected DMA error!");

        if (busy !== 1'b0)
            $fatal(1,
                "DMA still busy after completion!");

        // Check for unexpected activity
        repeat (5) @(negedge clk);

        if (read_count !== 2 ||
            write_count !== 2 ||
            busy !== 1'b0 ||
            rd_req !== 1'b0 ||
            wr_req !== 1'b0 ||
            done !== 1'b0 ||
            error !== 1'b0)

            $fatal(1,
                "Unexpected activity after two-word transfer!");

        $display("--------------------------------");
        $display("PASS: 16-bit address verified");
        $display("PASS: 64-bit data verified");
        $display("PASS: Two-word parameterized DMA transfer");
        $display("--------------------------------");


        // ==========================================
        // TEST 2: 300-word parameterized DMA transfer
        // ==========================================

        $display("--------------------------------");
        $display("Starting 300-word DMA transfer");
        $display("--------------------------------");

        // Reset DMA and transaction counters
        @(negedge clk);
        #1;
        reset = 1'b1;

        repeat (2) @(negedge clk);
        #1;

        // Select extended transfer test
        test_mode = 1;
        reset = 1'b0;

        // Configure 300-word transfer
        @(negedge clk);

        src_addr = LONG_SRC;
        dst_addr = LONG_DST;
        transfer_count = 16'd300;
        start = 1'b1;

        @(negedge clk);
        start = 1'b0;

        // Wait for transfer completion
        wait(done == 1'b1);
        #1;

        // Verify total accepted reads
        if (read_count !== LONG_COUNT)

            $fatal(1,
                "Expected 300 reads, got %0d",
                read_count);

        // Verify total accepted writes
        if (write_count !== LONG_COUNT)

            $fatal(1,
                "Expected 300 writes, got %0d",
                write_count);

        // Verify completion status
        if (busy !== 1'b0 ||
            error !== 1'b0)

            $fatal(1,
                "Incorrect DMA completion status!");

        // Check for unexpected activity after completion
        repeat (5) @(negedge clk);

        if (read_count !== LONG_COUNT ||
            write_count !== LONG_COUNT ||
            busy !== 1'b0 ||
            rd_req !== 1'b0 ||
            wr_req !== 1'b0 ||
            done !== 1'b0 ||
            error !== 1'b0)

            $fatal(1,
                "Unexpected activity after completion!");

        // Display successful verification results
        $display("--------------------------------");
        $display("PASS: All 300 read addresses verified");
        $display("PASS: All 300 write addresses verified");
        $display("PASS: All 300 data words verified");
        $display("PASS: Transfer count greater than 255");
        $display("PASS: 16-bit transfer count operation verified above 255");
        $display("PASS: 300-word DMA transfer completed");
        $display("--------------------------------");


        // ==========================================
        // Final verification summary
        // ==========================================

        $display("================================");
        $display("ALL PARAMETERIZED DMA TESTS PASSED");
        $display("================================");

        $finish;

    end


    // ==============================================
    // Simulation timeout
    // ==============================================

    initial begin

        #50000;

        $fatal(1, "Simulation timeout!");

    end

endmodule

