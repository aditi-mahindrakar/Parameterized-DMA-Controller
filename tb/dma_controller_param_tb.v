
`timescale 1ns/1ps

module dma_controller_param_tb;

    // ==============================================
    // 1. Signal declarations
    // ==============================================

    reg clk;
    reg reset;
    reg start;

    reg [15:0] src_addr;
    reg [15:0] dst_addr;
    reg [15:0] transfer_count;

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
    reg wr_ready;


    // ==============================================
    // 2. Transaction counters and configuration
    // ==============================================

    integer read_count;
    integer write_count;
    integer test_mode;

    integer read_wait;
    integer write_wait;

    integer read_delay;
    integer write_delay;

    // Total stalled clock cycles
    integer read_stall_cycles;
    integer write_stall_cycles;

    // Track which delay values were exercised
    reg [7:0] read_delay_seen;
    reg [7:0] write_delay_seen;

    // Deterministic pseudo-random generator states
    reg [15:0] read_lfsr;
    reg [15:0] write_lfsr;

    // Expected data for original two-word test
    localparam [63:0] DATA1 = 64'hAAAA_BBBB_CCCC_DDDD;
    localparam [63:0] DATA2 = 64'h1111_2222_3333_4444;

    // Configuration for extended transfer tests
    localparam LONG_COUNT = 300;

    localparam [15:0] LONG_SRC = 16'h2000;
    localparam [15:0] LONG_DST = 16'h4000;

    localparam [63:0] DATA_BASE =
        64'hABCD_1234_5678_0000;

    // Read protocol checker registers
    reg read_stalled;
    reg [15:0] stalled_read_addr;

    // Write protocol checker registers
    reg write_stalled;
    reg [15:0] stalled_write_addr;
    reg [63:0] stalled_write_data;


    // ==============================================
    // 3. Instantiate parameterized DMA controller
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
    // 4. Clock generation
    // ==============================================

    // Clock period = 10 ns
    // Clock frequency = 100 MHz

    always #5 clk = ~clk;


    // ==============================================
    // 5. Pseudo-random delay generator
    // ==============================================

    // 16-bit linear feedback shift register
    function [15:0] next_lfsr;

        input [15:0] current;

        begin

            next_lfsr = {
                current[14:0],
                current[15] ^
                current[13] ^
                current[12] ^
                current[10]
            };

        end

    endfunction


    // ==============================================
    // 6. Read and write response model
    // ==============================================

    always @(negedge clk) begin

        if (reset) begin

            rd_ready = 1'b0;
            wr_ready = 1'b0;
            rd_data = 64'd0;

            read_wait = 0;
            write_wait = 0;

            read_delay = 0;
            write_delay = 0;

            // Fixed seeds for reproducible results
            read_lfsr = 16'hACE1;
            write_lfsr = 16'hBEEF;

            read_delay_seen = 8'd0;
            write_delay_seen = 8'd0;

        end
        else begin

            // ======================================
            // Read response
            // ======================================

            if (rd_req) begin

                // Select delay for a new transaction
                if (read_wait == 0) begin

                    if (test_mode == 2) begin

                        read_delay = read_lfsr[2:0];

                        read_delay_seen[read_delay] = 1'b1;

                        read_lfsr = next_lfsr(read_lfsr);

                    end
                    else begin

                        read_delay = 0;

                    end

                end

                // Insert read wait cycles
                if (read_wait < read_delay) begin

                    rd_ready = 1'b0;
                    read_wait = read_wait + 1;

                end
                else begin

                    rd_ready = 1'b1;

                    // Original two-word transfer
                    if (test_mode == 0) begin

                        case (rd_addr)

                            16'h1234: rd_data = DATA1;
                            16'h1235: rd_data = DATA2;

                            default:
                                $fatal(1,
                                    "Unexpected source address!");

                        endcase

                    end

                    // Extended transfer tests
                    else begin

                        if (rd_addr >= LONG_SRC &&
                            rd_addr < LONG_SRC + LONG_COUNT)

                            rd_data = DATA_BASE +
                                      (rd_addr - LONG_SRC);

                        else
                            $fatal(1,
                                "Unexpected source address: %h",
                                rd_addr);

                    end

                    read_wait = 0;

                end

            end
            else begin

                rd_ready = 1'b0;
                read_wait = 0;

            end


            // ======================================
            // Write response
            // ======================================

            if (wr_req) begin

                // Select delay for a new transaction
                if (write_wait == 0) begin

                    if (test_mode == 2) begin

                        write_delay = write_lfsr[2:0];

                        write_delay_seen[write_delay] = 1'b1;

                        write_lfsr = next_lfsr(write_lfsr);

                    end
                    else begin

                        write_delay = 0;

                    end

                end

                // Insert write wait cycles
                if (write_wait < write_delay) begin

                    wr_ready = 1'b0;
                    write_wait = write_wait + 1;

                end
                else begin

                    wr_ready = 1'b1;
                    write_wait = 0;

                end

            end
            else begin

                wr_ready = 1'b0;
                write_wait = 0;

            end

        end

    end


    // ==============================================
    // 7. Monitor accepted read transactions
    // ==============================================

    always @(posedge clk) begin

        if (reset) begin

            read_count = 0;
            read_stall_cycles = 0;

        end
        else begin

            // Count stalled clock cycles
            if (rd_req && !rd_ready)

                read_stall_cycles = read_stall_cycles + 1;

            // Check accepted read transactions
            if (rd_req && rd_ready) begin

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
                            $fatal(1,
                                "Unexpected extra read!");

                    endcase

                end
                else begin

                    if (read_count >= LONG_COUNT)
                        $fatal(1,
                            "Unexpected extra read!");

                    if (rd_addr !==
                        (LONG_SRC + 16'(read_count)))

                        $fatal(1,
                            "Read address mismatch at word %0d",
                            read_count + 1);

                end

                read_count = read_count + 1;

            end

        end

    end


    // ==============================================
    // 8. Monitor accepted write transactions
    // ==============================================

    always @(posedge clk) begin

        if (reset) begin

            write_count = 0;
            write_stall_cycles = 0;

        end
        else begin

            // Count stalled clock cycles
            if (wr_req && !wr_ready)

                write_stall_cycles = write_stall_cycles + 1;

            // Check accepted write transactions
            if (wr_req && wr_ready) begin

                write_count = write_count + 1;

                // Original two-word test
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
                            $fatal(1,
                                "Unexpected extra write!");

                    endcase

                end

                // Extended transfer tests
                else begin

                    if (write_count > LONG_COUNT)

                        $fatal(1,
                            "Unexpected extra write!");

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

                    // Display selected transactions
                    if (write_count == 1 ||
                        write_count % 50 == 0)

                        $display(
                            "WRITE %0d: address=%h data=%h",
                            write_count,
                            wr_addr,
                            wr_data
                        );

                end

            end

        end

    end


    // ==============================================
    // 9. Read-side protocol checker
    // ==============================================

    always @(posedge clk) begin

        if (reset) begin

            read_stalled <= 1'b0;
            stalled_read_addr <= 16'd0;

        end
        else begin

            if (read_stalled) begin

                if (rd_req !== 1'b1 ||
                    rd_addr !== stalled_read_addr)

                    $fatal(1,
                        "FAIL: Read request/address changed during stall!");

            end

            read_stalled <= rd_req && !rd_ready;

            if (rd_req && !rd_ready)

                stalled_read_addr <= rd_addr;

        end

    end


    // ==============================================
    // 10. Write-side protocol checker
    // ==============================================

    always @(posedge clk) begin

        if (reset) begin

            write_stalled <= 1'b0;
            stalled_write_addr <= 16'd0;
            stalled_write_data <= 64'd0;

        end
        else begin

            if (write_stalled) begin

                if (wr_req !== 1'b1 ||
                    wr_addr !== stalled_write_addr ||
                    wr_data !== stalled_write_data)

                    $fatal(1,
                        "FAIL: Write request/address/data changed during stall!");

            end

            write_stalled <= wr_req && !wr_ready;

            if (wr_req && !wr_ready) begin

                stalled_write_addr <= wr_addr;
                stalled_write_data <= wr_data;

            end

        end

    end


    // ==============================================
    // 11. Reusable testbench tasks
    // ==============================================

    // Reset DMA and select test mode
    task reset_dma;

        input integer mode;

        begin

            @(negedge clk);
            #1;

            reset = 1'b1;
            start = 1'b0;

            repeat (2) @(negedge clk);
            #1;

            test_mode = mode;
            reset = 1'b0;

        end

    endtask


    // Configure and initiate DMA transfer
    task start_transfer;

        input [15:0] source;
        input [15:0] destination;
        input [15:0] count;

        begin

            @(negedge clk);

            src_addr = source;
            dst_addr = destination;
            transfer_count = count;

            start = 1'b1;

            @(negedge clk);
            start = 1'b0;

        end

    endtask


    // Verify successful transfer completion
    task check_completion;

        input integer expected_count;

        begin

            wait(done == 1'b1);
            #1;

            if (read_count !== expected_count)

                $fatal(1,
                    "Expected %0d reads, got %0d",
                    expected_count,
                    read_count);

            if (write_count !== expected_count)

                $fatal(1,
                    "Expected %0d writes, got %0d",
                    expected_count,
                    write_count);

            if (busy !== 1'b0 ||
                error !== 1'b0)

                $fatal(1,
                    "Incorrect DMA completion status!");

            // Check for unexpected activity
            repeat (10) @(negedge clk);

            if (read_count !== expected_count ||
                write_count !== expected_count ||
                busy !== 1'b0 ||
                rd_req !== 1'b0 ||
                wr_req !== 1'b0 ||
                done !== 1'b0 ||
                error !== 1'b0)

                $fatal(1,
                    "Unexpected activity after completion!");

        end

    endtask


    // ==============================================
    // 12. Main test sequence
    // ==============================================

    initial begin

        $dumpfile("sim/dma_param.vcd");
        $dumpvars(0, dma_controller_param_tb);

        // Initialize signals
        clk = 1'b0;
        reset = 1'b1;
        start = 1'b0;

        src_addr = 16'd0;
        dst_addr = 16'd0;
        transfer_count = 16'd0;

        rd_data = 64'd0;
        rd_ready = 1'b0;
        wr_ready = 1'b0;

        read_count = 0;
        write_count = 0;

        read_wait = 0;
        write_wait = 0;

        read_delay = 0;
        write_delay = 0;

        read_stall_cycles = 0;
        write_stall_cycles = 0;

        read_delay_seen = 8'd0;
        write_delay_seen = 8'd0;

        read_lfsr = 16'hACE1;
        write_lfsr = 16'hBEEF;

        read_stalled = 1'b0;
        stalled_read_addr = 16'd0;

        write_stalled = 1'b0;
        stalled_write_addr = 16'd0;
        stalled_write_data = 64'd0;

        test_mode = 0;


        // ==========================================
        // TEST 1: Two-word parameterized transfer
        // ==========================================

        $display("--------------------------------");
        $display("Starting two-word DMA transfer");
        $display("--------------------------------");

        reset_dma(0);

        start_transfer(
            16'h1234,
            16'hABCD,
            16'd2
        );

        check_completion(2);

        if (read_stall_cycles !== 0 ||
            write_stall_cycles !== 0)

            $fatal(1,
                "Unexpected stalls in immediate-ready test!");

        $display("--------------------------------");
        $display("PASS: 16-bit address verified");
        $display("PASS: 64-bit data verified");
        $display("PASS: Two-word parameterized DMA transfer");
        $display("--------------------------------");


        // ==========================================
        // TEST 2: 300-word parameterized transfer
        // ==========================================

        $display("--------------------------------");
        $display("Starting 300-word DMA transfer");
        $display("--------------------------------");

        reset_dma(1);

        start_transfer(
            LONG_SRC,
            LONG_DST,
            16'd300
        );

        check_completion(LONG_COUNT);

        if (read_stall_cycles !== 0 ||
            write_stall_cycles !== 0)

            $fatal(1,
                "Unexpected stalls in immediate-ready test!");

        $display("--------------------------------");
        $display("PASS: All 300 read addresses verified");
        $display("PASS: All 300 write addresses verified");
        $display("PASS: All 300 data words verified");
        $display("PASS: Transfer count greater than 255");
        $display("PASS: 300-word DMA transfer completed");
        $display("--------------------------------");


        // ==========================================
        // TEST 3: Variable read and write delays
        // ==========================================

        $display("--------------------------------");
        $display("Starting variable-delay DMA transfer");
        $display("--------------------------------");

        reset_dma(2);

        start_transfer(
            LONG_SRC,
            LONG_DST,
            16'd300
        );

        check_completion(LONG_COUNT);

        // Ensure actual read stalls occurred
        if (read_stall_cycles <= 0)

            $fatal(1,
                "FAIL: No read stalls exercised!");

        // Ensure actual write stalls occurred
        if (write_stall_cycles <= 0)

            $fatal(1,
                "FAIL: No write stalls exercised!");

        // Verify all eight read delay values occurred
        if (read_delay_seen !== 8'hFF)

            $fatal(1,
                "FAIL: Incomplete read delay coverage: %b",
                read_delay_seen);

        // Verify all eight write delay values occurred
        if (write_delay_seen !== 8'hFF)

            $fatal(1,
                "FAIL: Incomplete write delay coverage: %b",
                write_delay_seen);

        $display("--------------------------------");

        $display(
            "Total read stall cycles  = %0d",
            read_stall_cycles
        );

        $display(
            "Total write stall cycles = %0d",
            write_stall_cycles
        );

        $display(
            "Read delay coverage      = %b",
            read_delay_seen
        );

        $display(
            "Write delay coverage     = %b",
            write_delay_seen
        );

        $display("--------------------------------");

        $display("PASS: Variable read latency verified");
        $display("PASS: Variable write latency verified");
        $display("PASS: All read delays from 0 to 7 exercised");
        $display("PASS: All write delays from 0 to 7 exercised");
        $display("PASS: Read-side protocol stability verified");
        $display("PASS: Write-side protocol stability verified");
        $display("PASS: All 300 read addresses verified");
        $display("PASS: All 300 write addresses verified");
        $display("PASS: All 300 data words verified");
        $display("PASS: No unexpected extra transactions");
        $display("PASS: Variable-delay DMA transfer completed");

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
    // 13. Simulation timeout
    // ==============================================

    initial begin

        #100000;

        $fatal(1, "FAIL: Simulation timeout!");

    end

endmodule
