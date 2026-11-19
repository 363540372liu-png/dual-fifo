// One read domain. All inputs are sampled immediately before the rising edge.
module fifo_bp_diag #(
    parameter integer WIDTH = 16,
    parameter integer STALL_TIMEOUT_THRESHOLD = 16
)(
    input wire clk, active, blocked,
    input wire [31:0] reads,
    input wire [8:0] level,
    output wire [2*WIDTH+41:0] record
);
    // Reject unsupported configurations during elaboration (also in synthesis).
    generate if (WIDTH < 1 || WIDTH > 31 || STALL_TIMEOUT_THRESHOLD < 1 ||
                 STALL_TIMEOUT_THRESHOLD > ((64'd1 << WIDTH)-1)) begin : invalid
        INVALID_STALL_WIDTH_OR_THRESHOLD invalid_configuration();
    end endgenerate

    reg [WIDTH-1:0] stall_len, stall_max;
    reg timeout_seen;
    reg [31:0] first_timeout_rd_count;
    reg [8:0] first_timeout_occupancy;
    wire [WIDTH-1:0] incremented = (&stall_len) ? stall_len : stall_len + 1'b1;

    always @(posedge clk or negedge active) begin
        if (!active) begin
            stall_len <= 0;
            stall_max <= 0;
            timeout_seen <= 0;
            first_timeout_rd_count <= 0;
            first_timeout_occupancy <= 0;
        end else if (blocked) begin
            stall_len <= incremented;
            if (incremented > stall_max)
                stall_max <= incremented;
            if (!timeout_seen && stall_len == STALL_TIMEOUT_THRESHOLD-1) begin
                timeout_seen <= 1;
                first_timeout_rd_count <= reads;
                first_timeout_occupancy <= level;
            end
        end else begin
            stall_len <= 0;
        end
    end
    assign record = {stall_len, stall_max, timeout_seen, first_timeout_rd_count,
                     first_timeout_occupancy};
endmodule
