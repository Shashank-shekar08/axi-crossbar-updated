`include "axi_pkg.sv"

module axi_mux #(
    parameter int unsigned N_MASTERS  = 4,
    parameter int unsigned ADDR_WIDTH = 64,
    parameter int unsigned DATA_WIDTH = 64,
    parameter int unsigned ID_WIDTH   = 3,
    parameter int unsigned USER_WIDTH = 1
)(
    input  logic                      clk,
    input  logic                      rst_n,

    // master side signals - original ID width
    input  logic [N_MASTERS-1:0][ID_WIDTH-1:0]        m_aw_id,
    input  logic [N_MASTERS-1:0][ADDR_WIDTH-1:0]      m_aw_addr,
    input  axi_pkg::len_t    m_aw_len   [N_MASTERS],
    input  axi_pkg::size_t   m_aw_size  [N_MASTERS],
    input  axi_pkg::burst_t  m_aw_burst [N_MASTERS],
    input  logic [N_MASTERS-1:0]                       m_aw_lock,
    input  logic [N_MASTERS-1:0]                       m_aw_valid,
    output logic [N_MASTERS-1:0]                       m_aw_ready,

    input  logic [N_MASTERS-1:0][DATA_WIDTH-1:0]      m_w_data,
    input  logic [N_MASTERS-1:0][(DATA_WIDTH/8)-1:0]  m_w_strb,
    input  logic [N_MASTERS-1:0]                       m_w_last,
    input  logic [N_MASTERS-1:0]                       m_w_valid,
    output logic [N_MASTERS-1:0]                       m_w_ready,

    output logic [N_MASTERS-1:0][ID_WIDTH-1:0]        m_b_id,
    output axi_pkg::resp_t   m_b_resp   [N_MASTERS],
    output logic [N_MASTERS-1:0]                       m_b_valid,
    input  logic [N_MASTERS-1:0]                       m_b_ready,

    input  logic [N_MASTERS-1:0][ID_WIDTH-1:0]        m_ar_id,
    input  logic [N_MASTERS-1:0][ADDR_WIDTH-1:0]      m_ar_addr,
    input  axi_pkg::len_t    m_ar_len   [N_MASTERS],
    input  axi_pkg::size_t   m_ar_size  [N_MASTERS],
    input  axi_pkg::burst_t  m_ar_burst [N_MASTERS],
    input  logic [N_MASTERS-1:0]                       m_ar_lock,
    input  logic [N_MASTERS-1:0]                       m_ar_valid,
    output logic [N_MASTERS-1:0]                       m_ar_ready,

    output logic [N_MASTERS-1:0][ID_WIDTH-1:0]        m_r_id,
    output logic [N_MASTERS-1:0][DATA_WIDTH-1:0]      m_r_data,
    output axi_pkg::resp_t   m_r_resp   [N_MASTERS],
    output logic [N_MASTERS-1:0]                       m_r_last,
    output logic [N_MASTERS-1:0]                       m_r_valid,
    input  logic [N_MASTERS-1:0]                       m_r_ready,

    // slave side signals - remapped ID width (ID_WIDTH + master index bits)
    output logic [ID_WIDTH+$clog2(N_MASTERS)-1:0]     s_aw_id,
    output logic [ADDR_WIDTH-1:0]                      s_aw_addr,
    output axi_pkg::len_t                              s_aw_len,
    output axi_pkg::size_t                             s_aw_size,
    output axi_pkg::burst_t                            s_aw_burst,
    output logic                                       s_aw_lock,
    output logic                                       s_aw_valid,
    input  logic                                       s_aw_ready,

    output logic [DATA_WIDTH-1:0]                      s_w_data,
    output logic [(DATA_WIDTH/8)-1:0]                  s_w_strb,
    output logic                                       s_w_last,
    output logic                                       s_w_valid,
    input  logic                                       s_w_ready,

    input  logic [ID_WIDTH+$clog2(N_MASTERS)-1:0]     s_b_id,
    input  axi_pkg::resp_t                             s_b_resp,
    input  logic                                       s_b_valid,
    output logic                                       s_b_ready,

    output logic [ID_WIDTH+$clog2(N_MASTERS)-1:0]     s_ar_id,
    output logic [ADDR_WIDTH-1:0]                      s_ar_addr,
    output axi_pkg::len_t                              s_ar_len,
    output axi_pkg::size_t                             s_ar_size,
    output axi_pkg::burst_t                            s_ar_burst,
    output logic                                       s_ar_lock,
    output logic                                       s_ar_valid,
    input  logic                                       s_ar_ready,

    input  logic [ID_WIDTH+$clog2(N_MASTERS)-1:0]     s_r_id,
    input  logic [DATA_WIDTH-1:0]                      s_r_data,
    input  axi_pkg::resp_t                             s_r_resp,
    input  logic                                       s_r_last,
    input  logic                                       s_r_valid,
    output logic                                       s_r_ready,

    input  logic [N_MASTERS-1:0]                       grant_i,
    output logic                                       transaction_done_o,

    // atomic signals
    output logic                                       atomic_lock_o,
    output logic [$clog2(N_MASTERS)-1:0]               atomic_master_o
);

    localparam int unsigned REMAP_ID_WIDTH = ID_WIDTH + $clog2(N_MASTERS);

    // -------------------------------------------------------
    // Winner selection from one-hot grant
    // -------------------------------------------------------
    logic [$clog2(N_MASTERS)-1:0] winner;
    logic [$clog2(N_MASTERS)-1:0] locked_winner;

    always_comb begin
        winner = '0;
        for (int i = 0; i < N_MASTERS; i++) begin
            if (grant_i[i]) winner = i[$clog2(N_MASTERS)-1:0];
        end
    end

    // -------------------------------------------------------
    // Burst tracking
    // -------------------------------------------------------
    logic burst_active;
    logic aw_handshake;
    logic w_last_seen;
    logic b_done;

    assign aw_handshake = s_aw_valid && s_aw_ready;
    assign w_last_seen  = s_w_valid  && s_w_ready && s_w_last;
    assign b_done       = s_b_valid  && m_b_ready[locked_winner];

    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            burst_active  <= 1'b0;
            locked_winner <= '0;
        end else begin
            if (aw_handshake && !burst_active) begin
                burst_active  <= 1'b1;
                locked_winner <= winner;
            end else if (w_last_seen && b_done) begin
                burst_active  <= 1'b0;
            end
        end
    end

    // -------------------------------------------------------
    // Atomic tracking
    // -------------------------------------------------------
    logic atomic_active;

    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            atomic_active <= 1'b0;
        end else begin
            if (aw_handshake && m_aw_lock[winner] && !atomic_active)
                atomic_active <= 1'b1;
            else if (w_last_seen && b_done && atomic_active)
                atomic_active <= 1'b0;
        end
    end

    assign atomic_lock_o   = atomic_active;
    assign atomic_master_o = locked_winner;

    // -------------------------------------------------------
    // Active winner
    // -------------------------------------------------------
    logic [$clog2(N_MASTERS)-1:0] active_winner;
    assign active_winner = burst_active ? locked_winner : winner;

    // -------------------------------------------------------
    // AW channel - forward to slave with remapped ID
    // -------------------------------------------------------
    always_comb begin
        s_aw_id    = '0;
        s_aw_addr  = '0;
        s_aw_len   = '0;
        s_aw_size  = '0;
        s_aw_burst = axi_pkg::BURST_INCR;
        s_aw_lock  = '0;
        s_aw_valid = '0;
        m_aw_ready = '0;

        if (|grant_i && !burst_active) begin
            // remap ID - prepend master index
            s_aw_id              = {active_winner,
                                    m_aw_id[active_winner]};
            s_aw_addr            = m_aw_addr  [active_winner];
            s_aw_len             = m_aw_len   [active_winner];
            s_aw_size            = m_aw_size  [active_winner];
            s_aw_burst           = m_aw_burst [active_winner];
            s_aw_lock            = m_aw_lock  [active_winner];
            s_aw_valid           = m_aw_valid [active_winner];
            m_aw_ready[active_winner] = s_aw_ready;
        end
    end

    // -------------------------------------------------------
    // W channel
    // -------------------------------------------------------
    always_comb begin
        s_w_data   = '0;
        s_w_strb   = '0;
        s_w_last   = '0;
        s_w_valid  = '0;
        m_w_ready  = '0;

        if (|grant_i || burst_active) begin
            s_w_data                 = m_w_data  [active_winner];
            s_w_strb                 = m_w_strb  [active_winner];
            s_w_last                 = m_w_last  [active_winner];
            s_w_valid                = m_w_valid [active_winner];
            m_w_ready[active_winner] = s_w_ready;
        end
    end

    // -------------------------------------------------------
    // B channel - decode remapped ID to find correct master
    // -------------------------------------------------------
    always_comb begin
        m_b_id    = '0;
        m_b_valid = '0;
        s_b_ready = '0;
        for (int i = 0; i < N_MASTERS; i++)
            m_b_resp[i] = axi_pkg::RESP_OKAY;

        if (s_b_valid) begin
            // extract master index from upper bits of remapped ID
            automatic logic [$clog2(N_MASTERS)-1:0] b_master;
            automatic logic [ID_WIDTH-1:0]           b_orig_id;
            b_master  = s_b_id[REMAP_ID_WIDTH-1:ID_WIDTH];
            b_orig_id = s_b_id[ID_WIDTH-1:0];

            m_b_id   [b_master] = b_orig_id;
            m_b_resp [b_master] = s_b_resp;
            m_b_valid[b_master] = 1'b1;
            s_b_ready           = m_b_ready[b_master];
        end
    end

    // -------------------------------------------------------
    // AR channel - remapped ID
    // -------------------------------------------------------
    always_comb begin
        s_ar_id    = '0;
        s_ar_addr  = '0;
        s_ar_len   = '0;
        s_ar_size  = '0;
        s_ar_burst = axi_pkg::BURST_INCR;
        s_ar_lock  = '0;
        s_ar_valid = '0;
        m_ar_ready = '0;

        if (|grant_i && !burst_active) begin
            s_ar_id              = {active_winner,
                                    m_ar_id[active_winner]};
            s_ar_addr            = m_ar_addr  [active_winner];
            s_ar_len             = m_ar_len   [active_winner];
            s_ar_size            = m_ar_size  [active_winner];
            s_ar_burst           = m_ar_burst [active_winner];
            s_ar_lock            = m_ar_lock  [active_winner];
            s_ar_valid           = m_ar_valid [active_winner];
            m_ar_ready[active_winner] = s_ar_ready;
        end
    end

    // -------------------------------------------------------
    // R channel - decode remapped ID
    // -------------------------------------------------------
    always_comb begin
        m_r_id    = '0;
        m_r_data  = '0;
        m_r_last  = '0;
        m_r_valid = '0;
        s_r_ready = '0;
        for (int i = 0; i < N_MASTERS; i++)
            m_r_resp[i] = axi_pkg::RESP_OKAY;

        if (s_r_valid) begin
            automatic logic [$clog2(N_MASTERS)-1:0] r_master;
            automatic logic [ID_WIDTH-1:0]           r_orig_id;
            r_master  = s_r_id[REMAP_ID_WIDTH-1:ID_WIDTH];
            r_orig_id = s_r_id[ID_WIDTH-1:0];

            m_r_id   [r_master] = r_orig_id;
            m_r_data [r_master] = s_r_data;
            m_r_resp [r_master] = s_r_resp;
            m_r_last [r_master] = s_r_last;
            m_r_valid[r_master] = 1'b1;
            s_r_ready           = m_r_ready[r_master];
        end
    end

    // -------------------------------------------------------
    // Transaction done
    // -------------------------------------------------------
    assign transaction_done_o =
        (burst_active & w_last_seen & b_done) |
        (|grant_i & s_r_valid & s_r_last & m_r_ready[active_winner]);

endmodule