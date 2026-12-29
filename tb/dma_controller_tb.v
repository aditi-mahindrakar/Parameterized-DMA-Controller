
`timescale 1ns/1ps

module dma_controller_tb;

    // ==============================================
    // 1. DUT input signals
    // ==============================================

    reg clk;
    reg reset;
    reg start;

    reg [7:0] src_addr;
    reg [7:0] dst_addr;
    reg [7:0] transfer_count;

    reg [31:0] rd_data;
    reg rd_ready;
    reg wr_ready;


    // ==============================================
    // 2. DUT output signals
    // ==============================================

    wire busy;
    wire done;
    wire error;

    wire rd_req;
    wire [7:0] rd_addr;

    wire wr_req;
    wire [7:0] wr_addr;
    wire [31:0] wr_data;


    // ==============================================
    // 3. Testbench memory and counters
    // ==============================================

    reg [31:0] memory [0:255];

    integer i;
    integer transfers;
    integer write_wait;
    integer read_wait;

    // Maximum transfer count verification
    integer max_read_count;
    integer max_write_count;
    reg max_test_active;

    // Write protocol checker registers
    reg write_stalled;
    reg [7:0] stalled_addr;
    reg [31:0] stalled_data;

    // Read protocol checker registers
    reg read_stalled;
    reg [7:0] stalled_read_addr;


    // ==============================================
    // 4. Instantiate DMA controller
    // ==============================================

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


    // ==============================================
    // 5. Clock generation
    // ==============================================

    // Clock period = 10 ns
    // Clock frequency = 100 MHz

    always #5 clk = ~clk;


    // ==============================================
    // 6. Memory response model
    // ==============================================

    always @(negedge clk) begin

        if (reset) begin

            rd_ready = 1'b0;
            wr_ready = 1'b0;
            rd_data = 32'd0;

            read_wait = 0;
            write_wait = 0;

        end
        else begin

            // Delayed read response
            if (rd_req) begin

                if (read_wait < 3) begin

                    rd_ready = 1'b0;
                    read_wait = read_wait + 1;

                end
                else begin

                    rd_ready = 1'b1;
                    rd_data = memory[rd_addr];
                    read_wait = 0;

                end

            end
            else begin

                rd_ready = 1'b0;
                read_wait = 0;

            end

            // Delayed write response
            if (wr_req) begin

                if (write_wait < 2) begin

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
    // 7. Record completed writes
    // ==============================================

    always @(posedge clk) begin

        if (reset) begin

            transfers <= 0;

        end
        else if (wr_req && wr_ready) begin

            memory[wr_addr] <= wr_data;
            transfers <= transfers + 1;

            $display(
                "WRITE: address=%0d data=%h",
                wr_addr, wr_data
            );

        end

    end


    // ==============================================
    // 8. Initialize protocol checker registers
    // ==============================================

    initial begin

        write_stalled = 1'b0;
        stalled_addr = 8'd0;
        stalled_data = 32'd0;

        read_stalled = 1'b0;
        stalled_read_addr = 8'd0;

    end


    // ==============================================
    // 9. Write-side protocol checker
    // ==============================================

    always @(posedge clk) begin

        if (reset) begin

            write_stalled <= 1'b0;

        end
        else begin

            if (write_stalled) begin

                if (wr_req !== 1'b1 ||
                    wr_addr !== stalled_addr ||
                    wr_data !== stalled_data)

                    $fatal(1,
                        "FAIL: Write request/address/data changed during stall.");

            end

            write_stalled <= wr_req && !wr_ready;

            if (wr_req && !wr_ready) begin

                stalled_addr <= wr_addr;
                stalled_data <= wr_data;

            end

        end

    end


    // ==============================================
    // 10. Read-side protocol checker
    // ==============================================

    always @(posedge clk) begin

        if (reset) begin

            read_stalled <= 1'b0;

        end
        else begin

            if (read_stalled) begin

                if (rd_req !== 1'b1 ||
                    rd_addr !== stalled_read_addr)

                    $fatal(1,
                        "FAIL: Read request/address changed during stall.");

            end

            read_stalled <= rd_req && !rd_ready;

            if (rd_req && !rd_ready) begin

                stalled_read_addr <= rd_addr;

            end

        end

    end


    // ==============================================
    // 11. Maximum transfer count monitor
    // ==============================================

    always @(posedge clk) begin

        if (reset) begin

            max_read_count = 0;
            max_write_count = 0;

        end
        else if (max_test_active) begin

            // Verify every accepted read
            if (rd_req && rd_ready) begin

                if (max_read_count >= 255)
                    $fatal(1,
                        "FAIL: Unexpected extra read!");

                if (rd_addr !== max_read_count[7:0])
                    $fatal(1,
                        "FAIL: Read address mismatch at word %0d",
                        max_read_count);

                max_read_count = max_read_count + 1;

            end

            // Verify every accepted write
            if (wr_req && wr_ready) begin

                if (max_write_count >= 255)
                    $fatal(1,
                        "FAIL: Unexpected extra write!");

                if (wr_addr !== max_write_count[7:0])
                    $fatal(1,
                        "FAIL: Write address mismatch at word %0d",
                        max_write_count);

                if (wr_data !==
                    (32'hABCD_0000 + max_write_count))

                    $fatal(1,
                        "FAIL: Write data mismatch at word %0d",
                        max_write_count);

                max_write_count = max_write_count + 1;

            end

        end

    end


    // ==============================================
    // 12. Reusable testbench tasks
    // ==============================================

    // Configure and initiate a DMA transfer
    task start_transfer;

        input [7:0] source;
        input [7:0] destination;
        input [7:0] count;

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


    // Wait for DMA completion
    task wait_for_completion;

        begin

            wait(done == 1'b1);
            #1;

            if (busy !== 1'b0 ||
                error !== 1'b0)

                $fatal(1,
                    "FAIL: Incorrect DMA completion status!");

        end

    endtask


    // Verify memory contents
    task check_memory;

        input [7:0] address;
        input [31:0] expected_data;

        begin

            if (memory[address] !== expected_data)

                $fatal(1,
                    "FAIL: Memory[%0d] expected=%h actual=%h",
                    address,
                    expected_data,
                    memory[address]);

        end

    endtask


    // Verify completed write count
    task check_transfers;

        input integer expected_count;

        begin

            if (transfers !== expected_count)

                $fatal(1,
                    "FAIL: Expected %0d writes, got %0d",
                    expected_count,
                    transfers);

        end

    endtask


    // Verify DMA reset status
    task check_reset_status;

        begin

            if (busy !== 1'b0 ||
                rd_req !== 1'b0 ||
                wr_req !== 1'b0 ||
                done !== 1'b0 ||
                error !== 1'b0 ||
                transfers !== 0)

                $fatal(1,
                    "FAIL: Incorrect DMA reset status!");

        end

    endtask


    // ==============================================
    // 13. Main test sequence
    // ==============================================

    initial begin

        $dumpfile("sim/dma_controller.vcd");
        $dumpvars(0, dma_controller_tb);

        // Initialize signals
        clk = 1'b0;
        reset = 1'b1;
        start = 1'b0;

        src_addr = 8'd0;
        dst_addr = 8'd0;
        transfer_count = 8'd0;

        rd_data = 32'd0;
        rd_ready = 1'b0;
        wr_ready = 1'b0;

        transfers = 0;
        write_wait = 0;
        read_wait = 0;

        max_test_active = 1'b0;
        max_read_count = 0;
        max_write_count = 0;

        // Initialize memory
        for (i = 0; i < 256; i = i + 1)

            memory[i] = 32'h0000_0000;

        // Apply initial reset
        repeat (2) @(negedge clk);
        #1;
        reset = 1'b0;


        // ==========================================
        // TEST 1: Three-word DMA transfer
        // ==========================================

        memory[10] = 32'hA1A1_0001;
        memory[11] = 32'hB2B2_0002;
        memory[12] = 32'hC3C3_0003;

        start_transfer(8'd10, 8'd100, 8'd3);

        wait_for_completion;

        check_transfers(3);

        check_memory(8'd100, 32'hA1A1_0001);
        check_memory(8'd101, 32'hB2B2_0002);
        check_memory(8'd102, 32'hC3C3_0003);

        $display(
            "PASS: Three-word DMA transfer verified.");


        // ==========================================
        // TEST 2: Zero transfer count rejection
        // ==========================================

        start_transfer(8'd10, 8'd100, 8'd0);

        wait(error == 1'b1);
        #1;

        check_transfers(3);

        if (busy !== 1'b0 ||
            rd_req !== 1'b0 ||
            wr_req !== 1'b0 ||
            done !== 1'b0)

            $fatal(1,
                "FAIL: Incorrect zero-count rejection!");

        $display(
            "PASS: Zero transfer count rejected.");


        // ==========================================
        // TEST 3: Single-word DMA transfer
        // ==========================================

        memory[20] = 32'hDEAD_BEEF;

        start_transfer(8'd20, 8'd120, 8'd1);

        wait_for_completion;

        check_transfers(4);
        check_memory(8'd120, 32'hDEAD_BEEF);

        $display(
            "PASS: Single-word DMA transfer verified.");


        // ==========================================
        // TEST 4: Back-to-back DMA transfers
        // ==========================================

        memory[40] = 32'h1111_AAAA;
        memory[41] = 32'h2222_BBBB;

        memory[50] = 32'h3333_CCCC;
        memory[51] = 32'h4444_DDDD;

        // First transfer
        start_transfer(8'd40, 8'd140, 8'd2);

        wait_for_completion;

        check_transfers(6);

        check_memory(8'd140, 32'h1111_AAAA);
        check_memory(8'd141, 32'h2222_BBBB);

        $display(
            "PASS: First back-to-back DMA transfer verified.");

        // Second transfer without reset
        start_transfer(8'd50, 8'd150, 8'd2);

        wait_for_completion;

        check_transfers(8);

        check_memory(8'd150, 32'h3333_CCCC);
        check_memory(8'd151, 32'h4444_DDDD);

        $display(
            "PASS: Second back-to-back DMA transfer verified.");


        // ==========================================
        // TEST 5: Reset during READ state
        // ==========================================

        memory[30] = 32'h1234_5678;
        memory[130] = 32'd0;

        start_transfer(8'd30, 8'd130, 8'd2);

        wait(rd_req == 1'b1);

        @(negedge clk);
        #1;
        reset = 1'b1;

        @(posedge clk);
        #1;

        check_reset_status;
        check_memory(8'd130, 32'd0);

        $display(
            "PASS: Reset successfully aborted active DMA transfer.");

        @(negedge clk);
        #1;
        reset = 1'b0;


        // ==========================================
        // TEST 6: Start assertion while DMA is busy
        // ==========================================

        memory[60] = 32'hAAAA_0001;
        memory[61] = 32'hBBBB_0002;
        memory[62] = 32'hCCCC_0003;

        memory[70] = 32'hDEAD_BEEF;
        memory[170] = 32'd0;

        // Start original transfer
        start_transfer(8'd60, 8'd160, 8'd3);

        wait(busy == 1'b1);

        // Attempt another transfer while busy
        start_transfer(8'd70, 8'd170, 8'd1);

        wait_for_completion;

        // Check for unexpected second transfer
        repeat (20) @(negedge clk);

        check_transfers(3);

        check_memory(8'd160, 32'hAAAA_0001);
        check_memory(8'd161, 32'hBBBB_0002);
        check_memory(8'd162, 32'hCCCC_0003);
        check_memory(8'd170, 32'd0);

        if (busy !== 1'b0 ||
            rd_req !== 1'b0 ||
            wr_req !== 1'b0 ||
            done !== 1'b0 ||
            error !== 1'b0)

            $fatal(1,
                "FAIL: Unexpected activity after busy-start test!");

        $display(
            "PASS: Start assertion while busy correctly ignored.");


        // ==========================================
        // TEST 7: Reset during WRITE state
        // ==========================================

        memory[80] = 32'hABCD_1234;
        memory[180] = 32'd0;

        start_transfer(8'd80, 8'd180, 8'd1);

        wait(wr_req == 1'b1);

        // Assert reset before write handshake
        @(negedge clk);
        #1;
        reset = 1'b1;

        @(posedge clk);
        #1;

        check_reset_status;
        check_memory(8'd180, 32'd0);

        $display(
            "PASS: Reset during WRITE state verified.");

        @(negedge clk);
        #1;
        reset = 1'b0;


        // ==========================================
        // TEST 8: Successful transfer after reset
        // ==========================================

        memory[90] = 32'h1234_ABCD;
        memory[91] = 32'h5678_EF01;

        memory[190] = 32'd0;
        memory[191] = 32'd0;

        start_transfer(8'd90, 8'd190, 8'd2);

        wait_for_completion;

        check_transfers(2);

        check_memory(8'd190, 32'h1234_ABCD);
        check_memory(8'd191, 32'h5678_EF01);

        // Ensure previously aborted write did not occur
        check_memory(8'd180, 32'd0);

        $display(
            "PASS: Successful DMA transfer after reset.");


        // ==========================================
        // TEST 9: Source address wraparound
        // ==========================================

        memory[254] = 32'hAAAA_1111;
        memory[255] = 32'hBBBB_2222;
        memory[0]   = 32'hCCCC_3333;
        memory[1]   = 32'hDDDD_4444;

        memory[200] = 32'd0;
        memory[201] = 32'd0;
        memory[202] = 32'd0;
        memory[203] = 32'd0;

        start_transfer(8'd254, 8'd200, 8'd4);

        wait_for_completion;

        check_transfers(6);

        check_memory(8'd200, 32'hAAAA_1111);
        check_memory(8'd201, 32'hBBBB_2222);
        check_memory(8'd202, 32'hCCCC_3333);
        check_memory(8'd203, 32'hDDDD_4444);

        $display(
            "PASS: Source address wraparound verified.");


        // ==========================================
        // TEST 10: Destination address wraparound
        // ==========================================

        memory[210] = 32'h1111_AAAA;
        memory[211] = 32'h2222_BBBB;
        memory[212] = 32'h3333_CCCC;
        memory[213] = 32'h4444_DDDD;

        memory[254] = 32'd0;
        memory[255] = 32'd0;
        memory[0]   = 32'd0;
        memory[1]   = 32'd0;

        start_transfer(8'd210, 8'd254, 8'd4);

        wait_for_completion;

        check_transfers(10);

        check_memory(8'd254, 32'h1111_AAAA);
        check_memory(8'd255, 32'h2222_BBBB);
        check_memory(8'd0,   32'h3333_CCCC);
        check_memory(8'd1,   32'h4444_DDDD);

        $display(
            "PASS: Destination address wraparound verified.");


        // ==========================================
        // TEST 11: Maximum default transfer count
        // ==========================================

        $display("--------------------------------");
        $display("Starting 255-word DMA transfer");
        $display("--------------------------------");

        // Reset DMA and transaction counters
        @(negedge clk);
        #1;
        reset = 1'b1;

        repeat (2) @(negedge clk);
        #1;
        reset = 1'b0;

        // Initialize all 256 memory locations
        for (i = 0; i < 256; i = i + 1) begin

            memory[i] = 32'hABCD_0000 + i;

        end

        // Enable maximum-count transaction monitor
        max_test_active = 1'b1;

        // Start maximum supported transfer
        start_transfer(8'd0, 8'd0, 8'd255);

        wait_for_completion;

        // Verify accepted read count
        if (max_read_count !== 255)

            $fatal(1,
                "FAIL: Expected 255 reads, got %0d",
                max_read_count);

        // Verify accepted write count
        if (max_write_count !== 255)

            $fatal(1,
                "FAIL: Expected 255 writes, got %0d",
                max_write_count);

        check_transfers(255);

        // Verify complete memory integrity
        for (i = 0; i < 256; i = i + 1) begin

            if (memory[i] !==
                (32'hABCD_0000 + i))

                $fatal(1,
                    "FAIL: Memory data mismatch at address %0d",
                    i);

        end

        // Check for unexpected activity
        repeat (10) @(negedge clk);

        if (max_read_count !== 255 ||
            max_write_count !== 255 ||
            transfers !== 255 ||
            busy !== 1'b0 ||
            rd_req !== 1'b0 ||
            wr_req !== 1'b0 ||
            done !== 1'b0 ||
            error !== 1'b0)

            $fatal(1,
                "FAIL: Unexpected activity after completion!");

        // Disable maximum-count monitor
        max_test_active = 1'b0;

        $display("--------------------------------");
        $display("PASS: All 255 read addresses verified");
        $display("PASS: All 255 write addresses verified");
        $display("PASS: All 255 data words verified");
        $display("PASS: Maximum 8-bit transfer count verified");
        $display("PASS: No unexpected extra transactions");
        $display("PASS: 255-word DMA transfer completed");
        $display("--------------------------------");


        // ==========================================
        // Final verification summary
        // ==========================================

        $display("================================");
        $display("ALL DEFAULT DMA TESTS PASSED");
        $display("All requested tests completed.");
        $display("================================");

        $finish;

    end


    // ==============================================
    // 14. Simulation timeout
    // ==============================================

    initial begin

        #50000;

        $fatal(1, "FAIL: Simulation timeout.");

    end

endmodule



