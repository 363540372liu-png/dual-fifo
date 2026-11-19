// Capacity is 2**ADDR_WIDTH. Supported ADDR_WIDTH >= 2 and SYNC_STAGES >= 2.
module base_async_fifo #(
    parameter DATA_WIDTH = 32,
    parameter ADDR_WIDTH = 8,
    parameter SYNC_STAGES = 2,
    parameter [ADDR_WIDTH:0] AF_THRESHOLD = 7 * (1 << ADDR_WIDTH) / 8,
    parameter [ADDR_WIDTH:0] AE_THRESHOLD = (1 << ADDR_WIDTH) / 8
) (
    input wire arst_n,
    input wire wclk,
    input wire w_req,
    input wire [DATA_WIDTH-1:0] w_data,
    output wire w_active,
    output reg w_full,
    output reg w_almost_full,
    output wire [ADDR_WIDTH:0] w_level,
    input wire rclk,
    input wire r_req,
    input wire r_ready,
    output wire r_active,
    output reg r_empty,
    output reg r_almost_empty,
    output wire r_valid,
    output wire r_backpressure,
    output wire [DATA_WIDTH-1:0] r_data,
    output wire [ADDR_WIDTH:0] r_level,
    output reg [31:0] writes,
    output reg [31:0] reads,
    output reg [31:0] overflows,
    output reg [31:0] underflows,
    output reg [31:0] bp_events,
    output reg [31:0] bp_cycles
);
    localparam PTR_WIDTH = ADDR_WIDTH + 1;
    reg [PTR_WIDTH-1:0] wbin, rbin, wgray, rgray;
    wire [PTR_WIDTH-1:0] synced_rgray, synced_wgray;
    wire [PTR_WIDTH-1:0] seen_reads, seen_writes;
    wire wr_fire, rd_fire;
    wire [PTR_WIDTH-1:0] wbin_next, rbin_next, wgray_next, rgray_next;
    wire [PTR_WIDTH-1:0] w_level_next, r_level_next;
    wire [DATA_WIDTH-1:0] head;
    reg [DATA_WIDTH-1:0] last_read;
    reg prev_backpressure;

    function [PTR_WIDTH-1:0] gray_to_bin;
        input [PTR_WIDTH-1:0] gray;
        integer bit_index;
        begin
            gray_to_bin[ADDR_WIDTH] = gray[ADDR_WIDTH];
            for (bit_index = ADDR_WIDTH-1; bit_index >= 0; bit_index = bit_index-1)
                gray_to_bin[bit_index] = gray_to_bin[bit_index+1] ^ gray[bit_index];
        end
    endfunction

    base_fifo_reset_release w_reset (.clk(wclk), .arst_n(arst_n), .active(w_active));
    base_fifo_reset_release r_reset (.clk(rclk), .arst_n(arst_n), .active(r_active));
    base_fifo_gray_sync #(.WIDTH(PTR_WIDTH), .STAGES(SYNC_STAGES)) into_write (
        .clk(wclk), .reset_n(w_active), .gray_in(rgray), .gray_out(synced_rgray)
    );
    base_fifo_gray_sync #(.WIDTH(PTR_WIDTH), .STAGES(SYNC_STAGES)) into_read (
        .clk(rclk), .reset_n(r_active), .gray_in(wgray), .gray_out(synced_wgray)
    );

    assign wr_fire = w_active && w_req && !w_full;
    assign r_valid = r_active && !r_empty;
    assign rd_fire = r_valid && r_req && r_ready;
    assign r_backpressure = r_valid && r_req && !r_ready;

    assign wbin_next = wbin + {{ADDR_WIDTH{1'b0}}, wr_fire};
    assign rbin_next = rbin + {{ADDR_WIDTH{1'b0}}, rd_fire};
    assign wgray_next = wbin_next ^ (wbin_next >> 1);
    assign rgray_next = rbin_next ^ (rbin_next >> 1);

    assign seen_reads = gray_to_bin(synced_rgray);
    assign seen_writes = gray_to_bin(synced_wgray);
    assign w_level = wbin - seen_reads;
    assign r_level = seen_writes - rbin;
    // The subtraction width deliberately matches the wrapping pointer width.
    assign w_level_next = wbin_next - seen_reads;
    assign r_level_next = seen_writes - rbin_next;

    always @(posedge wclk or negedge w_active) begin
        if (!w_active) begin
            wbin <= 0;
            wgray <= 0;
            w_full <= 0;
            w_almost_full <= (AF_THRESHOLD == 0);
            writes <= 0;
            overflows <= 0;
        end else begin
            wbin <= wbin_next;
            wgray <= wgray_next;
            w_full <= (wgray_next == {~synced_rgray[ADDR_WIDTH:ADDR_WIDTH-1],
                                      synced_rgray[ADDR_WIDTH-2:0]});
            w_almost_full <= (w_level_next >= AF_THRESHOLD);
            if (wr_fire)
                writes <= writes + 32'd1;
            if (w_req && w_full)
                overflows <= overflows + 32'd1;
        end
    end

    always @(posedge rclk or negedge r_active) begin
        if (!r_active) begin
            rbin <= 0;
            rgray <= 0;
            r_empty <= 1;
            r_almost_empty <= 1;
            last_read <= 0;
            reads <= 0;
            underflows <= 0;
            prev_backpressure <= 0;
            bp_events <= 0;
            bp_cycles <= 0;
        end else begin
            rbin <= rbin_next;
            rgray <= rgray_next;
            r_empty <= (rgray_next == synced_wgray);
            r_almost_empty <= (r_level_next <= AE_THRESHOLD);
            if (rd_fire) begin
                last_read <= head;
                reads <= reads + 32'd1;
            end
            if (r_req && r_empty)
                underflows <= underflows + 32'd1;
            prev_backpressure <= r_backpressure;
            if (r_backpressure) begin
                bp_cycles <= bp_cycles + 32'd1;
                if (!prev_backpressure)
                    bp_events <= bp_events + 32'd1;
            end
        end
    end

    base_fifo_ram #(.DATA_WIDTH(DATA_WIDTH), .ADDR_WIDTH(ADDR_WIDTH)) ram (
        .wclk(wclk), .we(wr_fire), .waddr(wbin[ADDR_WIDTH-1:0]), .wdata(w_data),
        .raddr(rbin[ADDR_WIDTH-1:0]), .head(head)
    );
    assign r_data = r_valid ? head : last_read;
endmodule

// Each packed monitor record belongs exclusively to its corresponding clock.
module base_dual_async_fifo #(
    parameter SYNC_STAGES = 2,
    parameter [8:0] AF_THRESHOLD = 9'd224,
    parameter [8:0] AE_THRESHOLD = 9'd32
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
    output wire [279:0] read_status
);
    genvar ch;
    generate
        for (ch = 0; ch < 2; ch = ch + 1) begin : channel
            wire [8:0] w_level, r_level;
            wire [31:0] writes, reads, overflows, underflows, bp_events, bp_cycles;

            base_async_fifo #(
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

            base_fifo_monitor monitor (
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

module base_fifo_monitor (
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

module base_fifo_reset_release (
    input wire clk,
    input wire arst_n,
    output wire active
);
    (* ASYNC_REG = "TRUE", keep = "true" *) reg [1:0] release_pipe;
    reg release_on_fall;

    always @(posedge clk or negedge arst_n)
        if (!arst_n)
            release_pipe <= 2'b00;
        else
            release_pipe <= {release_pipe[0], 1'b1};

    // Release on the opposite edge to give the local reset distribution
    // explicit recovery and removal margins relative to rising-edge logic.
    always @(negedge clk or negedge arst_n)
        if (!arst_n)
            release_on_fall <= 1'b0;
        else
            release_on_fall <= release_pipe[1];

    assign active = release_on_fall;
endmodule

module base_fifo_gray_sync #(
    parameter WIDTH = 9,
    parameter STAGES = 2
) (
    input wire clk,
    input wire reset_n,
    input wire [WIDTH-1:0] gray_in,
    output wire [WIDTH-1:0] gray_out
);
    wire [WIDTH-1:0] chain [0:STAGES];
    assign chain[0] = gray_in;
    assign gray_out = chain[STAGES];

    genvar stage;
    generate
        for (stage = 0; stage < STAGES; stage = stage + 1) begin : sync
            (* ASYNC_REG = "TRUE", keep = "true" *) reg [WIDTH-1:0] gray_stage;
            always @(posedge clk or negedge reset_n)
                if (!reset_n)
                    gray_stage <= {WIDTH{1'b0}};
                else
                    gray_stage <= chain[stage];
            assign chain[stage+1] = gray_stage;
        end
    endgenerate
endmodule

// One write clock, combinational read. The FIFO qualifies the read data.
module base_fifo_ram #(
    parameter DATA_WIDTH = 32,
    parameter ADDR_WIDTH = 8
) (
    input wire wclk,
    input wire we,
    input wire [ADDR_WIDTH-1:0] waddr,
    input wire [DATA_WIDTH-1:0] wdata,
    input wire [ADDR_WIDTH-1:0] raddr,
    output wire [DATA_WIDTH-1:0] head
);
    reg [DATA_WIDTH-1:0] mem [0:(1 << ADDR_WIDTH)-1];

    always @(posedge wclk)
        if (we)
            mem[waddr] <= wdata;

    assign head = mem[raddr];
endmodule
