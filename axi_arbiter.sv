module axi_arbiter #(
    parameter int unsigned N_MASTERS     = 4,
    parameter int unsigned N_SLAVES      = 4,
    parameter logic [N_MASTERS-1:0] MASTER_PRIORITY = 4'b1010
)(
    input  logic                    clk,
    input  logic                    rst_n,

    // request signals
    input  logic [N_MASTERS-1:0]    req_i,

    // grant signals
    output logic [N_MASTERS-1:0]    grant_o,

    // transaction done
    input  logic                    transaction_done_i,

    // atomic lock signals
    input  logic                              atomic_lock_i,
    input  logic [$clog2(N_MASTERS)-1:0]      atomic_master_i,

    // outstanding transaction full signals
    // when high - that master has 4 in-flight transactions
    // arbiter must not grant until a slot frees
    input  logic [N_MASTERS-1:0]              aw_full_i,
    input  logic [N_MASTERS-1:0]              ar_full_i
);

    // -------------------------------------------------------
    // Last grant register for round robin
    // -------------------------------------------------------
    logic [$clog2(N_MASTERS)-1:0] last_grant;

    // -------------------------------------------------------
    // Atomic active register
    // -------------------------------------------------------
    logic atomic_active;

    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            atomic_active <= 1'b0;
        end else begin
            if (atomic_lock_i && !atomic_active)
                atomic_active <= 1'b1;
            else if (transaction_done_i && atomic_active)
                atomic_active <= 1'b0;
        end
    end

    // -------------------------------------------------------
    // Round robin state
    // -------------------------------------------------------
    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            last_grant <= '0;
        end else if (transaction_done_i && |grant_o && !atomic_active) begin
            last_grant <= last_grant + 1;
        end
    end

    // -------------------------------------------------------
    // Two priority tier grant logic
    // with outstanding transaction blocking
    //
    // A master can only be granted if:
    // 1. It has a request
    // 2. Its outstanding table is not full
    // 3. It matches the current priority tier being checked
    // -------------------------------------------------------
    always_comb begin
        grant_o = '0;

        if (atomic_active) begin
            // atomic mode - only locked master proceeds
            // still check full signal for safety
            if (req_i[atomic_master_i] &&
                !aw_full_i[atomic_master_i])
                grant_o[atomic_master_i] = 1'b1;

        end else begin

            // -----------------------------------------------
            // Tier 1 - high priority masters first (L1I)
            // only grant if not full
            // -----------------------------------------------
            for (int i = 0; i < N_MASTERS; i++) begin
                automatic int idx;
                idx = (last_grant + i) % N_MASTERS;
                if (req_i[idx]            &&
                    MASTER_PRIORITY[idx]  &&
                    !aw_full_i[idx]       &&
                    !ar_full_i[idx]) begin
                    grant_o[idx] = 1'b1;
                    break;
                end
            end

            // -----------------------------------------------
            // Tier 2 - low priority masters (L1D)
            // only if no high priority request and not full
            // -----------------------------------------------
            if (grant_o == '0) begin
                for (int i = 0; i < N_MASTERS; i++) begin
                    automatic int idx;
                    idx = (last_grant + i) % N_MASTERS;
                    if (req_i[idx]           &&
                        !MASTER_PRIORITY[idx] &&
                        !aw_full_i[idx]       &&
                        !ar_full_i[idx]) begin
                        grant_o[idx] = 1'b1;
                        break;
                    end
                end
            end

        end
    end

endmodule