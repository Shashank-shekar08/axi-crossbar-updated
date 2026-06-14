module axi_skid_buffer #(
    parameter int unsigned DATA_WIDTH = 8
)(
    input  logic                  clk,
    input  logic                  rst_n,

    // slave side - data comes in from upstream
    input  logic [DATA_WIDTH-1:0] s_data,
    input  logic                  s_valid,
    output logic                  s_ready,

    // master side - data goes out to downstream
    output logic [DATA_WIDTH-1:0] m_data,
    output logic                  m_valid,
    input  logic                  m_ready
);

    // -------------------------------------------------------
    // Internal registers
    // main register - holds data being passed through
    // skid register - holds data when downstream stalls
    // -------------------------------------------------------
    logic [DATA_WIDTH-1:0] main_data;
    logic                  main_valid;

    logic [DATA_WIDTH-1:0] skid_data;
    logic                  skid_valid;

    // -------------------------------------------------------
    // Output - always comes from main register
    // -------------------------------------------------------
    assign m_data  = main_data;
    assign m_valid = main_valid;

    // -------------------------------------------------------
    // Ready - can accept new data when skid is empty
    // -------------------------------------------------------
    assign s_ready = !skid_valid;

    // -------------------------------------------------------
    // Main register logic
    // -------------------------------------------------------
    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            main_data  <= '0;
            main_valid <= 1'b0;
        end else begin
            if (skid_valid) begin
                // skid has data - move it to main when downstream ready
                if (m_ready) begin
                    main_data  <= skid_data;
                    main_valid <= 1'b1;
                end
            end else if (s_valid && s_ready) begin
                // no skid data - pass incoming directly to main
                main_data  <= s_data;
                main_valid <= 1'b1;
            end else if (m_ready && !s_valid) begin
                // downstream ready but nothing incoming
                main_valid <= 1'b0;
            end
        end
    end

    // -------------------------------------------------------
    // Skid register logic
    // captures data when downstream stalls mid transfer
    // -------------------------------------------------------
    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            skid_data  <= '0;
            skid_valid <= 1'b0;
        end else begin
            if (s_valid && s_ready && !m_ready && main_valid) begin
                // upstream sending, downstream stalled
                // save incoming data to skid register
                skid_data  <= s_data;
                skid_valid <= 1'b1;
            end else if (m_ready && skid_valid) begin
                // downstream accepted skid data
                skid_valid <= 1'b0;
            end
        end
    end

endmodule