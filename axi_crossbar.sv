`include "axi_pkg.sv"
`include "axi_if.sv"

module axi_crossbar #(
    parameter int unsigned N_MASTERS  = 4,
    parameter int unsigned N_SLAVES   = 4,
    parameter int unsigned ADDR_WIDTH = 64,
    parameter int unsigned DATA_WIDTH = 64,
    parameter int unsigned ID_WIDTH   = 3,
    parameter int unsigned USER_WIDTH = 1,

    parameter logic [N_MASTERS-1:0] MASTER_PRIORITY = 4'b0101,

    parameter logic [N_SLAVES-1:0][ADDR_WIDTH-1:0] SLAVE_ADDR_START = '{
        64'h0000_0000_4004_0000,
        64'h0000_0000_2020_0000,
        64'h0000_0000_2010_0000,
        64'h0000_0000_2000_0000
    },
    parameter logic [N_SLAVES-1:0][ADDR_WIDTH-1:0] SLAVE_ADDR_END = '{
        64'h0000_0000_4004_0FFF,
        64'h0000_0000_202F_FFFF,
        64'h0000_0000_201F_FFFF,
        64'h0000_0000_200F_FFFF
    }
)(
    input logic clk,
    input logic rst_n,

    axi_if.slave  master_ports [N_MASTERS],
    axi_if.master slave_ports  [N_SLAVES]
);

    localparam int unsigned REMAP_ID_WIDTH = ID_WIDTH + $clog2(N_MASTERS);

    // -------------------------------------------------------
    // Packed channel widths for master entry skid buffers
    // -------------------------------------------------------
    localparam int unsigned AW_WIDTH = ID_WIDTH + ADDR_WIDTH + 8 + 3 + 2 + 1;
    localparam int unsigned W_WIDTH  = DATA_WIDTH + (DATA_WIDTH/8) + 1;
    localparam int unsigned B_WIDTH  = ID_WIDTH + 2;
    localparam int unsigned AR_WIDTH = ID_WIDTH + ADDR_WIDTH + 8 + 3 + 2 + 1;
    localparam int unsigned R_WIDTH  = ID_WIDTH + DATA_WIDTH + 2 + 1;

    // -------------------------------------------------------
    // Internal flat signals after master skid buffers
    // -------------------------------------------------------
    logic [N_MASTERS-1:0][ID_WIDTH-1:0]       m_aw_id;
    logic [N_MASTERS-1:0][ADDR_WIDTH-1:0]     m_aw_addr;
    axi_pkg::len_t   m_aw_len   [N_MASTERS];
    axi_pkg::size_t  m_aw_size  [N_MASTERS];
    axi_pkg::burst_t m_aw_burst [N_MASTERS];
    logic [N_MASTERS-1:0]                      m_aw_lock;
    logic [N_MASTERS-1:0]                      m_aw_valid;
    logic [N_MASTERS-1:0]                      m_aw_ready;

    logic [N_MASTERS-1:0][DATA_WIDTH-1:0]     m_w_data;
    logic [N_MASTERS-1:0][(DATA_WIDTH/8)-1:0] m_w_strb;
    logic [N_MASTERS-1:0]                      m_w_last;
    logic [N_MASTERS-1:0]                      m_w_valid;
    logic [N_MASTERS-1:0]                      m_w_ready;

    logic [N_MASTERS-1:0][ID_WIDTH-1:0]       m_b_id;
    axi_pkg::resp_t  m_b_resp   [N_MASTERS];
    logic [N_MASTERS-1:0]                      m_b_valid;
    logic [N_MASTERS-1:0]                      m_b_ready;

    logic [N_MASTERS-1:0][ID_WIDTH-1:0]       m_ar_id;
    logic [N_MASTERS-1:0][ADDR_WIDTH-1:0]     m_ar_addr;
    axi_pkg::len_t   m_ar_len   [N_MASTERS];
    axi_pkg::size_t  m_ar_size  [N_MASTERS];
    axi_pkg::burst_t m_ar_burst [N_MASTERS];
    logic [N_MASTERS-1:0]                      m_ar_lock;
    logic [N_MASTERS-1:0]                      m_ar_valid;
    logic [N_MASTERS-1:0]                      m_ar_ready;

    logic [N_MASTERS-1:0][ID_WIDTH-1:0]       m_r_id;
    logic [N_MASTERS-1:0][DATA_WIDTH-1:0]     m_r_data;
    axi_pkg::resp_t  m_r_resp   [N_MASTERS];
    logic [N_MASTERS-1:0]                      m_r_last;
    logic [N_MASTERS-1:0]                      m_r_valid;
    logic [N_MASTERS-1:0]                      m_r_ready;

    // -------------------------------------------------------
    // Slave side flat signals - remapped ID width
    // -------------------------------------------------------
    logic [N_SLAVES-1:0][REMAP_ID_WIDTH-1:0]  s_aw_id;
    logic [N_SLAVES-1:0][ADDR_WIDTH-1:0]      s_aw_addr;
    axi_pkg::len_t   s_aw_len   [N_SLAVES];
    axi_pkg::size_t  s_aw_size  [N_SLAVES];
    axi_pkg::burst_t s_aw_burst [N_SLAVES];
    logic [N_SLAVES-1:0]                       s_aw_lock;
    logic [N_SLAVES-1:0]                       s_aw_valid;
    logic [N_SLAVES-1:0]                       s_aw_ready;

    logic [N_SLAVES-1:0][DATA_WIDTH-1:0]      s_w_data;
    logic [N_SLAVES-1:0][(DATA_WIDTH/8)-1:0]  s_w_strb;
    logic [N_SLAVES-1:0]                       s_w_last;
    logic [N_SLAVES-1:0]                       s_w_valid;
    logic [N_SLAVES-1:0]                       s_w_ready;

    logic [N_SLAVES-1:0][REMAP_ID_WIDTH-1:0]  s_b_id;
    axi_pkg::resp_t  s_b_resp   [N_SLAVES];
    logic [N_SLAVES-1:0]                       s_b_valid;
    logic [N_SLAVES-1:0]                       s_b_ready;

    logic [N_SLAVES-1:0][REMAP_ID_WIDTH-1:0]  s_ar_id;
    logic [N_SLAVES-1:0][ADDR_WIDTH-1:0]      s_ar_addr;
    axi_pkg::len_t   s_ar_len   [N_SLAVES];
    axi_pkg::size_t  s_ar_size  [N_SLAVES];
    axi_pkg::burst_t s_ar_burst [N_SLAVES];
    logic [N_SLAVES-1:0]                       s_ar_lock;
    logic [N_SLAVES-1:0]                       s_ar_valid;
    logic [N_SLAVES-1:0]                       s_ar_ready;

    logic [N_SLAVES-1:0][REMAP_ID_WIDTH-1:0]  s_r_id;
    logic [N_SLAVES-1:0][DATA_WIDTH-1:0]      s_r_data;
    axi_pkg::resp_t  s_r_resp   [N_SLAVES];
    logic [N_SLAVES-1:0]                       s_r_last;
    logic [N_SLAVES-1:0]                       s_r_valid;
    logic [N_SLAVES-1:0]                       s_r_ready;

    // -------------------------------------------------------
    // Arbiter signals
    // -------------------------------------------------------
    logic [N_SLAVES-1:0][N_MASTERS-1:0]  arb_req;
    logic [N_SLAVES-1:0][N_MASTERS-1:0]  arb_grant;
    logic [N_SLAVES-1:0]                 arb_done;
    logic [N_SLAVES-1:0]                 arb_atomic_lock;
    logic [N_SLAVES-1:0][$clog2(N_MASTERS)-1:0] arb_atomic_master;

    // outstanding full signals per slave per master
    logic [N_SLAVES-1:0][N_MASTERS-1:0]  arb_aw_full;
    logic [N_SLAVES-1:0][N_MASTERS-1:0]  arb_ar_full;

    // -------------------------------------------------------
    // Address decoder outputs
    // -------------------------------------------------------
    logic [N_MASTERS-1:0][$clog2(N_SLAVES)-1:0]  master_slave_sel;
    logic [N_MASTERS-1:0]                         master_decode_err;

    // -------------------------------------------------------
    // Master entry skid buffers
    // -------------------------------------------------------
    generate
        for (genvar m = 0; m < N_MASTERS; m++) begin : gen_master_skid

            logic [AW_WIDTH-1:0] aw_in, aw_out;
            logic aw_in_valid, aw_in_ready;
            logic aw_out_valid, aw_out_ready;

            assign aw_in = {
                master_ports[m].aw_id,
                master_ports[m].aw_addr,
                master_ports[m].aw_len,
                master_ports[m].aw_size,
                master_ports[m].aw_burst,
                master_ports[m].aw_lock
            };
            assign aw_in_valid              = master_ports[m].aw_valid;
            assign master_ports[m].aw_ready = aw_in_ready;

            axi_skid_buffer #(.DATA_WIDTH(AW_WIDTH)) i_aw_skid (
                .clk     (clk),   .rst_n   (rst_n),
                .s_data  (aw_in), .s_valid (aw_in_valid),
                .s_ready (aw_in_ready),
                .m_data  (aw_out),.m_valid (aw_out_valid),
                .m_ready (aw_out_ready)
            );

            assign {
                m_aw_id[m], m_aw_addr[m], m_aw_len[m],
                m_aw_size[m], m_aw_burst[m], m_aw_lock[m]
            } = aw_out;
            assign m_aw_valid[m] = aw_out_valid;
            assign aw_out_ready  = m_aw_ready[m];

            // W channel
            logic [W_WIDTH-1:0] w_in, w_out;
            logic w_in_valid, w_in_ready, w_out_valid, w_out_ready;

            assign w_in = {
                master_ports[m].w_data,
                master_ports[m].w_strb,
                master_ports[m].w_last
            };
            assign w_in_valid              = master_ports[m].w_valid;
            assign master_ports[m].w_ready = w_in_ready;

            axi_skid_buffer #(.DATA_WIDTH(W_WIDTH)) i_w_skid (
                .clk(clk), .rst_n(rst_n),
                .s_data(w_in), .s_valid(w_in_valid), .s_ready(w_in_ready),
                .m_data(w_out), .m_valid(w_out_valid), .m_ready(w_out_ready)
            );

            assign {m_w_data[m], m_w_strb[m], m_w_last[m]} = w_out;
            assign m_w_valid[m] = w_out_valid;
            assign w_out_ready  = m_w_ready[m];

            // B channel - response back to master
            logic [B_WIDTH-1:0] b_in, b_out;
            logic b_in_valid, b_in_ready, b_out_valid, b_out_ready;

            assign b_in             = {m_b_id[m], m_b_resp[m]};
            assign b_in_valid       = m_b_valid[m];
            assign m_b_ready[m]     = b_in_ready;

            axi_skid_buffer #(.DATA_WIDTH(B_WIDTH)) i_b_skid (
                .clk(clk), .rst_n(rst_n),
                .s_data(b_in), .s_valid(b_in_valid), .s_ready(b_in_ready),
                .m_data(b_out), .m_valid(b_out_valid), .m_ready(b_out_ready)
            );

            assign {master_ports[m].b_id, master_ports[m].b_resp} = b_out;
            assign master_ports[m].b_valid = b_out_valid;
            assign b_out_ready = master_ports[m].b_ready;

            // AR channel
            logic [AR_WIDTH-1:0] ar_in, ar_out;
            logic ar_in_valid, ar_in_ready, ar_out_valid, ar_out_ready;

            assign ar_in = {
                master_ports[m].ar_id,
                master_ports[m].ar_addr,
                master_ports[m].ar_len,
                master_ports[m].ar_size,
                master_ports[m].ar_burst,
                master_ports[m].ar_lock
            };
            assign ar_in_valid              = master_ports[m].ar_valid;
            assign master_ports[m].ar_ready = ar_in_ready;

            axi_skid_buffer #(.DATA_WIDTH(AR_WIDTH)) i_ar_skid (
                .clk(clk), .rst_n(rst_n),
                .s_data(ar_in), .s_valid(ar_in_valid), .s_ready(ar_in_ready),
                .m_data(ar_out), .m_valid(ar_out_valid), .m_ready(ar_out_ready)
            );

            assign {
                m_ar_id[m], m_ar_addr[m], m_ar_len[m],
                m_ar_size[m], m_ar_burst[m], m_ar_lock[m]
            } = ar_out;
            assign m_ar_valid[m] = ar_out_valid;
            assign ar_out_ready  = m_ar_ready[m];

            // R channel - read data back to master
            logic [R_WIDTH-1:0] r_in, r_out;
            logic r_in_valid, r_in_ready, r_out_valid, r_out_ready;

            assign r_in = {
                m_r_id[m], m_r_data[m],
                m_r_resp[m], m_r_last[m]
            };
            assign r_in_valid   = m_r_valid[m];
            assign m_r_ready[m] = r_in_ready;

            axi_skid_buffer #(.DATA_WIDTH(R_WIDTH)) i_r_skid (
                .clk(clk), .rst_n(rst_n),
                .s_data(r_in), .s_valid(r_in_valid), .s_ready(r_in_ready),
                .m_data(r_out), .m_valid(r_out_valid), .m_ready(r_out_ready)
            );

            assign {
                master_ports[m].r_id,
                master_ports[m].r_data,
                master_ports[m].r_resp,
                master_ports[m].r_last
            } = r_out;
            assign master_ports[m].r_valid = r_out_valid;
            assign r_out_ready = master_ports[m].r_ready;

            // unused interface signals
            assign master_ports[m].b_user = '0;
            assign master_ports[m].r_user = '0;
        end
    endgenerate

    // -------------------------------------------------------
    // Generate address decoders
    // -------------------------------------------------------
    generate
        for (genvar m = 0; m < N_MASTERS; m++) begin : gen_addr_dec
            axi_addr_decoder #(
                .N_SLAVES   (N_SLAVES),
                .ADDR_WIDTH (ADDR_WIDTH)
            ) i_addr_dec (
                .addr_i         (m_aw_addr[m]),
                .start_addr_i   (SLAVE_ADDR_START),
                .end_addr_i     (SLAVE_ADDR_END),
                .slave_sel_o    (),
                .decode_error_o (master_decode_err[m])
            );

            always_comb begin
                master_slave_sel[m] = '0;
                for (int s = 0; s < N_SLAVES; s++) begin
                    if (m_aw_addr[m] >= SLAVE_ADDR_START[s] &&
                        m_aw_addr[m] <= SLAVE_ADDR_END[s]) begin
                        master_slave_sel[m] = s[$clog2(N_SLAVES)-1:0];
                    end
                end
            end
        end
    endgenerate

    // -------------------------------------------------------
    // Internal crossbar matrix wires
    // -------------------------------------------------------
    logic [N_MASTERS-1:0][N_SLAVES-1:0][ID_WIDTH-1:0]       xbar_aw_id;
    logic [N_MASTERS-1:0][N_SLAVES-1:0][ADDR_WIDTH-1:0]     xbar_aw_addr;
    axi_pkg::len_t    xbar_aw_len   [N_MASTERS][N_SLAVES];
    axi_pkg::size_t   xbar_aw_size  [N_MASTERS][N_SLAVES];
    axi_pkg::burst_t  xbar_aw_burst [N_MASTERS][N_SLAVES];
    logic [N_MASTERS-1:0][N_SLAVES-1:0]                      xbar_aw_lock;
    logic [N_MASTERS-1:0][N_SLAVES-1:0]                      xbar_aw_valid;
    logic [N_MASTERS-1:0][N_SLAVES-1:0]                      xbar_aw_ready;

    logic [N_MASTERS-1:0][N_SLAVES-1:0][DATA_WIDTH-1:0]     xbar_w_data;
    logic [N_MASTERS-1:0][N_SLAVES-1:0][(DATA_WIDTH/8)-1:0] xbar_w_strb;
    logic [N_MASTERS-1:0][N_SLAVES-1:0]                      xbar_w_last;
    logic [N_MASTERS-1:0][N_SLAVES-1:0]                      xbar_w_valid;
    logic [N_MASTERS-1:0][N_SLAVES-1:0]                      xbar_w_ready;

    logic [N_MASTERS-1:0][N_SLAVES-1:0][ID_WIDTH-1:0]       xbar_b_id;
    axi_pkg::resp_t   xbar_b_resp   [N_MASTERS][N_SLAVES];
    logic [N_MASTERS-1:0][N_SLAVES-1:0]                      xbar_b_valid;
    logic [N_MASTERS-1:0][N_SLAVES-1:0]                      xbar_b_ready;

    logic [N_MASTERS-1:0][N_SLAVES-1:0][ID_WIDTH-1:0]       xbar_ar_id;
    logic [N_MASTERS-1:0][N_SLAVES-1:0][ADDR_WIDTH-1:0]     xbar_ar_addr;
    axi_pkg::len_t    xbar_ar_len   [N_MASTERS][N_SLAVES];
    axi_pkg::size_t   xbar_ar_size  [N_MASTERS][N_SLAVES];
    axi_pkg::burst_t  xbar_ar_burst [N_MASTERS][N_SLAVES];
    logic [N_MASTERS-1:0][N_SLAVES-1:0]                      xbar_ar_lock;
    logic [N_MASTERS-1:0][N_SLAVES-1:0]                      xbar_ar_valid;
    logic [N_MASTERS-1:0][N_SLAVES-1:0]                      xbar_ar_ready;

    logic [N_MASTERS-1:0][N_SLAVES-1:0][ID_WIDTH-1:0]       xbar_r_id;
    logic [N_MASTERS-1:0][N_SLAVES-1:0][DATA_WIDTH-1:0]     xbar_r_data;
    axi_pkg::resp_t   xbar_r_resp   [N_MASTERS][N_SLAVES];
    logic [N_MASTERS-1:0][N_SLAVES-1:0]                      xbar_r_last;
    logic [N_MASTERS-1:0][N_SLAVES-1:0]                      xbar_r_valid;
    logic [N_MASTERS-1:0][N_SLAVES-1:0]                      xbar_r_ready;

    // -------------------------------------------------------
    // Generate demuxes
    // -------------------------------------------------------
    generate
        for (genvar m = 0; m < N_MASTERS; m++) begin : gen_demux
            axi_demux #(
                .N_SLAVES   (N_SLAVES),
                .ADDR_WIDTH (ADDR_WIDTH),
                .DATA_WIDTH (DATA_WIDTH),
                .ID_WIDTH   (ID_WIDTH),
                .USER_WIDTH (USER_WIDTH)
            ) i_demux (
                .clk             (clk),
                .rst_n           (rst_n),
                .m_aw_id         (m_aw_id   [m]),
                .m_aw_addr       (m_aw_addr  [m]),
                .m_aw_len        (m_aw_len   [m]),
                .m_aw_size       (m_aw_size  [m]),
                .m_aw_burst      (m_aw_burst [m]),
                .m_aw_valid      (m_aw_valid [m]),
                .m_aw_ready      (m_aw_ready [m]),
                .m_w_data        (m_w_data  [m]),
                .m_w_strb        (m_w_strb  [m]),
                .m_w_last        (m_w_last  [m]),
                .m_w_valid       (m_w_valid [m]),
                .m_w_ready       (m_w_ready [m]),
                .m_b_id          (m_b_id   [m]),
                .m_b_resp        (m_b_resp  [m]),
                .m_b_valid       (m_b_valid [m]),
                .m_b_ready       (m_b_ready [m]),
                .m_ar_id         (m_ar_id   [m]),
                .m_ar_addr       (m_ar_addr  [m]),
                .m_ar_len        (m_ar_len   [m]),
                .m_ar_size       (m_ar_size  [m]),
                .m_ar_burst      (m_ar_burst [m]),
                .m_ar_valid      (m_ar_valid [m]),
                .m_ar_ready      (m_ar_ready [m]),
                .m_r_id          (m_r_id   [m]),
                .m_r_data        (m_r_data  [m]),
                .m_r_resp        (m_r_resp  [m]),
                .m_r_last        (m_r_last  [m]),
                .m_r_valid       (m_r_valid [m]),
                .m_r_ready       (m_r_ready [m]),
                .s_aw_id         (xbar_aw_id   [m]),
                .s_aw_addr       (xbar_aw_addr  [m]),
                .s_aw_len        (xbar_aw_len   [m]),
                .s_aw_size       (xbar_aw_size  [m]),
                .s_aw_burst      (xbar_aw_burst [m]),
                .s_aw_valid      (xbar_aw_valid [m]),
                .s_aw_ready      (xbar_aw_ready [m]),
                .s_w_data        (xbar_w_data  [m]),
                .s_w_strb        (xbar_w_strb  [m]),
                .s_w_last        (xbar_w_last  [m]),
                .s_w_valid       (xbar_w_valid [m]),
                .s_w_ready       (xbar_w_ready [m]),
                .s_b_id          (xbar_b_id   [m]),
                .s_b_resp        (xbar_b_resp  [m]),
                .s_b_valid       (xbar_b_valid [m]),
                .s_b_ready       (xbar_b_ready [m]),
                .s_ar_id         (xbar_ar_id   [m]),
                .s_ar_addr       (xbar_ar_addr  [m]),
                .s_ar_len        (xbar_ar_len   [m]),
                .s_ar_size       (xbar_ar_size  [m]),
                .s_ar_burst      (xbar_ar_burst [m]),
                .s_ar_valid      (xbar_ar_valid [m]),
                .s_ar_ready      (xbar_ar_ready [m]),
                .s_r_id          (xbar_r_id   [m]),
                .s_r_data        (xbar_r_data  [m]),
                .s_r_resp        (xbar_r_resp  [m]),
                .s_r_last        (xbar_r_last  [m]),
                .s_r_valid       (xbar_r_valid [m]),
                .s_r_ready       (xbar_r_ready [m]),
                .slave_select_i  (master_slave_sel [m]),
                .decode_error_i  (master_decode_err[m])
            );
        end
    endgenerate

    // -------------------------------------------------------
    // Arbiter request wiring
    // -------------------------------------------------------
    always_comb begin
        arb_req = '0;
        for (int m = 0; m < N_MASTERS; m++) begin
            for (int s = 0; s < N_SLAVES; s++) begin
                arb_req[s][m] = xbar_aw_valid[m][s] | xbar_ar_valid[m][s];
            end
        end
    end

    // -------------------------------------------------------
    // Generate arbiters - with full signals from id remap
    // -------------------------------------------------------
    generate
        for (genvar s = 0; s < N_SLAVES; s++) begin : gen_arb
            axi_arbiter #(
                .N_MASTERS       (N_MASTERS),
                .MASTER_PRIORITY (MASTER_PRIORITY)
            ) i_arb (
                .clk                (clk),
                .rst_n              (rst_n),
                .req_i              (arb_req          [s]),
                .grant_o            (arb_grant        [s]),
                .transaction_done_i (arb_done         [s]),
                .atomic_lock_i      (arb_atomic_lock  [s]),
                .atomic_master_i    (arb_atomic_master[s]),
                .aw_full_i          (arb_aw_full      [s]),
                .ar_full_i          (arb_ar_full      [s])
            );
        end
    endgenerate

    // -------------------------------------------------------
    // Generate muxes with slave exit skid buffers
    // and axi_id_remap for outstanding transaction tracking
    // -------------------------------------------------------
    generate
        for (genvar s = 0; s < N_SLAVES; s++) begin : gen_mux

            localparam int unsigned S_AW_WIDTH =
                REMAP_ID_WIDTH + ADDR_WIDTH + 8 + 3 + 2 + 1;
            localparam int unsigned S_W_WIDTH  =
                DATA_WIDTH + (DATA_WIDTH/8) + 1;
            localparam int unsigned S_B_WIDTH  =
                REMAP_ID_WIDTH + 2;
            localparam int unsigned S_AR_WIDTH =
                REMAP_ID_WIDTH + ADDR_WIDTH + 8 + 3 + 2 + 1;
            localparam int unsigned S_R_WIDTH  =
                REMAP_ID_WIDTH + DATA_WIDTH + 2 + 1;

            // mux input signals from xbar matrix
            logic [N_MASTERS-1:0][ID_WIDTH-1:0]       mux_aw_id;
            logic [N_MASTERS-1:0][ADDR_WIDTH-1:0]     mux_aw_addr;
            axi_pkg::len_t    mux_aw_len   [N_MASTERS];
            axi_pkg::size_t   mux_aw_size  [N_MASTERS];
            axi_pkg::burst_t  mux_aw_burst [N_MASTERS];
            logic [N_MASTERS-1:0]                      mux_aw_lock;
            logic [N_MASTERS-1:0]                      mux_aw_valid;
            logic [N_MASTERS-1:0]                      mux_aw_ready;

            logic [N_MASTERS-1:0][DATA_WIDTH-1:0]     mux_w_data;
            logic [N_MASTERS-1:0][(DATA_WIDTH/8)-1:0] mux_w_strb;
            logic [N_MASTERS-1:0]                      mux_w_last;
            logic [N_MASTERS-1:0]                      mux_w_valid;
            logic [N_MASTERS-1:0]                      mux_w_ready;

            logic [N_MASTERS-1:0][ID_WIDTH-1:0]       mux_b_id;
            axi_pkg::resp_t   mux_b_resp   [N_MASTERS];
            logic [N_MASTERS-1:0]                      mux_b_valid;
            logic [N_MASTERS-1:0]                      mux_b_ready;

            logic [N_MASTERS-1:0][ID_WIDTH-1:0]       mux_ar_id;
            logic [N_MASTERS-1:0][ADDR_WIDTH-1:0]     mux_ar_addr;
            axi_pkg::len_t    mux_ar_len   [N_MASTERS];
            axi_pkg::size_t   mux_ar_size  [N_MASTERS];
            axi_pkg::burst_t  mux_ar_burst [N_MASTERS];
            logic [N_MASTERS-1:0]                      mux_ar_lock;
            logic [N_MASTERS-1:0]                      mux_ar_valid;
            logic [N_MASTERS-1:0]                      mux_ar_ready;

            logic [N_MASTERS-1:0][ID_WIDTH-1:0]       mux_r_id;
            logic [N_MASTERS-1:0][DATA_WIDTH-1:0]     mux_r_data;
            axi_pkg::resp_t   mux_r_resp   [N_MASTERS];
            logic [N_MASTERS-1:0]                      mux_r_last;
            logic [N_MASTERS-1:0]                      mux_r_valid;
            logic [N_MASTERS-1:0]                      mux_r_ready;

            // mux output - before slave skid buffer
            logic [REMAP_ID_WIDTH-1:0]  mux_s_aw_id;
            logic [ADDR_WIDTH-1:0]      mux_s_aw_addr;
            axi_pkg::len_t              mux_s_aw_len;
            axi_pkg::size_t             mux_s_aw_size;
            axi_pkg::burst_t            mux_s_aw_burst;
            logic                       mux_s_aw_lock;
            logic                       mux_s_aw_valid;
            logic                       mux_s_aw_ready;

            logic [DATA_WIDTH-1:0]      mux_s_w_data;
            logic [(DATA_WIDTH/8)-1:0]  mux_s_w_strb;
            logic                       mux_s_w_last;
            logic                       mux_s_w_valid;
            logic                       mux_s_w_ready;

            logic [REMAP_ID_WIDTH-1:0]  mux_s_b_id;
            axi_pkg::resp_t             mux_s_b_resp;
            logic                       mux_s_b_valid;
            logic                       mux_s_b_ready;

            logic [REMAP_ID_WIDTH-1:0]  mux_s_ar_id;
            logic [ADDR_WIDTH-1:0]      mux_s_ar_addr;
            axi_pkg::len_t              mux_s_ar_len;
            axi_pkg::size_t             mux_s_ar_size;
            axi_pkg::burst_t            mux_s_ar_burst;
            logic                       mux_s_ar_lock;
            logic                       mux_s_ar_valid;
            logic                       mux_s_ar_ready;

            logic [REMAP_ID_WIDTH-1:0]  mux_s_r_id;
            logic [DATA_WIDTH-1:0]      mux_s_r_data;
            axi_pkg::resp_t             mux_s_r_resp;
            logic                       mux_s_r_last;
            logic                       mux_s_r_valid;
            logic                       mux_s_r_ready;

            // active winner from mux - needed by id remap
            logic [$clog2(N_MASTERS)-1:0] mux_winner;

            // outstanding full signals from id remap
            logic [N_MASTERS-1:0] remap_aw_full;
            logic [N_MASTERS-1:0] remap_ar_full;

            // wire xbar matrix to mux inputs
            always_comb begin
                for (int m = 0; m < N_MASTERS; m++) begin
                    mux_aw_id   [m] = xbar_aw_id   [m][s];
                    mux_aw_addr [m] = xbar_aw_addr  [m][s];
                    mux_aw_len  [m] = xbar_aw_len   [m][s];
                    mux_aw_size [m] = xbar_aw_size  [m][s];
                    mux_aw_burst[m] = xbar_aw_burst [m][s];
                    mux_aw_lock [m] = m_aw_lock     [m];
                    mux_aw_valid[m] = xbar_aw_valid [m][s];
                    xbar_aw_ready[m][s] = mux_aw_ready[m];

                    mux_w_data  [m] = xbar_w_data  [m][s];
                    mux_w_strb  [m] = xbar_w_strb  [m][s];
                    mux_w_last  [m] = xbar_w_last  [m][s];
                    mux_w_valid [m] = xbar_w_valid [m][s];
                    xbar_w_ready[m][s] = mux_w_ready[m];

                    xbar_b_id   [m][s] = mux_b_id   [m];
                    xbar_b_resp [m][s] = mux_b_resp  [m];
                    xbar_b_valid[m][s] = mux_b_valid [m];
                    mux_b_ready [m]    = xbar_b_ready[m][s];

                    mux_ar_id   [m] = xbar_ar_id   [m][s];
                    mux_ar_addr [m] = xbar_ar_addr  [m][s];
                    mux_ar_len  [m] = xbar_ar_len   [m][s];
                    mux_ar_size [m] = xbar_ar_size  [m][s];
                    mux_ar_burst[m] = xbar_ar_burst [m][s];
                    mux_ar_lock [m] = m_ar_lock     [m];
                    mux_ar_valid[m] = xbar_ar_valid [m][s];
                    xbar_ar_ready[m][s] = mux_ar_ready[m];

                    xbar_r_id   [m][s] = mux_r_id   [m];
                    xbar_r_data [m][s] = mux_r_data  [m];
                    xbar_r_resp [m][s] = mux_r_resp  [m];
                    xbar_r_last [m][s] = mux_r_last  [m];
                    xbar_r_valid[m][s] = mux_r_valid [m];
                    mux_r_ready [m]    = xbar_r_ready[m][s];
                end
            end

            // instantiate mux
            axi_mux #(
                .N_MASTERS  (N_MASTERS),
                .ADDR_WIDTH (ADDR_WIDTH),
                .DATA_WIDTH (DATA_WIDTH),
                .ID_WIDTH   (ID_WIDTH),
                .USER_WIDTH (USER_WIDTH)
            ) i_mux (
                .clk                (clk),
                .rst_n              (rst_n),
                .m_aw_id            (mux_aw_id),
                .m_aw_addr          (mux_aw_addr),
                .m_aw_len           (mux_aw_len),
                .m_aw_size          (mux_aw_size),
                .m_aw_burst         (mux_aw_burst),
                .m_aw_lock          (mux_aw_lock),
                .m_aw_valid         (mux_aw_valid),
                .m_aw_ready         (mux_aw_ready),
                .m_w_data           (mux_w_data),
                .m_w_strb           (mux_w_strb),
                .m_w_last           (mux_w_last),
                .m_w_valid          (mux_w_valid),
                .m_w_ready          (mux_w_ready),
                .m_b_id             (mux_b_id),
                .m_b_resp           (mux_b_resp),
                .m_b_valid          (mux_b_valid),
                .m_b_ready          (mux_b_ready),
                .m_ar_id            (mux_ar_id),
                .m_ar_addr          (mux_ar_addr),
                .m_ar_len           (mux_ar_len),
                .m_ar_size          (mux_ar_size),
                .m_ar_burst         (mux_ar_burst),
                .m_ar_lock          (mux_ar_lock),
                .m_ar_valid         (mux_ar_valid),
                .m_ar_ready         (mux_ar_ready),
                .m_r_id             (mux_r_id),
                .m_r_data           (mux_r_data),
                .m_r_resp           (mux_r_resp),
                .m_r_last           (mux_r_last),
                .m_r_valid          (mux_r_valid),
                .m_r_ready          (mux_r_ready),
                .s_aw_id            (mux_s_aw_id),
                .s_aw_addr          (mux_s_aw_addr),
                .s_aw_len           (mux_s_aw_len),
                .s_aw_size          (mux_s_aw_size),
                .s_aw_burst         (mux_s_aw_burst),
                .s_aw_lock          (mux_s_aw_lock),
                .s_aw_valid         (mux_s_aw_valid),
                .s_aw_ready         (mux_s_aw_ready),
                .s_w_data           (mux_s_w_data),
                .s_w_strb           (mux_s_w_strb),
                .s_w_last           (mux_s_w_last),
                .s_w_valid          (mux_s_w_valid),
                .s_w_ready          (mux_s_w_ready),
                .s_b_id             (mux_s_b_id),
                .s_b_resp           (mux_s_b_resp),
                .s_b_valid          (mux_s_b_valid),
                .s_b_ready          (mux_s_b_ready),
                .s_ar_id            (mux_s_ar_id),
                .s_ar_addr          (mux_s_ar_addr),
                .s_ar_len           (mux_s_ar_len),
                .s_ar_size          (mux_s_ar_size),
                .s_ar_burst         (mux_s_ar_burst),
                .s_ar_lock          (mux_s_ar_lock),
                .s_ar_valid         (mux_s_ar_valid),
                .s_ar_ready         (mux_s_ar_ready),
                .s_r_id             (mux_s_r_id),
                .s_r_data           (mux_s_r_data),
                .s_r_resp           (mux_s_r_resp),
                .s_r_last           (mux_s_r_last),
                .s_r_valid          (mux_s_r_valid),
                .s_r_ready          (mux_s_r_ready),
                .grant_i            (arb_grant        [s]),
                .transaction_done_o (arb_done         [s]),
                .atomic_lock_o      (arb_atomic_lock  [s]),
                .atomic_master_o    (arb_atomic_master[s])
            );

            // expose active winner from mux for id remap
            // winner is encoded in upper bits of remapped ID
            assign mux_winner = mux_s_aw_id[REMAP_ID_WIDTH-1:ID_WIDTH];

            // -----------------------------------------------
            // axi_id_remap - outstanding transaction tracking
            // one instance per slave port
            // tracks all masters accessing this slave
            // -----------------------------------------------
            // individual full signals per master
            logic remap_aw_full_single;
            logic remap_ar_full_single;

            axi_id_remap #(
                .N_MASTERS  (N_MASTERS),
                .ID_WIDTH   (ID_WIDTH),
                .DATA_WIDTH (DATA_WIDTH),
                .ADDR_WIDTH (ADDR_WIDTH)
            ) i_id_remap (
                .clk            (clk),
                .rst_n          (rst_n),
                .s_aw_id_i      (mux_s_aw_id),
                .s_aw_valid_i   (mux_s_aw_valid),
                .s_aw_ready_i   (mux_s_aw_ready),
                .s_ar_id_i      (mux_s_ar_id),
                .s_ar_valid_i   (mux_s_ar_valid),
                .s_ar_ready_i   (mux_s_ar_ready),
                .master_idx_i   (mux_winner),
                .s_aw_id_o      (),
                .s_ar_id_o      (),
                .b_id_i         (mux_s_b_id),
                .b_valid_i      (mux_s_b_valid),
                .r_id_i         (mux_s_r_id),
                .r_valid_i      (mux_s_r_valid),
                .b_id_o         (),
                .b_master_o     (),
                .b_valid_o      (),
                .r_id_o         (),
                .r_master_o     (),
                .r_valid_o      (),
                .aw_full_o      (remap_aw_full_single),
                .ar_full_o      (remap_ar_full_single)
            );

            // broadcast full signal to all masters for this slave
            // when any master fills the table - all blocked
            // this is conservative but safe
            always_comb begin
                for (int m = 0; m < N_MASTERS; m++) begin
                    arb_aw_full[s][m] = remap_aw_full_single;
                    arb_ar_full[s][m] = remap_ar_full_single;
                end
            end

            // -----------------------------------------------
            // Slave exit skid buffers
            // -----------------------------------------------

            // AW skid buffer
            logic [S_AW_WIDTH-1:0] s_aw_in, s_aw_out;
            logic s_aw_in_v, s_aw_in_r, s_aw_out_v, s_aw_out_r;

            assign s_aw_in = {
                mux_s_aw_id, mux_s_aw_addr, mux_s_aw_len,
                mux_s_aw_size, mux_s_aw_burst, mux_s_aw_lock
            };
            assign s_aw_in_v     = mux_s_aw_valid;
            assign mux_s_aw_ready = s_aw_in_r;

            axi_skid_buffer #(.DATA_WIDTH(S_AW_WIDTH)) i_s_aw_skid (
                .clk(clk), .rst_n(rst_n),
                .s_data(s_aw_in), .s_valid(s_aw_in_v), .s_ready(s_aw_in_r),
                .m_data(s_aw_out), .m_valid(s_aw_out_v), .m_ready(s_aw_out_r)
            );

            assign {
                slave_ports[s].aw_id, slave_ports[s].aw_addr,
                slave_ports[s].aw_len, slave_ports[s].aw_size,
                slave_ports[s].aw_burst, slave_ports[s].aw_lock
            } = s_aw_out;
            assign slave_ports[s].aw_valid = s_aw_out_v;
            assign s_aw_out_r = slave_ports[s].aw_ready;

            // W skid buffer
            logic [S_W_WIDTH-1:0] s_w_in, s_w_out;
            logic s_w_in_v, s_w_in_r, s_w_out_v, s_w_out_r;

            assign s_w_in = {
                mux_s_w_data, mux_s_w_strb, mux_s_w_last
            };
            assign s_w_in_v      = mux_s_w_valid;
            assign mux_s_w_ready = s_w_in_r;

            axi_skid_buffer #(.DATA_WIDTH(S_W_WIDTH)) i_s_w_skid (
                .clk(clk), .rst_n(rst_n),
                .s_data(s_w_in), .s_valid(s_w_in_v), .s_ready(s_w_in_r),
                .m_data(s_w_out), .m_valid(s_w_out_v), .m_ready(s_w_out_r)
            );

            assign {
                slave_ports[s].w_data,
                slave_ports[s].w_strb,
                slave_ports[s].w_last
            } = s_w_out;
            assign slave_ports[s].w_valid = s_w_out_v;
            assign s_w_out_r = slave_ports[s].w_ready;

            // B skid buffer - from slave back through crossbar
            logic [S_B_WIDTH-1:0] s_b_in, s_b_out;
            logic s_b_in_v, s_b_in_r, s_b_out_v, s_b_out_r;

            assign s_b_in = {
                slave_ports[s].b_id,
                slave_ports[s].b_resp
            };
            assign s_b_in_v               = slave_ports[s].b_valid;
            assign slave_ports[s].b_ready = s_b_in_r;

            axi_skid_buffer #(.DATA_WIDTH(S_B_WIDTH)) i_s_b_skid (
                .clk(clk), .rst_n(rst_n),
                .s_data(s_b_in), .s_valid(s_b_in_v), .s_ready(s_b_in_r),
                .m_data(s_b_out), .m_valid(s_b_out_v), .m_ready(s_b_out_r)
            );

            assign {mux_s_b_id, mux_s_b_resp} = s_b_out;
            assign mux_s_b_valid  = s_b_out_v;
            assign s_b_out_r      = mux_s_b_ready;

            // AR skid buffer
            logic [S_AR_WIDTH-1:0] s_ar_in, s_ar_out;
            logic s_ar_in_v, s_ar_in_r, s_ar_out_v, s_ar_out_r;

            assign s_ar_in = {
                mux_s_ar_id, mux_s_ar_addr, mux_s_ar_len,
                mux_s_ar_size, mux_s_ar_burst, mux_s_ar_lock
            };
            assign s_ar_in_v      = mux_s_ar_valid;
            assign mux_s_ar_ready = s_ar_in_r;

            axi_skid_buffer #(.DATA_WIDTH(S_AR_WIDTH)) i_s_ar_skid (
                .clk(clk), .rst_n(rst_n),
                .s_data(s_ar_in), .s_valid(s_ar_in_v), .s_ready(s_ar_in_r),
                .m_data(s_ar_out), .m_valid(s_ar_out_v), .m_ready(s_ar_out_r)
            );

            assign {
                slave_ports[s].ar_id, slave_ports[s].ar_addr,
                slave_ports[s].ar_len, slave_ports[s].ar_size,
                slave_ports[s].ar_burst, slave_ports[s].ar_lock
            } = s_ar_out;
            assign slave_ports[s].ar_valid = s_ar_out_v;
            assign s_ar_out_r = slave_ports[s].ar_ready;

            // R skid buffer - from slave back through crossbar
            logic [S_R_WIDTH-1:0] s_r_in, s_r_out;
            logic s_r_in_v, s_r_in_r, s_r_out_v, s_r_out_r;

            assign s_r_in = {
                slave_ports[s].r_id, slave_ports[s].r_data,
                slave_ports[s].r_resp, slave_ports[s].r_last
            };
            assign s_r_in_v               = slave_ports[s].r_valid;
            assign slave_ports[s].r_ready = s_r_in_r;

            axi_skid_buffer #(.DATA_WIDTH(S_R_WIDTH)) i_s_r_skid (
                .clk(clk), .rst_n(rst_n),
                .s_data(s_r_in), .s_valid(s_r_in_v), .s_ready(s_r_in_r),
                .m_data(s_r_out), .m_valid(s_r_out_v), .m_ready(s_r_out_r)
            );

            assign {
                mux_s_r_id, mux_s_r_data,
                mux_s_r_resp, mux_s_r_last
            } = s_r_out;
            assign mux_s_r_valid  = s_r_out_v;
            assign s_r_out_r      = mux_s_r_ready;

            // tie unused slave interface signals
            assign slave_ports[s].aw_cache  = '0;
            assign slave_ports[s].aw_prot   = '0;
            assign slave_ports[s].aw_qos    = '0;
            assign slave_ports[s].aw_region = '0;
            assign slave_ports[s].aw_atop   = '0;
            assign slave_ports[s].aw_user   = '0;
            assign slave_ports[s].w_user    = '0;
            assign slave_ports[s].ar_cache  = '0;
            assign slave_ports[s].ar_prot   = '0;
            assign slave_ports[s].ar_qos    = '0;
            assign slave_ports[s].ar_region = '0;
            assign slave_ports[s].ar_user   = '0;

        end
    endgenerate

endmodule