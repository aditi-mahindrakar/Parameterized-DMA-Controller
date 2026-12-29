


`timescale 1ns/1ps

module dma_controller_tb;

    // --------------------------------------------------
    // 1. DUT input signals
    // --------------------------------------------------
    reg clk;
    reg reset;
    reg start;

    reg [7:0] src_addr;
    reg [7:0] dst_addr;
    reg [7:0] transfer_count;

    reg [31:0] rd_data;
    reg rd_ready;
    reg wr_ready;

    // --------------------------------------------------
    // 2. DUT output signals
    // --------------------------------------------------
    wire busy;
    wire done;
    wire error;

    wire rd_req;
    wire [7:0] rd_addr;

    wire wr_req;
    wire [7:0] wr_addr;
    wire [31:0] wr_data;

    // --------------------------------------------------
    // 3. Testbench memory and counters
    // --------------------------------------------------
    reg [31:0] memory [0:255];

    integer i;
    integer transfers;
    integer write_wait;
    integer read_wait;

    // Write protocol checker registers
    reg write_stalled;
    reg [7:0] stalled_addr;
    reg [31:0] stalled_data;

    // Read protocol checker registers
    reg read_stalled;
    reg [7:0] stalled_read_addr;

    // --------------------------------------------------
    // 4. Instantiate the DMA controller
    // --------------------------------------------------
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

    // --------------------------------------------------
    // 5. Generate a 10 ns clock
    // --------------------------------------------------
    always #5 clk = ~clk;

    // --------------------------------------------------
    // 6. Memory response model
    // Read response delayed by 3 clock cycles.
    // Write response delayed by 2 clock cycles.
    // --------------------------------------------------
    always @(negedge clk) begin
        if (reset) begin
            rd_ready = 1'b0;
            wr_ready = 1'b0;
            rd_data = 32'd0;
            read_wait = 0;
            write_wait = 0;
        end else begin

            // Delayed read response
            if (rd_req) begin
                if (read_wait < 3) begin
                    rd_ready = 1'b0;
                    read_wait = read_wait + 1;
                end else begin
                    rd_ready = 1'b1;
                    rd_data = memory[rd_addr];
                    read_wait = 0;
                end
            end else begin
                rd_ready = 1'b0;
                read_wait = 0;
            end

            // Delayed write response
            if (wr_req) begin
                if (write_wait < 2) begin
                    wr_ready = 1'b0;
                    write_wait = write_wait + 1;
                end else begin
                    wr_ready = 1'b1;
                    write_wait = 0;
                end
            end else begin
                wr_ready = 1'b0;
                write_wait = 0;
            end
        end
    end

    // --------------------------------------------------
    // 7. Record completed writes
    // --------------------------------------------------
    always @(posedge clk) begin
        if (reset) begin
            transfers <= 0;
        end else if (wr_req && wr_ready) begin
            memory[wr_addr] <= wr_data;
            transfers <= transfers + 1;

            $display(
                "WRITE: address=%0d data=%h",
                wr_addr, wr_data
            );
        end
    end

    // --------------------------------------------------
    // 8. Initialize protocol checker registers
    // --------------------------------------------------
    initial begin
        write_stalled = 1'b0;
        stalled_addr = 8'd0;
        stalled_data = 32'd0;

        read_stalled = 1'b0;
        stalled_read_addr = 8'd0;
    end

    // --------------------------------------------------
    // 9. Write-side protocol checker
    // --------------------------------------------------
    always @(posedge clk) begin
        if (reset) begin
            write_stalled <= 1'b0;
        end else begin

            if (write_stalled) begin
                if (!wr_req ||
                    wr_addr !== stalled_addr ||
                    wr_data !== stalled_data) begin

                    $fatal(1, "FAIL: Write request/address/data changed during stall.");
                end
            end

            write_stalled <= wr_req && !wr_ready;

            if (wr_req && !wr_ready) begin
                stalled_addr <= wr_addr;
                stalled_data <= wr_data;
            end
        end
    end

    // --------------------------------------------------
    // 10. Read-side protocol checker
    // --------------------------------------------------
    always @(posedge clk) begin
        if (reset) begin
            read_stalled <= 1'b0;
        end else begin

            if (read_stalled) begin
                if (!rd_req ||
                    rd_addr !== stalled_read_addr) begin

                    $fatal(1, "FAIL: Read request/address changed during stall.");
                end
            end

            read_stalled <= rd_req && !rd_ready;

            if (rd_req && !rd_ready) begin
                stalled_read_addr <= rd_addr;
            end
        end
    end

    // --------------------------------------------------
    // 11. Main test sequence
    // --------------------------------------------------
    initial begin
        $dumpfile("sim/dma_controller.vcd");
        $dumpvars(0, dma_controller_tb);

        // Initialize signals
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
        read_wait = 0;

        // Initialize memory
        for (i = 0; i < 256; i = i + 1)
            memory[i] = 32'h0000_0000;

        // Test data for three-word transfer
        memory[10] = 32'hA1A1_0001;
        memory[11] = 32'hB2B2_0002;
        memory[12] = 32'hC3C3_0003;

        // Apply reset
        repeat (2) @(negedge clk);
        reset = 1'b0;

        // ==============================================
        // TEST 1: Three-word DMA transfer
        // ==============================================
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

            $display(
                "PASS: Three-word DMA transfer verified."
            );
        end else begin

            $display(
                "Transfers=%0d, M100=%h, M101=%h, M102=%h",
                transfers, memory[100], memory[101], memory[102]
            );

            $fatal(1, "FAIL: Three-word DMA transfer failed.");
        end

        // ==============================================
        // TEST 2: Zero transfer count rejection
        // ==============================================
        @(negedge clk);
        transfer_count = 8'd0;
        start = 1'b1;

        @(negedge clk);
        start = 1'b0;

        wait(error == 1'b1);
        #1;

        if (transfers == 3) begin
            $display(
                "PASS: Zero transfer count rejected."
            );
        end else begin
            $fatal(1, "FAIL: Unexpected write during zero-count test.");
        end

        // ==============================================
        // TEST 3: Single-word DMA transfer
        // ==============================================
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

            $display(
                "PASS: Single-word DMA transfer verified."
            );
        end else begin

            $display(
                "Transfers=%0d, memory[120]=%h",
                transfers, memory[120]
            );

            $fatal(1, "FAIL: Single-word DMA transfer failed.");
        end

        // ==============================================
        // TEST 4: Back-to-back DMA transfers
        // ==============================================

        // Initialize source data
        memory[40] = 32'h1111_AAAA;
        memory[41] = 32'h2222_BBBB;

        memory[50] = 32'h3333_CCCC;
        memory[51] = 32'h4444_DDDD;

        // First transfer: 40 -> 140
        @(negedge clk);
        src_addr = 8'd40;
        dst_addr = 8'd140;
        transfer_count = 8'd2;
        start = 1'b1;

        @(negedge clk);
        start = 1'b0;

        wait(done == 1'b1);
        #1;

        if (transfers == 6 &&
            memory[140] == 32'h1111_AAAA &&
            memory[141] == 32'h2222_BBBB) begin

            $display(
                "PASS: First back-to-back DMA transfer verified."
            );
        end else begin

            $display(
                "Transfers=%0d, M140=%h, M141=%h",
                transfers, memory[140], memory[141]
            );

            $fatal(1, "FAIL: First back-to-back DMA transfer failed.");
        end

        // Second transfer: 50 -> 150
        // No reset between transfers
        @(negedge clk);
        src_addr = 8'd50;
        dst_addr = 8'd150;
        transfer_count = 8'd2;
        start = 1'b1;

        @(negedge clk);
        start = 1'b0;

        wait(done == 1'b1);
        #1;

        if (transfers == 8 &&
            memory[150] == 32'h3333_CCCC &&
            memory[151] == 32'h4444_DDDD) begin

            $display(
                "PASS: Second back-to-back DMA transfer verified."
            );
        end else begin

            $display(
                "Transfers=%0d, M150=%h, M151=%h",
                transfers, memory[150], memory[151]
            );

            $fatal(1, "FAIL: Second back-to-back DMA transfer failed.");
        end

        // ==============================================
        // TEST 5: Reset during active DMA transfer
        // ==============================================
        @(negedge clk);
        src_addr = 8'd30;
        dst_addr = 8'd130;
        transfer_count = 8'd2;
        start = 1'b1;

        @(negedge clk);
        start = 1'b0;

        wait(rd_req == 1'b1);

        @(negedge clk);
        reset = 1'b1;

        @(posedge clk);
        #1;

        if (!busy && !rd_req && !wr_req &&
            !done && !error) begin

            $display(
                "PASS: Reset successfully aborted active DMA transfer."
            );
        end else begin

            $fatal(1, "FAIL: DMA did not stop correctly after reset.");
        end

        @(negedge clk);
        reset = 1'b0;


        // ==============================================
        // TEST 6: Start assertion while DMA is busy
        // ==============================================

        // Initialize source memory
        memory[60] = 32'hAAAA_0001;
        memory[61] = 32'hBBBB_0002;
        memory[62] = 32'hCCCC_0003;

        // Initialize alternate source and destination
        memory[70] = 32'hDEAD_BEEF;
        memory[170] = 32'h0000_0000;

        // Start the original three-word transfer
        @(negedge clk);
        src_addr = 8'd60;
        dst_addr = 8'd160;
        transfer_count = 8'd3;
        start = 1'b1;

        @(negedge clk);
        start = 1'b0;

        // Ensure DMA is actively transferring
        wait(busy == 1'b1);

        // Attempt another transfer while DMA is busy
        @(negedge clk);
        src_addr = 8'd70;
        dst_addr = 8'd170;
        transfer_count = 8'd1;
        start = 1'b1;

        @(negedge clk);
        start = 1'b0;

        // Wait for original transfer completion
        wait(done == 1'b1);
        #1;

        // Allow time to detect an unexpected second transfer
        repeat (20) @(negedge clk);

        // Verify original transfer was not corrupted
        if (transfers !== 3 ||
            memory[160] !== 32'hAAAA_0001 ||
            memory[161] !== 32'hBBBB_0002 ||
            memory[162] !== 32'hCCCC_0003 ||
            memory[170] !== 32'h0000_0000 ||
            busy !== 1'b0) begin

            $fatal(1,
                "FAIL: Start while busy corrupted DMA transfer.");

        end else begin

            $display(
                "PASS: Start assertion while busy correctly ignored."
            );

        end

        // ==============================================
        // TEST 7: Reset during WRITE state
        // ==============================================

        // Initialize source and destination memory
        memory[80] = 32'hABCD_1234;
        memory[180] = 32'h0000_0000;

        // Initiate a single-word transfer
        @(negedge clk);
        src_addr = 8'd80;
        dst_addr = 8'd180;
        transfer_count = 8'd1;
        start = 1'b1;

        @(negedge clk);
        start = 1'b0;

        // Wait until DMA enters WRITE state
        wait(wr_req == 1'b1);

        // Assert reset before the write handshake
        @(negedge clk);
        reset = 1'b1;

        // Allow synchronous reset to take effect
        @(posedge clk);
        #1;

        // Verify reset status and destination memory
        if (busy !== 1'b0 ||
            rd_req !== 1'b0 ||
            wr_req !== 1'b0 ||
            done !== 1'b0 ||
            error !== 1'b0 ||
            transfers !== 0 ||
            memory[180] !== 32'h0000_0000) begin

            $fatal(1,
                "FAIL: Reset during WRITE state failed.");

        end else begin

            $display(
                "PASS: Reset during WRITE state verified."
            );

        end

        // Release reset away from memory model clock edge
        @(negedge clk);
        #1;
        reset = 1'b0;

        // ==============================================
        // TEST 8: Successful transfer after reset
        // ==============================================

        // Initialize new source and destination memory
        memory[90] = 32'h1234_ABCD;
        memory[91] = 32'h5678_EF01;

        memory[190] = 32'h0000_0000;
        memory[191] = 32'h0000_0000;

        // Initiate a new two-word transfer
        @(negedge clk);
        src_addr = 8'd90;
        dst_addr = 8'd190;
        transfer_count = 8'd2;
        start = 1'b1;

        @(negedge clk);
        start = 1'b0;

        // Wait for successful completion
        wait(done == 1'b1);
        #1;

        // Verify recovery after reset
        if (transfers !== 2 ||
            memory[190] !== 32'h1234_ABCD ||
            memory[191] !== 32'h5678_EF01 ||
            memory[180] !== 32'h0000_0000 ||
            busy !== 1'b0 ||
            error !== 1'b0) begin

            $fatal(1,
                "FAIL: DMA recovery after reset failed.");

        end else begin

            $display(
                "PASS: Successful DMA transfer after reset."
            );

        end

        // ==============================================
        // TEST 9: Source address wraparound
        // ==============================================

        // Initialize source data across address boundary
        memory[254] = 32'hAAAA_1111;
        memory[255] = 32'hBBBB_2222;
        memory[0]   = 32'hCCCC_3333;
        memory[1]   = 32'hDDDD_4444;

        // Initialize destination memory
        memory[200] = 32'd0;
        memory[201] = 32'd0;
        memory[202] = 32'd0;
        memory[203] = 32'd0;

        // Start a four-word transfer across source boundary
        @(negedge clk);
        src_addr = 8'd254;
        dst_addr = 8'd200;
        transfer_count = 8'd4;
        start = 1'b1;

        @(negedge clk);
        start = 1'b0;

        // Wait for transfer completion
        wait(done == 1'b1);
        #1;

        // Verify source address wraparound and data integrity
        if (transfers !== 6 ||
            memory[200] !== 32'hAAAA_1111 ||
            memory[201] !== 32'hBBBB_2222 ||
            memory[202] !== 32'hCCCC_3333 ||
            memory[203] !== 32'hDDDD_4444 ||
            busy !== 1'b0 ||
            error !== 1'b0) begin

            $fatal(1,
                "FAIL: Source address wraparound failed.");

        end else begin

            $display(
                "PASS: Source address wraparound verified."
            );

        end

        // ==============================================
        // TEST 10: Destination address wraparound
        // ==============================================

        // Initialize source memory
        memory[210] = 32'h1111_AAAA;
        memory[211] = 32'h2222_BBBB;
        memory[212] = 32'h3333_CCCC;
        memory[213] = 32'h4444_DDDD;

        // Initialize destination memory across boundary
        memory[254] = 32'd0;
        memory[255] = 32'd0;
        memory[0]   = 32'd0;
        memory[1]   = 32'd0;

        // Start transfer across destination boundary
        @(negedge clk);
        src_addr = 8'd210;
        dst_addr = 8'd254;
        transfer_count = 8'd4;
        start = 1'b1;

        @(negedge clk);
        start = 1'b0;

        // Wait for transfer completion
        wait(done == 1'b1);
        #1;

        // Verify destination address wraparound
        if (transfers !== 10 ||
            memory[254] !== 32'h1111_AAAA ||
            memory[255] !== 32'h2222_BBBB ||
            memory[0]   !== 32'h3333_CCCC ||
            memory[1]   !== 32'h4444_DDDD ||
            busy !== 1'b0 ||
            error !== 1'b0) begin

            $fatal(1,
                "FAIL: Destination address wraparound failed.");

        end else begin

            $display(
                "PASS: Destination address wraparound verified."
            );

        end

        $display("All requested tests completed.");
        $finish;
    end

    // --------------------------------------------------
    // 12. Independent simulation timeout
    // --------------------------------------------------
    initial begin
        #10000;
        $fatal(1, "FAIL: Simulation timeout.");
    end

endmodule
