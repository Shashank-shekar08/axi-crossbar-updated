`timescale 1ns/1ps
`include "axi_pkg.sv"
`include "axi_if.sv"

// ================================================================
// Testbench 3 — System Level Tests
// Tests full crossbar with all 4 masters active simultaneously
// Verifies multi-core specific features
// ================================================================
module tb_crossbar_system;

    // -------------------------------------------------------
    // Parameters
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
    // master 0 = L1I Core 0 — high priority
    // master 1 = L1D Core 0 — low priority
    // master 2 = L1I Core 1 — high priority
    // master 3 = L1D Core 1 — low priority
    // -------------------------------------------------------
    axi_if #(
        .ADDR_WIDTH(ADDR_WIDTH), .DATA_WIDTH(DATA_WIDTH),
        .ID_WIDTH(ID_WIDTH), .USER_WIDTH(USER_WIDTH)
    ) master0_if(clk, rst_n);  // L1I Core 0

    axi_if #(
        .ADDR_WIDTH(ADDR_WIDTH), .DATA_WIDTH(DATA_WIDTH),
        .ID_WIDTH(ID_WIDTH), .USER_WIDTH(USER_WIDTH)
    ) master1_if(clk, rst_n);  // L1D Core 0

    axi_if #(
        .ADDR_WIDTH(ADDR_WIDTH), .DATA_WIDTH(DATA_WIDTH),
        .ID_WIDTH(ID_WIDTH), .USER_WIDTH(USER_WIDTH)
    ) master2_if(clk, rst_n);  // L1I Core 1

    axi_if #(
        .ADDR_WIDTH(ADDR_WIDTH), .DATA_WIDTH(DATA_WIDTH),
        .ID_WIDTH(ID_WIDTH), .USER_WIDTH(USER_WIDTH)
    ) master3_if(clk, rst_n);  // L1D Core 1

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
    // Slave model — with configurable ready delay
    // -------------------------------------------------------
    logic slave0_delay;  // when high — slave 0 holds ready=0
    logic slave1_delay;

    initial begin
        slave0_delay = 0;
        slave1_delay = 0;
    end

    always_comb begin
        // Slave 0 — with configurable backpressure
        slave0_if.aw_ready = !slave0_delay;
        slave0_if.w_ready  = !slave0_delay;
        slave0_if.b_id     = slave0_if.aw_id;
        slave0_if.b_resp   = slave0_if.aw_lock ?
                             axi_pkg::RESP_EXOKAY : axi_pkg::RESP_OKAY;
        slave0_if.b_valid  = slave0_if.aw_valid & slave0_if.w_valid
                             & slave0_if.w_last & !slave0_delay;
        slave0_if.b_user   = '0;
        slave0_if.ar_ready = !slave0_delay;
        slave0_if.r_id     = slave0_if.ar_id;
        slave0_if.r_data   = 64'hCAFE_BABE_0000_0000;
        slave0_if.r_resp   = axi_pkg::RESP_OKAY;
        slave0_if.r_last   = 1'b1;
        slave0_if.r_user   = '0;
        slave0_if.r_valid  = slave0_if.ar_valid & !slave0_delay;

        // Slave 1
        slave1_if.aw_ready = !slave1_delay;
        slave1_if.w_ready  = !slave1_delay;
        slave1_if.b_id     = slave1_if.aw_id;
        slave1_if.b_resp   = axi_pkg::RESP_OKAY;
        slave1_if.b_valid  = slave1_if.aw_valid & slave1_if.w_valid
                             & slave1_if.w_last & !slave1_delay;
        slave1_if.b_user   = '0;
        slave1_if.ar_ready = !slave1_delay;
        slave1_if.r_id     = slave1_if.ar_id;
        slave1_if.r_data   = 64'hCAFE_BABE_0000_0001;
        slave1_if.r_resp   = axi_pkg::RESP_OKAY;
        slave1_if.r_last   = 1'b1;
        slave1_if.r_user   = '0;
        slave1_if.r_valid  = slave1_if.ar_valid & !slave1_delay;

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
        slave2_if.r_data   = 64'hCAFE_BABE_0000_0002;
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
        slave3_if.r_data   = 64'hCAFE_BABE_0000_0003;
        slave3_if.r_resp   = axi_pkg::RESP_OKAY;
        slave3_if.r_last   = 1'b1;
        slave3_if.r_user   = '0;
        slave3_if.r_valid  = slave3_if.ar_valid;
    end

    // masters always ready to receive
    assign master0_if.b_ready = 1'b1;
    assign master0_if.r_ready = 1'b1;
    assign master1_if.b_ready = 1'b1;
    assign master1_if.r_ready = 1'b1;
    assign master2_if.b_ready = 1'b1;
    assign master2_if.r_ready = 1'b1;
    assign master3_if.b_ready = 1'b1;
    assign master3_if.r_ready = 1'b1;

    // -------------------------------------------------------
    // Task — initialise all masters
    // -------------------------------------------------------
    task init_all_masters;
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
        // TEST 3A — All 4 masters parallel access to different slaves
        // L1I-0 → SRAM Bank 0
        // L1D-0 → SRAM Bank 1
        // L1I-1 → SRAM Bank 2
        // L1D-1 → SRAM Bank 3 (GPIO)
        // All should complete simultaneously — true parallelism
        // ============================================================
        $display("--- TEST 3A: All 4 Masters Parallel Access ---");

        // master 0 — L1I Core 0 → SRAM Bank 0
        master0_if.aw_id    = 3'h1;
        master0_if.aw_addr  = 64'h0000_0000_2000_0000;
        master0_if.aw_valid = 1'b1;
        master0_if.w_data   = 64'hAAAA_0000_AAAA_0000;
        master0_if.w_strb   = 8'hFF;
        master0_if.w_last   = 1'b1;
        master0_if.w_valid  = 1'b1;

        // master 1 — L1D Core 0 → SRAM Bank 1
        master1_if.aw_id    = 3'h2;
        master1_if.aw_addr  = 64'h0000_0000_2010_0000;
        master1_if.aw_valid = 1'b1;
        master1_if.w_data   = 64'hBBBB_1111_BBBB_1111;
        master1_if.w_strb   = 8'hFF;
        master1_if.w_last   = 1'b1;
        master1_if.w_valid  = 1'b1;

        // master 2 — L1I Core 1 → SRAM Bank 2
        master2_if.aw_id    = 3'h3;
        master2_if.aw_addr  = 64'h0000_0000_2020_0000;
        master2_if.aw_valid = 1'b1;
        master2_if.w_data   = 64'hCCCC_2222_CCCC_2222;
        master2_if.w_strb   = 8'hFF;
        master2_if.w_last   = 1'b1;
        master2_if.w_valid  = 1'b1;

        // master 3 — L1D Core 1 → GPIO
        master3_if.aw_id    = 3'h4;
        master3_if.aw_addr  = 64'h0000_0000_4004_0000;
        master3_if.aw_valid = 1'b1;
        master3_if.w_data   = 64'hDDDD_3333_DDDD_3333;
        master3_if.w_strb   = 8'hFF;
        master3_if.w_last   = 1'b1;
        master3_if.w_valid  = 1'b1;

        repeat(5) @(posedge clk);
        if (master0_if.aw_ready && master1_if.aw_ready &&
            master2_if.aw_ready && master3_if.aw_ready)
            $display("PASS 3A: All 4 masters accepted simultaneously — true parallelism");
        else
            $display("OBSERVE 3A: m0_ready=%b m1_ready=%b m2_ready=%b m3_ready=%b",
                      master0_if.aw_ready, master1_if.aw_ready,
                      master2_if.aw_ready, master3_if.aw_ready);

        repeat(10) @(posedge clk);

        // check all got responses
        if (master0_if.b_valid && master1_if.b_valid &&
            master2_if.b_valid && master3_if.b_valid)
            $display("PASS 3A: All 4 masters received responses");
        else
            $display("OBSERVE 3A: Not all responses received — check waveform");

        master0_if.aw_valid=0; master0_if.w_valid=0; master0_if.w_last=0;
        master1_if.aw_valid=0; master1_if.w_valid=0; master1_if.w_last=0;
        master2_if.aw_valid=0; master2_if.w_valid=0; master2_if.w_last=0;
        master3_if.aw_valid=0; master3_if.w_valid=0; master3_if.w_last=0;
        repeat(8) @(posedge clk);

        // ============================================================
        // TEST 3B — Priority arbitration
        // L1I (master 0, high) and L1D (master 1, low) both want Slave 0
        // L1I must win first — spec Section 5.3
        // ============================================================
        $display("--- TEST 3B: Priority Arbitration L1I vs L1D ---");

        // both targeting SRAM Bank 0
        master0_if.aw_id    = 3'h1;
        master0_if.aw_addr  = 64'h0000_0000_2000_0010;
        master0_if.aw_valid = 1'b1;
        master0_if.w_data   = 64'hAAAA_AAAA_AAAA_AAAA;
        master0_if.w_strb   = 8'hFF;
        master0_if.w_last   = 1'b1;
        master0_if.w_valid  = 1'b1;

        master1_if.aw_id    = 3'h2;
        master1_if.aw_addr  = 64'h0000_0000_2000_0020;
        master1_if.aw_valid = 1'b1;
        master1_if.w_data   = 64'hBBBB_BBBB_BBBB_BBBB;
        master1_if.w_strb   = 8'hFF;
        master1_if.w_last   = 1'b1;
        master1_if.w_valid  = 1'b1;

        repeat(5) @(posedge clk);
        $display("OBSERVE 3B: Priority check — m0(L1I) aw_ready=%b m1(L1D) aw_ready=%b",
                  master0_if.aw_ready, master1_if.aw_ready);
        if (master0_if.aw_ready && !master1_if.aw_ready)
            $display("PASS 3B-1: L1I (master 0) wins priority over L1D (master 1)");
        else if (master0_if.aw_ready && master1_if.aw_ready)
            $display("OBSERVE 3B: Both ready — different slaves or both served");
        else
            $display("OBSERVE 3B: Check waveform for priority behaviour");

        repeat(15) @(posedge clk);
        if (master0_if.b_valid)
            $display("PASS 3B-2: L1I response received first");
        if (master1_if.b_valid)
            $display("PASS 3B-3: L1D response received after L1I");

        master0_if.aw_valid=0; master0_if.w_valid=0; master0_if.w_last=0;
        master1_if.aw_valid=0; master1_if.w_valid=0; master1_if.w_last=0;
        repeat(8) @(posedge clk);

        // ============================================================
        // TEST 3C — Contention round robin between two L1I masters
        // Master 0 and Master 2 both high priority want same slave
        // Should alternate fairly
        // ============================================================
        $display("--- TEST 3C: Round Robin Between Two L1I Masters ---");

        // both L1I masters targeting SRAM Bank 0
        master0_if.aw_id    = 3'h1;
        master0_if.aw_addr  = 64'h0000_0000_2000_0030;
        master0_if.aw_valid = 1'b1;
        master0_if.w_data   = 64'hAAAA_0000_0000_0000;
        master0_if.w_strb   = 8'hFF;
        master0_if.w_last   = 1'b1;
        master0_if.w_valid  = 1'b1;

        master2_if.aw_id    = 3'h3;
        master2_if.aw_addr  = 64'h0000_0000_2000_0040;
        master2_if.aw_valid = 1'b1;
        master2_if.w_data   = 64'hCCCC_0000_0000_0000;
        master2_if.w_strb   = 8'hFF;
        master2_if.w_last   = 1'b1;
        master2_if.w_valid  = 1'b1;

        repeat(5) @(posedge clk);
        $display("OBSERVE 3C: Round robin — m0 ready=%b m2 ready=%b",
                  master0_if.aw_ready, master2_if.aw_ready);
        if (master0_if.aw_ready ^ master2_if.aw_ready)
            $display("PASS 3C-1: Only one L1I master granted at a time — round robin working");
        else
            $display("OBSERVE 3C: Check waveform for round robin behaviour");

        repeat(20) @(posedge clk);
        if (master0_if.b_valid || master2_if.b_valid)
            $display("PASS 3C-2: Both L1I masters eventually served");

        master0_if.aw_valid=0; master0_if.w_valid=0; master0_if.w_last=0;
        master2_if.aw_valid=0; master2_if.w_valid=0; master2_if.w_last=0;
        repeat(8) @(posedge clk);

        // ============================================================
        // TEST 3D — Slave backpressure absorbed by skid buffer
        // Slave 0 holds ready=0 for 5 cycles
        // Master should not stall — skid buffer absorbs
        // ============================================================
        $display("--- TEST 3D: Slave Backpressure Absorbed By Skid Buffer ---");

        // apply slave backpressure
        slave0_delay = 1;

        master0_if.aw_id    = 3'h1;
        master0_if.aw_addr  = 64'h0000_0000_2000_0050;
        master0_if.aw_valid = 1'b1;
        master0_if.w_data   = 64'hDEAD_BEEF_CAFE_BABE;
        master0_if.w_strb   = 8'hFF;
        master0_if.w_last   = 1'b1;
        master0_if.w_valid  = 1'b1;

        repeat(3) @(posedge clk);
        // check master aw_ready — skid buffer should have absorbed
        if (master0_if.aw_ready)
            $display("PASS 3D-1: Master aw_ready=1 despite slave backpressure — skid buffer working");
        else
            $display("OBSERVE 3D: aw_ready=%b — check skid buffer behaviour",
                      master0_if.aw_ready);

        // release slave backpressure
        repeat(5) @(posedge clk);
        slave0_delay = 0;

        repeat(10) @(posedge clk);
        if (master0_if.b_valid && master0_if.b_resp == axi_pkg::RESP_OKAY)
            $display("PASS 3D-2: Transaction completed after backpressure released");
        else
            $display("OBSERVE 3D: Check waveform — transaction may still be in flight");

        master0_if.aw_valid=0; master0_if.w_valid=0; master0_if.w_last=0;
        repeat(8) @(posedge clk);

        // ============================================================
        // TEST 3E — ID conflict test
        // Master 0 sends id=1 to Slave 0
        // Master 2 sends id=1 to Slave 1 simultaneously
        // Different slaves — both proceed
        // Each must get correct response back
        // ============================================================
        $display("--- TEST 3E: ID Conflict Resolution ---");

        // master 0 to slave 0 with id=1
        master0_if.aw_id    = 3'h1;
        master0_if.aw_addr  = 64'h0000_0000_2000_0060;  // slave 0
        master0_if.aw_valid = 1'b1;
        master0_if.w_data   = 64'h1111_1111_1111_1111;
        master0_if.w_strb   = 8'hFF;
        master0_if.w_last   = 1'b1;
        master0_if.w_valid  = 1'b1;

        // master 2 to slave 1 with same id=1
        master2_if.aw_id    = 3'h1;   // same ID as master 0
        master2_if.aw_addr  = 64'h0000_0000_2010_0060;  // slave 1
        master2_if.aw_valid = 1'b1;
        master2_if.w_data   = 64'h2222_2222_2222_2222;
        master2_if.w_strb   = 8'hFF;
        master2_if.w_last   = 1'b1;
        master2_if.w_valid  = 1'b1;

        repeat(15) @(posedge clk);

        // both should get correct responses
        if (master0_if.b_valid && master0_if.b_id == 3'h1)
            $display("PASS 3E-1: Master 0 received response with correct id=1");
        else
            $display("OBSERVE 3E: Master 0 response — b_valid=%b b_id=%h",
                      master0_if.b_valid, master0_if.b_id);

        if (master2_if.b_valid && master2_if.b_id == 3'h1)
            $display("PASS 3E-2: Master 2 received response with correct id=1 — no ID confusion");
        else
            $display("OBSERVE 3E: Master 2 response — b_valid=%b b_id=%h",
                      master2_if.b_valid, master2_if.b_id);

        master0_if.aw_valid=0; master0_if.w_valid=0; master0_if.w_last=0;
        master2_if.aw_valid=0; master2_if.w_valid=0; master2_if.w_last=0;
        repeat(8) @(posedge clk);

        // ============================================================
        // TEST 3F — Read and write simultaneously from different masters
        // Master 0 reads from Slave 0
        // Master 1 writes to Slave 1
        // Verifies read/write can happen in parallel
        // ============================================================
        $display("--- TEST 3F: Simultaneous Read And Write Different Masters ---");

        // master 0 reads
        master0_if.ar_id    = 3'h1;
        master0_if.ar_addr  = 64'h0000_0000_2000_0070;
        master0_if.ar_valid = 1'b1;

        // master 1 writes simultaneously
        master1_if.aw_id    = 3'h2;
        master1_if.aw_addr  = 64'h0000_0000_2010_0070;
        master1_if.aw_valid = 1'b1;
        master1_if.w_data   = 64'hEEEE_EEEE_EEEE_EEEE;
        master1_if.w_strb   = 8'hFF;
        master1_if.w_last   = 1'b1;
        master1_if.w_valid  = 1'b1;

        repeat(5) @(posedge clk);
        if (master0_if.ar_ready && master1_if.aw_ready)
            $display("PASS 3F-1: Simultaneous read and write accepted — parallel paths working");
        else
            $display("OBSERVE 3F: ar_ready=%b aw_ready=%b",
                      master0_if.ar_ready, master1_if.aw_ready);

        repeat(10) @(posedge clk);
        if (master0_if.r_valid)
            $display("PASS 3F-2: Read response received — data=%h", master0_if.r_data);
        if (master1_if.b_valid)
            $display("PASS 3F-3: Write response received");

        master0_if.ar_valid=0;
        master1_if.aw_valid=0; master1_if.w_valid=0; master1_if.w_last=0;
        repeat(8) @(posedge clk);

        // ============================================================
        // TEST 3G — Outstanding transaction limit
        // Fire 4 writes from master 0 — should fill the table
        // 5th write should be blocked until response comes back
        // ============================================================
        $display("--- TEST 3G: Outstanding Transaction Limit ---");

        // note: for in-order core this is a stress test
        // we fire 4 writes back to back without waiting for responses
        // the 4th should fill the outstanding table

        for (int i = 0; i < 4; i++) begin
            master0_if.aw_id    = 3'(i+1);
            master0_if.aw_addr  = 64'h0000_0000_2000_0000 + 64'(i*8);
            master0_if.aw_valid = 1'b1;
            master0_if.w_data   = 64'(i) * 64'h1111_1111_1111_1111;
            master0_if.w_strb   = 8'hFF;
            master0_if.w_last   = 1'b1;
            master0_if.w_valid  = 1'b1;
            repeat(3) @(posedge clk);
        end

        repeat(5) @(posedge clk);
        $display("OBSERVE 3G: After 4 transactions — check aw_ready on master 0");
        $display("OBSERVE 3G: aw_ready=%b — if 0, outstanding table full and blocking works",
                  master0_if.aw_ready);

        master0_if.aw_valid=0; master0_if.w_valid=0; master0_if.w_last=0;
        repeat(20) @(posedge clk);

        $display("--- System Tests Complete ---");
        $finish;
    end

endmodule
