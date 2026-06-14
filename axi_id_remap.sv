module axi_id_remap #(
    parameter int unsigned N_MASTERS  = 4,
    parameter int unsigned ID_WIDTH   = 3,
    parameter int unsigned DATA_WIDTH = 64,
    parameter int unsigned ADDR_WIDTH = 64
)(
    input  logic clk,
    input  logic rst_n,

    // from mux - going toward slave
    input  logic [ID_WIDTH-1:0]                    s_aw_id_i,
    input  logic                                   s_aw_valid_i,
    input  logic                                   s_aw_ready_i,

    input  logic [ID_WIDTH-1:0]                    s_ar_id_i,
    input  logic                                   s_ar_valid_i,
    input  logic                                   s_ar_ready_i,

    // which master won
    input  logic [$clog2(N_MASTERS)-1:0]           master_idx_i,

    // remapped IDs to slave
    output logic [ID_WIDTH+$clog2(N_MASTERS)-1:0]  s_aw_id_o,
    output logic [ID_WIDTH+$clog2(N_MASTERS)-1:0]  s_ar_id_o,

    // response from slave
    input  logic [ID_WIDTH+$clog2(N_MASTERS)-1:0]  b_id_i,
    input  logic                                   b_valid_i,

    input  logic [ID_WIDTH+$clog2(N_MASTERS)-1:0]  r_id_i,
    input  logic                                   r_valid_i,

    // decoded response back to mux
    output logic [ID_WIDTH-1:0]                    b_id_o,
    output logic [$clog2(N_MASTERS)-1:0]           b_master_o,
    output logic                                   b_valid_o,

    output logic [ID_WIDTH-1:0]                    r_id_o,
    output logic [$clog2(N_MASTERS)-1:0]           r_master_o,
    output logic                                   r_valid_o,

    // outstanding transaction full flags
    output logic                                   aw_full_o,
    output logic                                   ar_full_o
);

    localparam int unsigned REMAP_ID_WIDTH = ID_WIDTH + $clog2(N_MASTERS);
    localparam int unsigned MAX_OUTSTANDING = 4;

    // -------------------------------------------------------
    // Write outstanding transaction table
    // -------------------------------------------------------
    logic [$clog2(N_MASTERS)-1:0]        aw_master_table [MAX_OUTSTANDING];
    logic [ID_WIDTH-1:0]                 aw_id_table     [MAX_OUTSTANDING];
    logic [MAX_OUTSTANDING-1:0]          aw_valid_table;
    logic [$clog2(MAX_OUTSTANDING):0]    aw_count;
    logic [$clog2(MAX_OUTSTANDING)-1:0]  aw_wr_ptr;
    logic [$clog2(MAX_OUTSTANDING)-1:0]  aw_rd_ptr;

    // -------------------------------------------------------
    // Read outstanding transaction table
    // -------------------------------------------------------
    logic [$clog2(N_MASTERS)-1:0]        ar_master_table [MAX_OUTSTANDING];
    logic [ID_WIDTH-1:0]                 ar_id_table     [MAX_OUTSTANDING];
    logic [MAX_OUTSTANDING-1:0]          ar_valid_table;
    logic [$clog2(MAX_OUTSTANDING):0]    ar_count;
    logic [$clog2(MAX_OUTSTANDING)-1:0]  ar_wr_ptr;
    logic [$clog2(MAX_OUTSTANDING)-1:0]  ar_rd_ptr;

    // -------------------------------------------------------
    // Full flags
    // -------------------------------------------------------
    assign aw_full_o = (aw_count == MAX_OUTSTANDING);
    assign ar_full_o = (ar_count == MAX_OUTSTANDING);

    // -------------------------------------------------------
    // Outgoing ID remapping - combinational
    // pack master index into upper bits
    // -------------------------------------------------------
    assign s_aw_id_o = {master_idx_i, s_aw_id_i};
    assign s_ar_id_o = {master_idx_i, s_ar_id_i};

    // -------------------------------------------------------
    // Write outstanding tracking - single always_ff block
    // handles both increment and decrement correctly
    // -------------------------------------------------------
    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            aw_wr_ptr      <= '0;
            aw_rd_ptr      <= '0;
            aw_count       <= '0;
            aw_valid_table <= '0;
            for (int i = 0; i < MAX_OUTSTANDING; i++) begin
                aw_master_table[i] <= '0;
                aw_id_table[i]     <= '0;
            end
        end else begin

            // new write transaction - store in table
            if (s_aw_valid_i && s_aw_ready_i && !aw_full_o) begin
                aw_master_table[aw_wr_ptr] <= master_idx_i;
                aw_id_table    [aw_wr_ptr] <= s_aw_id_i;
                aw_valid_table [aw_wr_ptr] <= 1'b1;
                aw_wr_ptr                  <= aw_wr_ptr + 1;
            end

            // write response received - free slot
            if (b_valid_i && aw_count > 0) begin
                aw_valid_table[aw_rd_ptr] <= 1'b0;
                aw_rd_ptr                 <= aw_rd_ptr + 1;
            end

            // update count - handle simultaneous in and out
            case ({s_aw_valid_i && s_aw_ready_i && !aw_full_o,
                   b_valid_i && aw_count > 0})
                2'b10:   aw_count <= aw_count + 1;
                2'b01:   aw_count <= aw_count - 1;
                2'b11:   aw_count <= aw_count;
                default: aw_count <= aw_count;
            endcase

        end
    end

    // -------------------------------------------------------
    // Read outstanding tracking - single always_ff block
    // -------------------------------------------------------
    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            ar_wr_ptr      <= '0;
            ar_rd_ptr      <= '0;
            ar_count       <= '0;
            ar_valid_table <= '0;
            for (int i = 0; i < MAX_OUTSTANDING; i++) begin
                ar_master_table[i] <= '0;
                ar_id_table[i]     <= '0;
            end
        end else begin

            // new read transaction
            if (s_ar_valid_i && s_ar_ready_i && !ar_full_o) begin
                ar_master_table[ar_wr_ptr] <= master_idx_i;
                ar_id_table    [ar_wr_ptr] <= s_ar_id_i;
                ar_valid_table [ar_wr_ptr] <= 1'b1;
                ar_wr_ptr                  <= ar_wr_ptr + 1;
            end

            // read response received - free slot
            if (r_valid_i && ar_count > 0) begin
                ar_valid_table[ar_rd_ptr] <= 1'b0;
                ar_rd_ptr                 <= ar_rd_ptr + 1;
            end

            // update count
            case ({s_ar_valid_i && s_ar_ready_i && !ar_full_o,
                   r_valid_i && ar_count > 0})
                2'b10:   ar_count <= ar_count + 1;
                2'b01:   ar_count <= ar_count - 1;
                2'b11:   ar_count <= ar_count;
                default: ar_count <= ar_count;
            endcase

        end
    end

    // -------------------------------------------------------
    // Response decode - combinational
    // extract master index and original ID from remapped ID
    // -------------------------------------------------------
    assign b_master_o = b_id_i[REMAP_ID_WIDTH-1:ID_WIDTH];
    assign b_id_o     = b_id_i[ID_WIDTH-1:0];
    assign b_valid_o  = b_valid_i;

    assign r_master_o = r_id_i[REMAP_ID_WIDTH-1:ID_WIDTH];
    assign r_id_o     = r_id_i[ID_WIDTH-1:0];
    assign r_valid_o  = r_valid_i;

endmodule