// Each packed monitor record belongs exclusively to its corresponding clock.
module dual_async_fifo #(
    parameter SYNC_STAGES = 2,
    parameter [8:0] AF_THRESHOLD = 9'd224,
    parameter [8:0] AE_THRESHOLD = 9'd32,
    parameter integer STALL_WIDTH = 16,
    parameter integer STALL_TIMEOUT_THRESHOLD = 16
) (
    input wire arst_n,
    input wire [1:0] wclk,
    input wire [1:0] rclk,
    input wire [1:0] w_req,
    input wire [63:0] w_data,
    input wire [1:0] r_req,
    input wire [1:0] r_ready,
    output wire [1:0] w_active,
    output wire [1:0] r_active,
    output wire [1:0] w_full,
    output wire [1:0] r_empty,
    output wire [1:0] w_almost_full,
    output wire [1:0] r_almost_empty,
    output wire [1:0] r_valid,
    output wire [1:0] r_backpressure,
    output wire [63:0] r_data,
    output wire [149:0] write_status,
    output wire [279:0] read_status,
    output wire [2*(2*STALL_WIDTH+42)-1:0] diag_status
);
    localparam DIAG_BITS = 2*STALL_WIDTH+42;
    genvar ch;
    generate
        for (ch = 0; ch < 2; ch = ch + 1) begin : channel
            wire [8:0] w_level, r_level;
            wire [31:0] writes, reads, overflows, underflows, bp_events, bp_cycles;

            async_fifo #(
                .SYNC_STAGES(SYNC_STAGES),
                .AF_THRESHOLD(AF_THRESHOLD),
                .AE_THRESHOLD(AE_THRESHOLD)
            ) fifo (
                .arst_n(arst_n),
                .wclk(wclk[ch]), .w_req(w_req[ch]), .w_data(w_data[32*ch +: 32]),
                .w_active(w_active[ch]), .w_full(w_full[ch]),
                .w_almost_full(w_almost_full[ch]), .w_level(w_level),
                .rclk(rclk[ch]), .r_req(r_req[ch]), .r_ready(r_ready[ch]),
                .r_active(r_active[ch]), .r_empty(r_empty[ch]),
                .r_almost_empty(r_almost_empty[ch]), .r_valid(r_valid[ch]),
                .r_backpressure(r_backpressure[ch]), .r_data(r_data[32*ch +: 32]),
                .r_level(r_level), .writes(writes), .reads(reads),
                .overflows(overflows), .underflows(underflows),
                .bp_events(bp_events), .bp_cycles(bp_cycles)
            );

            fifo_bp_diag #(.WIDTH(STALL_WIDTH),
                           .STALL_TIMEOUT_THRESHOLD(STALL_TIMEOUT_THRESHOLD)) diagnostic (
                .clk(rclk[ch]), .active(r_active[ch]), .blocked(r_backpressure[ch]),
                .reads(reads), .level(r_level), .record(diag_status[ch*DIAG_BITS +: DIAG_BITS])
            );

            fifo_monitor monitor (
                .writes(writes), .overflows(overflows), .w_level(w_level),
                .w_full(w_full[ch]), .w_almost_full(w_almost_full[ch]),
                .reads(reads), .underflows(underflows), .bp_events(bp_events),
                .bp_cycles(bp_cycles), .r_level(r_level), .r_empty(r_empty[ch]),
                .r_almost_empty(r_almost_empty[ch]), .r_backpressure(r_backpressure[ch]),
                .write_record(write_status[75*ch +: 75]),
                .read_record(read_status[140*ch +: 140])
            );
        end
    endgenerate
endmodule

module fifo_monitor (
    input wire [31:0] writes, overflows, reads, underflows, bp_events, bp_cycles,
    input wire [8:0] w_level, r_level,
    input wire w_full, w_almost_full, r_empty, r_almost_empty, r_backpressure,
    output wire [74:0] write_record,
    output wire [139:0] read_record
);
    assign write_record = {writes, overflows, w_level, w_full, w_almost_full};
    assign read_record = {reads, underflows, bp_events, bp_cycles, r_level,
                          r_empty, r_almost_empty, r_backpressure};
endmodule
