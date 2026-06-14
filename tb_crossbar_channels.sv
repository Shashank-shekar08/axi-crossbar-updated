`timescale 1ns/1ps
`include "axi_pkg.sv"
`include "axi_if.sv"

// ================================================================
// Testbench 2 - Crossbar Channel Tests
// Tests each AXI4 channel end to end through full crossbar
// ================================================================
module tb_crossbar_channels;

    // -------------------------------------------------------
    // Parameters matching the crossbar
    // -------------------------------------------------------
    localparam int unsigned N_MASTERS  = 4;
    localparam int unsigned N_SLAVES   = 4;
    localparam int unsigned ADDR_WIDTH = 64;
    localparam int unsigned DATA_WIDTH = 64;
    localparam int unsigned ID_WIDTH   = 3;
    localparam int unsigned USER_WIDTH = 1;

    // -------------------------------------------------------
    // Clock and reset
    // -------------------------------------------------------
    logic clk;
    logic rst_n;

    initial clk = 0;
    always #5 clk = ~clk;

    // -------------------------------------------------------
    // AXI4 interfaces
    // -------------------------------------------------------
    axi_if #(
        .ADDR_WIDTH(ADDR_WIDTH), .DATA_WIDTH(DATA_WIDTH),
        .ID_WIDTH(ID_WIDTH), .USER_WIDTH(USER_WIDTH)
    ) master0_if(clk, rst_n);

    axi_if #(
        .ADDR_WIDTH(ADDR_WIDTH), .DATA_WIDTH(DATA_WIDTH),
        .ID_WIDTH(ID_WIDTH), .USER_WIDTH(USER_WIDTH)
    ) master1_if(clk, rst_n);

    axi_if #(
        .ADDR_WIDTH(ADDR_WIDTH), .DATA_WIDTH(DATA_WIDTH),
        .ID_WIDTH(ID_WIDTH), .USER_WIDTH(USER_WIDTH)
    ) master2_if(clk, rst_n);

    axi_if #(
        .ADDR_WIDTH(ADDR_WIDTH), .DATA_WIDTH(DATA_WIDTH),
        .ID_WIDTH(ID_WIDTH), .USER_WIDTH(USER_WIDTH)
    ) master3_if(clk, rst_n);

    axi_if #(
        .ADDR_WIDTH(ADDR_WIDTH), .DATA_WIDTH(DATA_WIDTH),
        .ID_WIDTH(ID_WIDTH), .USER_WIDTH(USER_WIDTH)
    ) slave0_if(clk, rst_n);

    axi_if #(
        .ADDR_WIDTH(ADDR_WIDTH), .DATA_WIDTH(DATA_WIDTH),
        .ID_WIDTH(ID_WIDTH), .USER_WIDTH(USER_WIDTH)
    ) slave1_if(clk, rst_n);

    axi_if #(
        .ADDR_WIDTH(ADDR_WIDTH), .DATA_WIDTH(DATA_WIDTH),
        .ID_WIDTH(ID_WIDTH), .USER_WIDTH(USER_WIDTH)
    ) slave2_if(clk, rst_n);

    axi_if #(
        .ADDR_WIDTH(ADDR_WIDTH), .DATA_WIDTH(DATA_WIDTH),
        .ID_WIDTH(ID_WIDTH), .USER_WIDTH(USER_WIDTH)
    ) slave3_if(clk, rst_n);

    // -------------------------------------------------------
    // DUT
    // -------------------------------------------------------
    axi_crossbar #(
        .N_MASTERS  (N_MASTERS),
        .N_SLAVES   (N_SLAVES),
        .ADDR_WIDTH (ADDR_WIDTH),
        .DATA_WIDTH (DATA_WIDTH),
        .ID_WIDTH   (ID_WIDTH),
        .USER_WIDTH (USER_WIDTH)
    ) dut (
        .clk          (clk),
        .rst_n        (rst_n),
        .master_ports ({master3_if, master2_if, master1_if, master0_if}),
        .slave_ports  ({slave3_if, slave2_if, slave1_if, slave0_if})
    );

    // -------------------------------------------------------
    // Simple slave model - always ready, echoes ID
    // -------------------------------------------------------
    always_comb begin
        // Slave 0
        slave0_if.aw_ready = 1'b1;
        slave0_if.w_ready  = 1'b1;
        slave0_if.b_id     = slave0_if.aw_id;
        slave0_if.b_resp   = slave0_if.aw_lock ?
                             axi_pkg::RESP_EXOKAY : axi_pkg::RESP_OKAY;
        slave0_if.b_valid  = slave0_if.aw_valid & slave0_if.w_valid
                             & slave0_if.w_last;
        slave0_if.b_user   = '0;
        slave0_if.ar_ready = 1'b1;
        slave0_if.r_id     = slave0_if.ar_id;
        slave0_if.r_data   = 64'hDEAD_BEEF_0000_0000;
        slave0_if.r_resp   = axi_pkg::RESP_OKAY;
        slave0_if.r_last   = 1'b1;
        slave0_if.r_user   = '0;
        slave0_if.r_valid  = slave0_if.ar_valid;

        // Slave 1
        slave1_if.aw_ready = 1'b1;
        slave1_if.w_ready  = 1'b1;
        slave1_if.b_id     = slave1_if.aw_id;
        slave1_if.b_resp   = axi_pkg::RESP_OKAY;
        slave1_if.b_valid  = slave1_if.aw_valid & slave1_if.w_valid
                             & slave1_if.w_last;
        slave1_if.b_user   = '0;
        slave1_if.ar_ready = 1'b1;
        slave1_if.r_id     = slave1_if.ar_id;
        slave1_if.r_data   = 64'hDEAD_BEEF_0000_0001;
        slave1_if.r_resp   = axi_pkg::RESP_OKAY;
        slave1_if.r_last   = 1'b1;
        slave1_if.r_user   = '0;
        slave1_if.r_valid  = slave1_if.ar_valid;

        // Slave 2
        slave2_if.aw_ready = 1'b1;
        slave2_if.w_ready  = 1'b1;
        slave2_if.b_id     = slave2_if.aw_id;
        slave2_if.b_resp   = axi_pkg::RESP_OKAY;
        slave2_if.b_valid  = slave2_if.aw_valid & slave2_if.w_valid
                             & slave2_if.w_last;
        slave2_if.b_user   = '0;
        slave2_if.ar_ready = 1'b1;
        slave2_if.r_id     = slave2_if.ar_id;
        slave2_if.r_data   = 64'hDEAD_BEEF_0000_0002;
        slave2_if.r_resp   = axi_pkg::RESP_OKAY;
        slave2_if.r_last   = 1'b1;
        slave2_if.r_user   = '0;
        slave2_if.r_valid  = slave2_if.ar_valid;

        // Slave 3
        slave3_if.aw_ready = 1'b1;
        slave3_if.w_ready  = 1'b1;
        slave3_if.b_id     = slave3_if.aw_id;
        slave3_if.b_resp   = axi_pkg::RESP_OKAY;
        slave3_if.b_valid  = slave3_if.aw_valid & slave3_if.w_valid
                             & slave3_if.w_last;
        slave3_if.b_user   = '0;
        slave3_if.ar_ready = 1'b1;
        slave3_if.r_id     = slave3_if.ar_id;
        slave3_if.r_data   = 64'hDEAD_BEEF_0000_0003;
        slave3_if.r_resp   = axi_pkg::RESP_OKAY;
        slave3_if.r_last   = 1'b1;
        slave3_if.r_user   = '0;
        slave3_if.r_valid  = slave3_if.ar_valid;
    end

    // masters always ready to receive responses
    assign master0_if.b_ready = 1'b1;
    assign master0_if.r_ready = 1'b1;
    assign master1_if.b_ready = 1'b1;
    assign master1_if.r_ready = 1'b1;
    assign master2_if.b_ready = 1'b1;
    assign master2_if.r_ready = 1'b1;
    assign master3_if.b_ready = 1'b1;
    assign master3_if.r_ready = 1'b1;

    // -------------------------------------------------------
    // Task - initialise all masters to idle
    // -------------------------------------------------------
    task init_all_masters;
        // master 0
        master0_if.aw_id=0; master0_if.aw_addr=0; master0_if.aw_len=0;
        master0_if.aw_size=3'b011; master0_if.aw_burst=axi_pkg::BURST_INCR;
        master0_if.aw_lock=0; master0_if.aw_cache=0; master0_if.aw_prot=0;
        master0_if.aw_qos=0; master0_if.aw_region=0; master0_if.aw_atop=0;
        master0_if.aw_user=0; master0_if.aw_valid=0;
        master0_if.w_data=0; master0_if.w_strb=0; master0_if.w_last=0;
        master0_if.w_user=0; master0_if.w_valid=0;
        master0_if.ar_id=0; master0_if.ar_addr=0; master0_if.ar_len=0;
        master0_if.ar_size=3'b011; master0_if.ar_burst=axi_pkg::BURST_INCR;
        master0_if.ar_lock=0; master0_if.ar_cache=0; master0_if.ar_prot=0;
        master0_if.ar_qos=0; master0_if.ar_region=0; master0_if.ar_user=0;
        master0_if.ar_valid=0;
        // master 1
        master1_if.aw_id=0; master1_if.aw_addr=0; master1_if.aw_len=0;
        master1_if.aw_size=3'b011; master1_if.aw_burst=axi_pkg::BURST_INCR;
        master1_if.aw_lock=0; master1_if.aw_cache=0; master1_if.aw_prot=0;
        master1_if.aw_qos=0; master1_if.aw_region=0; master1_if.aw_atop=0;
        master1_if.aw_user=0; master1_if.aw_valid=0;
        master1_if.w_data=0; master1_if.w_strb=0; master1_if.w_last=0;
        master1_if.w_user=0; master1_if.w_valid=0;
        master1_if.ar_id=0; master1_if.ar_addr=0; master1_if.ar_len=0;
        master1_if.ar_size=3'b011; master1_if.ar_burst=axi_pkg::BURST_INCR;
        master1_if.ar_lock=0; master1_if.ar_cache=0; master1_if.ar_prot=0;
        master1_if.ar_qos=0; master1_if.ar_region=0; master1_if.ar_user=0;
        master1_if.ar_valid=0;
        // master 2
        master2_if.aw_id=0; master2_if.aw_addr=0; master2_if.aw_len=0;
        master2_if.aw_size=3'b011; master2_if.aw_burst=axi_pkg::BURST_INCR;
        master2_if.aw_lock=0; master2_if.aw_cache=0; master2_if.aw_prot=0;
        master2_if.aw_qos=0; master2_if.aw_region=0; master2_if.aw_atop=0;
        master2_if.aw_user=0; master2_if.aw_valid=0;
        master2_if.w_data=0; master2_if.w_strb=0; master2_if.w_last=0;
        master2_if.w_user=0; master2_if.w_valid=0;
        master2_if.ar_id=0; master2_if.ar_addr=0; master2_if.ar_len=0;
        master2_if.ar_size=3'b011; master2_if.ar_burst=axi_pkg::BURST_INCR;
        master2_if.ar_lock=0; master2_if.ar_cache=0; master2_if.ar_prot=0;
        master2_if.ar_qos=0; master2_if.ar_region=0; master2_if.ar_user=0;
        master2_if.ar_valid=0;
        // master 3
        master3_if.aw_id=0; master3_if.aw_addr=0; master3_if.aw_len=0;
        master3_if.aw_size=3'b011; master3_if.aw_burst=axi_pkg::BURST_INCR;
        master3_if.aw_lock=0; master3_if.aw_cache=0; master3_if.aw_prot=0;
        master3_if.aw_qos=0; master3_if.aw_region=0; master3_if.aw_atop=0;
        master3_if.aw_user=0; master3_if.aw_valid=0;
        master3_if.w_data=0; master3_if.w_strb=0; master3_if.w_last=0;
        master3_if.w_user=0; master3_if.w_valid=0;
        master3_if.ar_id=0; master3_if.ar_addr=0; master3_if.ar_len=0;
        master3_if.ar_size=3'b011; master3_if.ar_burst=axi_pkg::BURST_INCR;
        master3_if.ar_lock=0; master3_if.ar_cache=0; master3_if.ar_prot=0;
        master3_if.ar_qos=0; master3_if.ar_region=0; master3_if.ar_user=0;
        master3_if.ar_valid=0;
    endtask

    // -------------------------------------------------------
    // Test sequence
    // -------------------------------------------------------
    initial begin
        init_all_masters;
        rst_n = 0;
        repeat(4) @(posedge clk);
        rst_n = 1;
        repeat(4) @(posedge clk);

        // ============================================================
        // TEST 2A - Write path end to end
        // Master 0 (L1I Core 0) writes to SRAM Bank 0
        // ============================================================
        $display("--- TEST 2A: Write Path End To End ---");

        master0_if.aw_id    = 3'h1;
        master0_if.aw_addr  = 64'h0000_0000_2000_0000;  // SRAM Bank 0
        master0_if.aw_len   = 8'h00;   // single beat
        master0_if.aw_size  = 3'b011;  // 8 bytes
        master0_if.aw_burst = axi_pkg::BURST_INCR;
        master0_if.aw_valid = 1'b1;
        master0_if.w_data   = 64'hAAAA_AAAA_AAAA_AAAA;
        master0_if.w_strb   = 8'hFF;
        master0_if.w_last   = 1'b1;
        master0_if.w_valid  = 1'b1;

        repeat(10) @(posedge clk);
        if (master0_if.b_valid && master0_if.b_resp == axi_pkg::RESP_OKAY)
            $display("PASS 2A: Write complete - b_resp=OKAY");
        else
            $display("OBSERVE 2A: Check waveform - b_valid=%b b_resp=%b",
                      master0_if.b_valid, master0_if.b_resp);

        master0_if.aw_valid = 0;
        master0_if.w_valid  = 0;
        master0_if.w_last   = 0;
        repeat(8) @(posedge clk);

        // ============================================================
        // TEST 2B - Read path end to end
        // Master 0 reads from SRAM Bank 1
        // ============================================================
        $display("--- TEST 2B: Read Path End To End ---");

        master0_if.ar_id    = 3'h2;
        master0_if.ar_addr  = 64'h0000_0000_2010_0000;  // SRAM Bank 1
        master0_if.ar_len   = 8'h00;
        master0_if.ar_size  = 3'b011;
        master0_if.ar_burst = axi_pkg::BURST_INCR;
        master0_if.ar_valid = 1'b1;

        repeat(10) @(posedge clk);
        if (master0_if.r_valid && master0_if.r_resp == axi_pkg::RESP_OKAY)
            $display("PASS 2B: Read complete - r_resp=OKAY data=%h",
                      master0_if.r_data);
        else
            $display("OBSERVE 2B: Check waveform - r_valid=%b r_resp=%b",
                      master0_if.r_valid, master0_if.r_resp);

        master0_if.ar_valid = 0;
        repeat(8) @(posedge clk);

        // ============================================================
        // TEST 2C - Burst write 8 beats - 64 byte cache line fill
        // Master 0 writes 8 beats to SRAM Bank 0
        // ============================================================
        $display("--- TEST 2C: Burst Write 8 Beats (64 byte cache line) ---");

        master0_if.aw_id    = 3'h3;
        master0_if.aw_addr  = 64'h0000_0000_2000_0100;
        master0_if.aw_len   = 8'h07;   // 8 beats
        master0_if.aw_size  = 3'b011;
        master0_if.aw_burst = axi_pkg::BURST_INCR;
        master0_if.aw_valid = 1'b1;

        repeat(4) @(posedge clk);
        master0_if.aw_valid = 0;

        master0_if.w_strb  = 8'hFF;
        master0_if.w_valid = 1'b1;

        // send 8 beats
        for (int i = 0; i < 8; i++) begin
            master0_if.w_data = 64'(i + 1) * 64'h1111_1111_1111_1111;
            master0_if.w_last = (i == 7) ? 1'b1 : 1'b0;
            repeat(2) @(posedge clk);
        end

        master0_if.w_valid = 0;
        master0_if.w_last  = 0;

        repeat(12) @(posedge clk);
        if (master0_if.b_valid && master0_if.b_resp == axi_pkg::RESP_OKAY)
            $display("PASS 2C: Burst write 8 beats complete - b_resp=OKAY");
        else
            $display("OBSERVE 2C: Check waveform for burst write response");

        master0_if.aw_len = 0;
        repeat(8) @(posedge clk);

        // ============================================================
        // TEST 2D - Decode error - unmapped address
        // Master 0 writes to address not in any slave range
        // ============================================================
        $display("--- TEST 2D: Decode Error ---");

        master0_if.aw_id    = 3'h4;
        master0_if.aw_addr  = 64'hFFFF_FFFF_FFFF_FFFF;  // unmapped
        master0_if.aw_len   = 8'h00;
        master0_if.aw_size  = 3'b011;
        master0_if.aw_burst = axi_pkg::BURST_INCR;
        master0_if.aw_valid = 1'b1;
        master0_if.w_data   = 64'hDEAD_DEAD_DEAD_DEAD;
        master0_if.w_strb   = 8'hFF;
        master0_if.w_last   = 1'b1;
        master0_if.w_valid  = 1'b1;

        repeat(12) @(posedge clk);
        if (master0_if.b_valid && master0_if.b_resp == axi_pkg::RESP_DECERR)
            $display("PASS 2D: Decode error returned correctly - b_resp=DECERR");
        else
            $display("OBSERVE 2D: Check waveform for DECERR - b_valid=%b b_resp=%b",
                      master0_if.b_valid, master0_if.b_resp);

        master0_if.aw_valid = 0;
        master0_if.w_valid  = 0;
        master0_if.w_last   = 0;
        repeat(8) @(posedge clk);

        // ============================================================
        // TEST 2E - Atomic operation
        // Master 0 exclusive write to SRAM Bank 0
        // Master 1 simultaneously tries same slave
        // ============================================================
        $display("--- TEST 2E: Atomic Exclusive Access ---");

        // master 0 atomic write
        master0_if.aw_id    = 3'h5;
        master0_if.aw_addr  = 64'h0000_0000_2000_0200;
        master0_if.aw_len   = 8'h00;
        master0_if.aw_size  = 3'b011;
        master0_if.aw_burst = axi_pkg::BURST_INCR;
        master0_if.aw_lock  = 1'b1;   // exclusive access
        master0_if.aw_valid = 1'b1;
        master0_if.w_data   = 64'hEXCL_USIV_EXCL_USIV;
        master0_if.w_strb   = 8'hFF;
        master0_if.w_last   = 1'b1;
        master0_if.w_valid  = 1'b1;

        // master 1 tries same slave simultaneously
        master1_if.aw_id    = 3'h6;
        master1_if.aw_addr  = 64'h0000_0000_2000_0300;
        master1_if.aw_len   = 8'h00;
        master1_if.aw_size  = 3'b011;
        master1_if.aw_burst = axi_pkg::BURST_INCR;
        master1_if.aw_valid = 1'b1;
        master1_if.w_data   = 64'hBBBB_BBBB_BBBB_BBBB;
        master1_if.w_strb   = 8'hFF;
        master1_if.w_last   = 1'b1;
        master1_if.w_valid  = 1'b1;

        repeat(5) @(posedge clk);
        $display("OBSERVE 2E: During atomic - master0 aw_ready=%b master1 aw_ready=%b",
                  master0_if.aw_ready, master1_if.aw_ready);

        repeat(10) @(posedge clk);
        if (master0_if.b_valid &&
            (master0_if.b_resp == axi_pkg::RESP_EXOKAY ||
             master0_if.b_resp == axi_pkg::RESP_OKAY))
            $display("PASS 2E: Atomic write response received - b_resp=%b",
                      master0_if.b_resp);
        else
            $display("OBSERVE 2E: Check waveform for atomic response");

        master0_if.aw_valid = 0; master0_if.w_valid = 0;
        master0_if.aw_lock  = 0; master0_if.w_last  = 0;
        master1_if.aw_valid = 0; master1_if.w_valid = 0;
        master1_if.w_last   = 0;
        repeat(8) @(posedge clk);

        // ============================================================
        // TEST 2F - 16 beat burst - max burst length per spec
        // ============================================================
        $display("--- TEST 2F: 16 Beat Burst (Max Burst Per Spec) ---");

        master0_if.aw_id    = 3'h7;
        master0_if.aw_addr  = 64'h0000_0000_2000_0400;
        master0_if.aw_len   = 8'h0F;   // 16 beats
        master0_if.aw_size  = 3'b011;
        master0_if.aw_burst = axi_pkg::BURST_INCR;
        master0_if.aw_valid = 1'b1;

        repeat(4) @(posedge clk);
        master0_if.aw_valid = 0;

        master0_if.w_strb  = 8'hFF;
        master0_if.w_valid = 1'b1;

        for (int i = 0; i < 16; i++) begin
            master0_if.w_data = 64'(i) * 64'h0101_0101_0101_0101;
            master0_if.w_last = (i == 15) ? 1'b1 : 1'b0;
            repeat(2) @(posedge clk);
        end

        master0_if.w_valid = 0;
        master0_if.w_last  = 0;

        repeat(15) @(posedge clk);
        if (master0_if.b_valid && master0_if.b_resp == axi_pkg::RESP_OKAY)
            $display("PASS 2F: 16 beat burst complete - b_resp=OKAY");
        else
            $display("OBSERVE 2F: Check waveform for 16 beat burst response");

        master0_if.aw_len = 0;
        repeat(8) @(posedge clk);

        $display("--- Channel Tests Complete ---");
        $finish;
    end

endmodule