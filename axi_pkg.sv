package axi_pkg;

    // -------------------------------------------------------
    // Transaction response types
    // -------------------------------------------------------
    typedef logic [1:0] resp_t;
    localparam resp_t RESP_OKAY   = 2'b00;
    localparam resp_t RESP_EXOKAY = 2'b01;
    localparam resp_t RESP_SLVERR = 2'b10;
    localparam resp_t RESP_DECERR = 2'b11;

    // -------------------------------------------------------
    // Burst types
    // -------------------------------------------------------
    typedef logic [1:0] burst_t;
    localparam burst_t BURST_FIXED = 2'b00;
    localparam burst_t BURST_INCR  = 2'b01;
    localparam burst_t BURST_WRAP  = 2'b10;

    // -------------------------------------------------------
    // Channel signal types - widths from ARM AXI4 spec
    // -------------------------------------------------------
    typedef logic [7:0]  len_t;     // burst length - up to 256 beats
    typedef logic [2:0]  size_t;    // beat size - bytes per beat
    typedef logic [3:0]  cache_t;   // cache hints
    typedef logic [2:0]  prot_t;    // protection level
    typedef logic [3:0]  qos_t;     // quality of service
    typedef logic [3:0]  region_t;  // address region
    typedef logic [5:0]  atop_t;    // atomic operation type

    // -------------------------------------------------------
    // Priority types - for two-tier arbiter
    // High priority: L1I instruction fetch masters
    // Low priority:  L1D data access masters
    // -------------------------------------------------------
    typedef logic priority_t;
    localparam priority_t PRIORITY_HIGH = 1'b1;  // L1I masters
    localparam priority_t PRIORITY_LOW  = 1'b0;  // L1D masters

    // -------------------------------------------------------
    // ID remapping parameters
    // Master side ID width:    ID_WIDTH     (3 bits per spec)
    // Master index bits:       2 bits       (for 4 masters)
    // Remapped ID width:       ID_WIDTH + 2 (5 bits internal)
    // -------------------------------------------------------
    localparam int unsigned MASTER_INDEX_BITS = 2;

    // -------------------------------------------------------
    // Outstanding transaction limit per master
    // Per spec Section 5.4: 4 outstanding reads + 4 writes
    // -------------------------------------------------------
    localparam int unsigned MAX_OUTSTANDING = 4;

    // -------------------------------------------------------
    // Max burst length per spec Section 5.2
    // -------------------------------------------------------
    localparam int unsigned MAX_BURST_LEN = 16;

endpackage