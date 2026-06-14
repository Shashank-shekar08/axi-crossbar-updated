`timescale 1ns/1ps
`include "axi_pkg.sv"

// ================================================================
// Testbench 1 - Infrastructure Tests
// Tests skid buffer, arbiter, and ID remap in isolation
// ================================================================
module tb_infrastructure;

    // -------------------------------------------------------
    // Clock and reset
    // -------------------------------------------------------
    logic clk;
    logic rst_n;

    initial clk = 0;
    always #5 clk = ~clk;

    // ================================================================
    // TEST 1A - Skid Buffer
    // ================================================================
    localparam int unsigned SB_WIDTH = 8;

    logic [SB_WIDTH-1:0] sb_s_data, sb_m_data;
    logic                sb_s_valid, sb_s_ready;
    logic                sb_m_valid, sb_m_ready;

    axi_skid_buffer #(.DATA_WIDTH(SB_WIDTH)) i_skid (
        .clk     (clk),
        .rst_n   (rst_n),
        .s_data  (sb_s_data),
        .s_valid (sb_s_valid),
        .s_ready (sb_s_ready),
        .m_data  (sb_m_data),
        .m_valid (sb_m_valid),
        .m_ready (sb_m_ready)
    );

    // ================================================================
    // TEST 1B - Arbiter
    // ================================================================
    localparam int unsigned N_MASTERS = 4;
    localparam logic [N_MASTERS-1:0] PRIORITY = 4'b0101;

    logic [N_MASTERS-1:0] arb_req;
    logic [N_MASTERS-1:0] arb_grant;
    logic                 arb_done;
    logic                 arb_atomic_lock;
    logic [1:0]           arb_atomic_master;
    logic [N_MASTERS-1:0] arb_aw_full;
    logic [N_MASTERS-1:0] arb_ar_full;

    axi_arbiter #(
        .N_MASTERS       (N_MASTERS),
        .MASTER_PRIORITY (PRIORITY)
    ) i_arb (
        .clk                (clk),
        .rst_n              (rst_n),
        .req_i              (arb_req),
        .grant_o            (arb_grant),
        .transaction_done_i (arb_done),
        .atomic_lock_i      (arb_atomic_lock),
        .atomic_master_i    (arb_atomic_master),
        .aw_full_i          (arb_aw_full),
        .ar_full_i          (arb_ar_full)
    );

    // ================================================================
    // TEST 1C - ID Remap
    // has its own dedicated instance - no shared state with other tests
    // ================================================================
    localparam int unsigned ID_WIDTH    = 3;
    localparam int unsigned REMAP_WIDTH = ID_WIDTH + $clog2(N_MASTERS);

    logic [ID_WIDTH-1:0]    remap_s_aw_id_i;
    logic                   remap_s_aw_valid_i;
    logic                   remap_s_aw_ready_i;
    logic [ID_WIDTH-1:0]    remap_s_ar_id_i;
    logic                   remap_s_ar_valid_i;
    logic                   remap_s_ar_ready_i;
    logic [1:0]             remap_master_idx_i;
    logic [REMAP_WIDTH-1:0] remap_s_aw_id_o;
    logic [REMAP_WIDTH-1:0] remap_s_ar_id_o;
    logic [REMAP_WIDTH-1:0] remap_b_id_i;
    logic                   remap_b_valid_i;
    logic [REMAP_WIDTH-1:0] remap_r_id_i;
    logic                   remap_r_valid_i;
    logic [ID_WIDTH-1:0]    remap_b_id_o;
    logic [1:0]             remap_b_master_o;
    logic                   remap_b_valid_o;
    logic [ID_WIDTH-1:0]    remap_r_id_o;
    logic [1:0]             remap_r_master_o;
    logic                   remap_r_valid_o;
    logic                   remap_aw_full_o;
    logic                   remap_ar_full_o;

    axi_id_remap #(
        .N_MASTERS  (N_MASTERS),
        .ID_WIDTH   (ID_WIDTH),
        .DATA_WIDTH (64),
        .ADDR_WIDTH (64)
    ) i_remap (
        .clk            (clk),
        .rst_n          (rst_n),
        .s_aw_id_i      (remap_s_aw_id_i),
        .s_aw_valid_i   (remap_s_aw_valid_i),
        .s_aw_ready_i   (remap_s_aw_ready_i),
        .s_ar_id_i      (remap_s_ar_id_i),
        .s_ar_valid_i   (remap_s_ar_valid_i),
        .s_ar_ready_i   (remap_s_ar_ready_i),
        .master_idx_i   (remap_master_idx_i),
        .s_aw_id_o      (remap_s_aw_id_o),
        .s_ar_id_o      (remap_s_ar_id_o),
        .b_id_i         (remap_b_id_i),
        .b_valid_i      (remap_b_valid_i),
        .r_id_i         (remap_r_id_i),
        .r_valid_i      (remap_r_valid_i),
        .b_id_o         (remap_b_id_o),
        .b_master_o     (remap_b_master_o),
        .b_valid_o      (remap_b_valid_o),
        .r_id_o         (remap_r_id_o),
        .r_master_o     (remap_r_master_o),
        .r_valid_o      (remap_r_valid_o),
        .aw_full_o      (remap_aw_full_o),
        .ar_full_o      (remap_ar_full_o)
    );

    // ================================================================
    // Test sequence
    // ================================================================
    initial begin

        // initialise all signals
        rst_n              = 0;
        sb_s_data          = '0;
        sb_s_valid         = 0;
        sb_m_ready         = 0;
        arb_req            = '0;
        arb_done           = 0;
        arb_atomic_lock    = 0;
        arb_atomic_master  = '0;
        arb_aw_full        = '0;
        arb_ar_full        = '0;
        remap_s_aw_id_i    = '0;
        remap_s_aw_valid_i = 0;
        remap_s_aw_ready_i = 0;
        remap_s_ar_id_i    = '0;
        remap_s_ar_valid_i = 0;
        remap_s_ar_ready_i = 0;
        remap_master_idx_i = '0;
        remap_b_id_i       = '0;
        remap_b_valid_i    = 0;
        remap_r_id_i       = '0;
        remap_r_valid_i    = 0;

        repeat(4) @(posedge clk);
        rst_n = 1;
        repeat(4) @(posedge clk);

        // ============================================================
        // TEST 1A - Skid Buffer
        // ============================================================
        $display("--- TEST 1A: Skid Buffer ---");

        // send data when empty - zero latency
        sb_s_data  = 8'hAB;
        sb_s_valid = 1;
        sb_m_ready = 1;
        @(posedge clk);
        #1;
        if (sb_m_valid && sb_m_data == 8'hAB)
            $display("PASS 1A-1: Data passed through - zero latency when empty");
        else
            $display("FAIL 1A-1: Expected data=AB valid=1 got data=%h valid=%b",
                      sb_m_data, sb_m_valid);

        sb_s_valid = 0;
        sb_m_ready = 0;
        repeat(2) @(posedge clk);

        // send data with downstream stall
        sb_s_data  = 8'hCD;
        sb_s_valid = 1;
        sb_m_ready = 0;
        @(posedge clk);
        sb_s_data  = 8'hEF;
        @(posedge clk);
        #1;
        if (!sb_s_ready)
            $display("PASS 1A-2: s_ready=0 when skid full - backpressure correct");
        else
            $display("FAIL 1A-2: s_ready should be 0 when skid full");

        // release downstream
        sb_m_ready = 1;
        @(posedge clk);
        #1;
        if (sb_m_valid)
            $display("PASS 1A-3: Data drained after backpressure released");
        else
            $display("FAIL 1A-3: Data not available after backpressure released");

        sb_s_valid = 0;
        sb_m_ready = 0;
        repeat(4) @(posedge clk);

        // ============================================================
        // TEST 1B - Arbiter Priority
        // ============================================================
        $display("--- TEST 1B: Arbiter Priority ---");

        arb_req = 4'b0011;
        @(posedge clk);
        #1;
        if (arb_grant[0] && !arb_grant[1])
            $display("PASS 1B-1: High priority master 0 wins over low priority master 1");
        else
            $display("FAIL 1B-1: Expected grant[0]=1 grant[1]=0 got grant=%b", arb_grant);

        arb_done = 1;
        @(posedge clk);
        arb_done = 0;
        arb_req  = 4'b0010;
        @(posedge clk);
        #1;
        if (arb_grant[1])
            $display("PASS 1B-2: Low priority master 1 served when no high priority request");
        else
            $display("FAIL 1B-2: Expected grant[1]=1 got grant=%b", arb_grant);

        arb_done = 1;
        @(posedge clk);
        arb_done = 0;
        arb_req  = '0;
        repeat(2) @(posedge clk);

        // round robin between two high priority masters
        $display("--- TEST 1B: Arbiter Round Robin ---");
        arb_req = 4'b0101;
        @(posedge clk);
        #1;
        if (arb_grant[0] || arb_grant[2])
            $display("PASS 1B-3: One of two high priority masters granted");
        else
            $display("FAIL 1B-3: No grant when two high priority masters request");

        arb_done = 1;
        @(posedge clk);
        arb_done = 0;
        @(posedge clk);
        #1;
        if (arb_grant[0] || arb_grant[2])
            $display("PASS 1B-4: Second high priority master granted on next turn");
        else
            $display("FAIL 1B-4: Second master not granted after first completes");

        arb_done = 1;
        @(posedge clk);
        arb_done = 0;
        arb_req  = '0;
        repeat(2) @(posedge clk);

        // outstanding full blocking
        $display("--- TEST 1B: Arbiter Full Blocking ---");
        arb_aw_full = 4'b0001;
        arb_req     = 4'b0001;
        @(posedge clk);
        #1;
        if (!arb_grant[0])
            $display("PASS 1B-5: Master 0 blocked when aw_full=1");
        else
            $display("FAIL 1B-5: Master 0 should be blocked when full");

        arb_aw_full = '0;
        @(posedge clk);
        #1;
        if (arb_grant[0])
            $display("PASS 1B-6: Master 0 granted after full cleared");
        else
            $display("FAIL 1B-6: Master 0 not granted after full cleared");

        arb_done = 1;
        @(posedge clk);
        arb_done = 0;
        arb_req  = '0;
        repeat(4) @(posedge clk);

        // ============================================================
        // TEST 1C - ID Remapping
        // keep remap_s_aw_ready_i LOW during remapping tests
        // so transactions do NOT get counted in the outstanding table
        // ============================================================
        $display("--- TEST 1C: ID Remapping ---");

        // master 0 sends id=1
        // ready is LOW so no outstanding count increment
        remap_master_idx_i = 2'b00;
        remap_s_aw_id_i    = 3'b001;
        remap_s_aw_valid_i = 1;
        remap_s_aw_ready_i = 0;   // NOT ready - just check remapped output
        @(posedge clk);
        #1;
        if (remap_s_aw_id_o == {2'b00, 3'b001})
            $display("PASS 1C-1: Master 0 id=1 remapped to %b correctly",
                      remap_s_aw_id_o);
        else
            $display("FAIL 1C-1: Expected remapped id=%b got %b",
                      {2'b00, 3'b001}, remap_s_aw_id_o);

        remap_s_aw_valid_i = 0;
        repeat(2) @(posedge clk);

        // master 2 sends id=1
        remap_master_idx_i = 2'b10;
        remap_s_aw_id_i    = 3'b001;
        remap_s_aw_valid_i = 1;
        remap_s_aw_ready_i = 0;   // NOT ready - just check output
        @(posedge clk);
        #1;
        if (remap_s_aw_id_o == {2'b10, 3'b001})
            $display("PASS 1C-2: Master 2 id=1 remapped to %b - different from master 0",
                      remap_s_aw_id_o);
        else
            $display("FAIL 1C-2: Expected remapped id=%b got %b",
                      {2'b10, 3'b001}, remap_s_aw_id_o);

        remap_s_aw_valid_i = 0;
        remap_s_aw_ready_i = 0;
        repeat(2) @(posedge clk);

        // response decode - send remapped ID and verify decode
        remap_b_id_i    = {2'b01, 3'b011};
        remap_b_valid_i = 1;
        @(posedge clk);
        #1;
        if (remap_b_master_o == 2'b01 && remap_b_id_o == 3'b011)
            $display("PASS 1C-3: Response decoded - master=%b original_id=%b",
                      remap_b_master_o, remap_b_id_o);
        else
            $display("FAIL 1C-3: Decode wrong - master=%b id=%b expected master=01 id=011",
                      remap_b_master_o, remap_b_id_o);

        remap_b_valid_i = 0;
        repeat(4) @(posedge clk);

        // ============================================================
        // TEST 1C - Outstanding Full
        // start from clean state - aw_count=0 guaranteed because
        // all previous tests used remap_s_aw_ready_i=0
        // ============================================================
        $display("--- TEST 1C: Outstanding Full ---");

        remap_master_idx_i = 2'b00;
        remap_s_aw_ready_i = 1;   // NOW ready - transactions will be counted

        // fire 4 transactions with fixed IDs
        remap_s_aw_id_i    = 3'h1;
        remap_s_aw_valid_i = 1;
        @(posedge clk);

        remap_s_aw_id_i    = 3'h2;
        remap_s_aw_valid_i = 1;
        @(posedge clk);

        remap_s_aw_id_i    = 3'h3;
        remap_s_aw_valid_i = 1;
        @(posedge clk);

        remap_s_aw_id_i    = 3'h4;
        remap_s_aw_valid_i = 1;
        @(posedge clk);

        remap_s_aw_valid_i = 0;
        remap_s_aw_ready_i = 0;

        // wait for count to register
        repeat(2) @(posedge clk);
        #1;
        if (remap_aw_full_o)
            $display("PASS 1C-4: aw_full=1 after 4 outstanding transactions");
        else
            $display("FAIL 1C-4: aw_full should be 1 after 4 transactions");

        // send one response to free a slot
        remap_b_id_i    = {2'b00, 3'h1};
        remap_b_valid_i = 1;
        @(posedge clk);
        remap_b_valid_i = 0;

        // wait for count to update
        repeat(4) @(posedge clk);
        #1;
        if (!remap_aw_full_o)
            $display("PASS 1C-5: aw_full=0 after response - slot freed");
        else
            $display("FAIL 1C-5: aw_full should be 0 after response");

        repeat(4) @(posedge clk);

        $display("--- Infrastructure Tests Complete ---");
        $finish;
    end

endmodule