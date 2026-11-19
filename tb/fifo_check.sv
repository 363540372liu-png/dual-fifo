`timescale 1ps/1ps

module fifo_check #(
    parameter integer CH = 0,
    parameter integer STAGES = 2,
    parameter integer AF = 224,
    parameter integer AE = 32
) (
    input wire arst_n, wclk, rclk, w_active, r_active,
    input wire w_full, r_empty, w_af, r_ae, r_valid, r_bp,
    input wire [31:0] r_data,
    input wire [74:0] write_record,
    input wire [139:0] read_record,
    input wire [8:0] wbin, rbin, wgray, rgray,
    input wire ram_we,
    input integer group_ps,
    output reg w_req = 0, r_req = 0, r_ready = 0,
    output reg [31:0] w_data = 0
);
    localparam DEPTH = 256;
    // Only the corresponding edge monitor advances each monotonic index.
    // NBA commits mean coincident edges see the same pre-edge occupancy.
    reg [31:0] queue_mem [0:DEPTH-1];
    integer accepted_w, accepted_r, denied_w, denied_r, bp_beats, bp_starts;
    integer w_requests, r_requests;
    integer w_checks = 0, r_checks = 0, reset_checks = 0;
    integer w_release_checks = 0, r_release_checks = 0;
    reg [31:0] last_word;
    reg was_blocked;
    integer observed_reads [0:STAGES-1];
    integer observed_writes [0:STAGES-1];

    bit manual_w, manual_r, manual_ready = 1;
    integer stimulus = -1;  // -1 directed, 0 write-heavy, 1 read-heavy, 2 balanced, 3 bursts
    integer group_index;
    reg [31:0] w_rng, r_rng;
    integer w_pct, r_pct;
    bit [4:0] level_bins;
    bit [3:0] up_bins, down_bins;
    bit [3:0] flag_bins, threshold_bins;
    bit [5:0] op_bins;
    bit [3:0] w_modes, r_modes;
    bit [1:0] cross_wrap;
    bit [2:0] bp_length_bins;
    integer prev_bucket = 0, stall_run = 0;
    integer overlap_edges = 0;
    integer fill_latency_ps;
    integer first_read_time;

    function automatic [31:0] next_rng(input [31:0] state);
        reg [31:0] x;
        begin
            x = state ^ (state << 13);
            x = x ^ (x >> 17);
            next_rng = x ^ (x << 5);
        end
    endfunction

    task automatic init_rng(input integer seed);
        w_rng = 32'h9e3779b9 ^ (seed * 17 + CH);
        r_rng = 32'h7f4a7c15 ^ (seed * 31 + CH);
        if (!w_rng) w_rng = 1;
        if (!r_rng) r_rng = 1;
    endtask

    always @(negedge wclk) begin
        w_rng = next_rng(w_rng);
        case (stimulus)
            0: w_req <= (w_rng % 100) < 93;
            1: w_req <= (w_rng % 100) < (w_pct / 8 + 1);
            2: w_req <= (w_rng % 100) < w_pct;
            3: w_req <= (group_index % 32 < 21) && (w_rng % 100 < 93);
            default: w_req <= manual_w;
        endcase
        w_data <= w_rng;
    end

    integer burst_left=0;
    always @(negedge rclk) begin
        r_rng = next_rng(r_rng);
        case (stimulus)
            0: begin r_req <= (r_rng % 100 < r_pct / 12 + 1); r_ready <= 1; end
            1: begin r_req <= (r_rng % 100 < 97); r_ready <= 1; end
            2: begin r_req <= (r_rng % 100 < r_pct); r_ready <= (r_rng[23:16] < 240); end
            3: begin
                r_req <= (r_rng % 100 < 86);
                r_ready <= (group_index % 29 < 18) && (r_rng[23:16] < 239);
                if ($test$plusargs("diag_bursts")) begin
                    if (burst_left==0 && r_rng[7:0]<18)
                        burst_left = 1 + r_rng[16:11];
                    if (burst_left>0) begin
                        r_req <= 1; r_ready <= 0;
                        burst_left = burst_left-1;
                    end
                end
            end
            default: begin r_req <= manual_r; r_ready <= manual_ready; end
        endcase
    end

    function automatic integer bucket(input integer level);
        if (level == 0) return 0;
        if (level < 32) return 1;
        if (level < 224) return 2;
        if (level < 256) return 3;
        return 4;
    endfunction

    task automatic sample_level;
        integer level, current_bucket, n;
        if (arst_n) begin
            level = accepted_w - accepted_r;
            if (level < 0 || level > DEPTH) $fatal(1, "FAIL capacity ch=%0d level=%0d", CH, level);
            current_bucket = bucket(level);
            level_bins[current_bucket] = 1;
            for (n = 0; n < 4; n++) begin
                if (prev_bucket <= n && current_bucket > n) up_bins[n] = 1;
                if (prev_bucket > n && current_bucket <= n) down_bins[n] = 1;
            end
            prev_bucket = current_bucket;
        end
    endtask

    function automatic [8:0] expected_gray(input [8:0] binary);
        return binary ^ (binary >> 1);
    endfunction

    always @(posedge wclk or negedge arst_n) begin : write_monitor
        integer stage, next_total, projected, level;
        reg accepted;
        reg [8:0] old_gray, delta;
        if (!arst_n || !w_active) begin
            accepted_w <= 0;
            denied_w <= 0;
            w_requests <= 0;
            for (stage = 0; stage < STAGES; stage++) observed_reads[stage] <= 0;
        end else begin
            level = accepted_w - observed_reads[STAGES-1];
            if (write_record !== {accepted_w[31:0], denied_w[31:0], level[8:0], w_full, w_af})
                $fatal(1, "FAIL write monitor record ch=%0d t=%0t", CH, $time);
            accepted = w_req && !w_full;
            if (ram_we !== accepted) $fatal(1, "FAIL write enable ch=%0d", CH);
            old_gray = wgray;
            if (accepted && accepted_w - accepted_r >= DEPTH)
                $fatal(1, "FAIL write accepted at true capacity ch=%0d", CH);
            next_total = accepted_w + (accepted ? 1 : 0);
            projected = next_total - observed_reads[STAGES-1];
            if (w_req) w_requests <= w_requests + 1;
            if (w_req && w_full) begin
                denied_w <= denied_w + 1;
                op_bins[2] = 1;
            end
            if (accepted) begin
                queue_mem[accepted_w % DEPTH] <= w_data;
                accepted_w <= next_total;
                op_bins[0] = 1;
                if (stimulus >= 0) w_modes[stimulus] = 1;
                if (r_req && r_ready) overlap_edges = overlap_edges + 1;
                if (next_total % 512 == 0) cross_wrap[0] = 1;
            end
            observed_reads[0] <= accepted_r;
            for (stage = 1; stage < STAGES; stage++) observed_reads[stage] <= observed_reads[stage-1];
            #1;
            if (arst_n && w_active) begin
                delta = old_gray ^ wgray;
                if (wbin !== next_total[8:0] || wgray !== expected_gray(next_total[8:0]) ||
                    (accepted ? (delta == 0 || (delta & (delta - 9'd1)) != 0) : delta != 0))
                    $fatal(1, "FAIL write pointer/Gray ch=%0d t=%0t", CH, $time);
                if (projected < 0 || projected > DEPTH ||
                    w_full !== (projected == DEPTH) || w_af !== (projected >= AF))
                    $fatal(1, "FAIL write flags ch=%0d t=%0t projected=%0d", CH, $time, projected);
                if (w_full) flag_bins[0] = 1;
                if (w_af) flag_bins[2] = 1;
                if (projected == AF - 1) threshold_bins[0] = 1;
                if (projected == AF) threshold_bins[1] = 1;
                w_checks = w_checks + 1;
                sample_level();
            end
        end
    end

    always @(posedge rclk or negedge arst_n) begin : read_monitor
        integer stage, next_total, projected, level;
        reg accepted, blocked, pre_empty;
        reg [8:0] old_gray, delta;
        reg [31:0] expected_word, previous_head;
        if (!arst_n || !r_active) begin
            accepted_r <= 0;
            denied_r <= 0;
            bp_beats <= 0;
            bp_starts <= 0;
            r_requests <= 0;
            last_word <= 0;
            was_blocked <= 0;
            stall_run = 0;
            for (stage = 0; stage < STAGES; stage++) observed_writes[stage] <= 0;
        end else begin
            level = observed_writes[STAGES-1] - accepted_r;
            pre_empty = r_empty;
            blocked = !r_empty && r_req && !r_ready;
            if (read_record !== {accepted_r[31:0], denied_r[31:0], bp_starts[31:0],
                                 bp_beats[31:0], level[8:0], r_empty, r_ae, blocked})
                $fatal(1, "FAIL read monitor record ch=%0d t=%0t", CH, $time);
            if (r_valid !== !r_empty || r_bp !== blocked)
                $fatal(1, "FAIL read handshake flags ch=%0d", CH);
            previous_head = r_data;
            if (r_empty && r_data !== last_word)
                $fatal(1, "FAIL empty output changed ch=%0d t=%0t", CH, $time);
            if (!r_empty) begin
                if (accepted_r >= accepted_w)
                    $fatal(1, "FAIL valid without queued data ch=%0d t=%0t", CH, $time);
                expected_word = queue_mem[accepted_r % DEPTH];
                if (r_data !== expected_word)
                    $fatal(1, "FAIL SCOREBOARD_DATA ch=%0d t=%0t index=%0d expected=%h got=%h",
                           CH, $time, accepted_r, expected_word, r_data);
            end
            accepted = !r_empty && r_req && r_ready;
            old_gray = rgray;
            next_total = accepted_r + (accepted ? 1 : 0);
            projected = observed_writes[STAGES-1] - next_total;
            if (r_req) r_requests <= r_requests + 1;
            if (r_req && r_empty) begin
                denied_r <= denied_r + 1;
                op_bins[3] = 1;
            end
            if (blocked) begin
                bp_beats <= bp_beats + 1;
                if (!was_blocked) begin
                    bp_starts <= bp_starts + 1;
                    op_bins[5] = 1;
                end
                stall_run = stall_run + 1;
                op_bins[4] = 1;
            end else if (stall_run != 0) begin
                if (stall_run <= 2) bp_length_bins[0] = 1;
                else if (stall_run <= 8) bp_length_bins[1] = 1;
                else bp_length_bins[2] = 1;
                stall_run = 0;
            end
            was_blocked <= blocked;
            if (accepted) begin
                accepted_r <= next_total;
                last_word <= r_data;
                op_bins[1] = 1;
                if (stimulus >= 0) r_modes[stimulus] = 1;
                if (next_total % 512 == 0) cross_wrap[1] = 1;
            end
            observed_writes[0] <= accepted_w;
            for (stage = 1; stage < STAGES; stage++) observed_writes[stage] <= observed_writes[stage-1];
            #1;
            if (arst_n && r_active) begin
                delta = old_gray ^ rgray;
                if (rbin !== next_total[8:0] || rgray !== expected_gray(next_total[8:0]) ||
                    (accepted ? (delta == 0 || (delta & (delta - 9'd1)) != 0) : delta != 0))
                    $fatal(1, "FAIL read pointer/Gray ch=%0d t=%0t", CH, $time);
                if (projected < 0 || projected > DEPTH ||
                    r_empty !== (projected == 0) || r_ae !== (projected <= AE))
                    $fatal(1, "FAIL read flags ch=%0d t=%0t projected=%0d", CH, $time, projected);
                if (blocked && r_data !== previous_head)
                    $fatal(1, "FAIL stalled head changed ch=%0d", CH);
                if (r_empty && r_data !== last_word)
                    $fatal(1, "FAIL last accepted word not held ch=%0d", CH);
                if (!pre_empty && r_empty && !accepted)
                    $fatal(1, "FAIL false empty transition ch=%0d", CH);
                if (r_empty) flag_bins[1] = 1;
                if (r_ae) flag_bins[3] = 1;
                if (projected == AE) threshold_bins[2] = 1;
                if (projected == AE + 1) threshold_bins[3] = 1;
                r_checks = r_checks + 1;
                sample_level();
            end
        end
    end

    always @(negedge arst_n) begin
        #3;
        if (w_active !== 0 || r_active !== 0 || r_data !== 0 ||
            write_record !== {73'b0, 1'b0, (AF == 0)} ||
            read_record !== {137'b0, 3'b110} || wbin !== 0 || rbin !== 0 || ram_we !== 0)
            $fatal(1, "FAIL asynchronous reset ch=%0d t=%0t", CH, $time);
        prev_bucket = 0;
        reset_checks = reset_checks + 1;
    end

    always @(posedge arst_n) if (reset_checks != 0) begin
        repeat (2) begin
            @(posedge wclk); #1;
            if (w_active !== 1'b0) $fatal(1, "FAIL early write release ch=%0d", CH);
        end
        @(negedge wclk); #1;
        if (w_active !== 1'b1) $fatal(1, "FAIL missing write release ch=%0d", CH);
        w_release_checks++;
    end

    always @(posedge arst_n) if (reset_checks != 0) begin
        repeat (2) begin
            @(posedge rclk); #1;
            if (r_active !== 1'b0) $fatal(1, "FAIL early read release ch=%0d", CH);
        end
        @(negedge rclk); #1;
        if (r_active !== 1'b1) $fatal(1, "FAIL missing read release ch=%0d", CH);
        r_release_checks++;
    end

    task automatic settle;
        #(group_ps * (STAGES+4));
    endtask

    task automatic level_is(input integer count);
        settle();
        if (accepted_w - accepted_r != count || write_record[10:2] !== count[8:0] ||
            read_record[11:3] !== count[8:0] || w_full !== (count == DEPTH) ||
            r_empty !== (count == 0) || w_af !== (count >= AF) || r_ae !== (count <= AE))
            $fatal(1, "FAIL convergence ch=%0d expected=%0d t=%0t", CH, count, $time);
    endtask

    task automatic write_words(input integer count);
        integer target;
        target = accepted_w + count;
        manual_w = 1;
        wait (accepted_w == target);
        #2; manual_w = 0;
        @(negedge wclk); #2;
    endtask

    task automatic read_words(input integer count);
        integer target;
        target = accepted_r + count;
        manual_ready = 1;
        manual_r = 1;
        wait (accepted_r == target);
        #2; manual_r = 0;
        @(negedge rclk); #2;
    endtask

    task automatic drain;
        settle();
        if (accepted_w != accepted_r) read_words(accepted_w - accepted_r);
        level_is(0);
    endtask

    task automatic fill_and_drain;
        repeat (3) begin
            write_words(256);
            level_is(256);
            read_words(256);
            level_is(0);
        end
    endtask

    task automatic errors_and_recovery;
        integer target;
        write_words(256);
        level_is(256);
        target = denied_w + 12;
        manual_w = 1;
        wait (denied_w == target);
        #2; manual_w = 0;
        @(negedge wclk); #2;
        level_is(256);
        read_words(256);
        level_is(0);
        target = denied_r + 12;
        manual_r = 1;
        wait (denied_r == target);
        #2; manual_r = 0;
        @(negedge rclk); #2;
        write_words(1); // writes the current empty head address before the read flag opens.
        level_is(1);
        read_words(1);
        level_is(0);
    endtask

    // Registered flags may follow genuine threshold crossings on successive edges.
    // Between active edges they must remain stable, including remote clock updates.
    time af_edge, ae_edge;
    always @(posedge wclk) af_edge = $time;
    always @(posedge rclk) ae_edge = $time;
    always @(w_af) if (arst_n && w_active && $time != af_edge)
        $fatal(1, "FAIL inter-edge almost full ch=%0d", CH);
    always @(r_ae) if (arst_n && r_active && $time != ae_edge)
        $fatal(1, "FAIL inter-edge almost empty ch=%0d", CH);

    task automatic thresholds;
        integer level, step;
        // Repeat both directions near both thresholds. Level signals have time to settle.
        write_words(AE);
        level_is(AE);
        repeat (3) begin
            write_words(1); level_is(AE+1);
            read_words(1); level_is(AE);
        end
        write_words(AF-AE-1); level_is(AF-1);
        repeat (3) begin
            write_words(1); level_is(AF);
            read_words(1); level_is(AF-1);
        end
        drain();
        // The per-edge checker verifies propagation during a continuous ramp.
        write_words(AF+2);
        read_words(AF+2);
        level_is(0);
    endtask

    task automatic stall(input integer count);
        integer target;
        target = bp_beats + count;
        manual_ready = 0;
        manual_r = 1;
        wait (bp_beats == target);
        #2; manual_r = 0;
        @(negedge rclk); #2;
        manual_ready = 1;
    endtask

    task automatic backpressure;
        write_words(16);
        level_is(16);
        stall(2);
        stall(6);
        fork
            stall(40);
            write_words(16);
        join
        read_words(16);
        drain();
    endtask

    task automatic latency;
        time launch_at;
        fork
            begin
                @(negedge rclk); #2;
                wait (!r_empty);
                first_read_time = $time;
            end
            begin
                manual_w = 1;
                @(negedge wclk); #2;
                @(posedge wclk);
                launch_at = $time;
                #2; manual_w = 0;
            end
        join
        fill_latency_ps = first_read_time - launch_at;
        if (fill_latency_ps <= 0 || fill_latency_ps > group_ps * (STAGES+1))
            $fatal(1, "FAIL first word latency ch=%0d", CH);
        drain();
    endtask

    task automatic traffic(input integer n_groups, input integer mode_shift, input bit scored);
        integer begin_w, begin_r, begin_wrq, begin_rrq, begin_dw, begin_dr, begin_bp;
        integer begin_overlap, mode_w, mode_r, start_w, start_r, start_wrq, start_rrq;
        integer grp, mode, mode_groups, offset;
        time start_at;
        begin_w = accepted_w; begin_r = accepted_r;
        begin_wrq = w_requests; begin_rrq = r_requests;
        begin_dw = denied_w; begin_dr = denied_r; begin_bp = bp_beats;
        begin_overlap = overlap_edges;
        start_at = $time;
        for (offset = 0; offset < 4; offset++) begin
            mode = (offset+mode_shift) % 4;
            mode_groups = ((offset+1)*n_groups)/4 - (offset*n_groups)/4;
            start_w = accepted_w; start_r = accepted_r;
            start_wrq = w_requests; start_rrq = r_requests;
            for (grp = 0; grp < mode_groups; grp++) begin
                stimulus = mode;
                group_index = grp;
                #(group_ps);
            end
            if (scored) begin
                if ((mode == 0 && w_requests-start_wrq <= r_requests-start_rrq) ||
                    (mode == 1 && r_requests-start_rrq <= w_requests-start_wrq))
                    $fatal(1, "FAIL random traffic mix ch=%0d mode=%0d", CH, mode);
                $display("MODE ch=%0d mode=%0d groups=%0d w_req=%0d r_req=%0d writes=%0d reads=%0d",
                         CH, mode, mode_groups, w_requests-start_wrq, r_requests-start_rrq,
                         accepted_w-start_w, accepted_r-start_r);
            end
        end
        if (scored) begin
            if (n_groups < 5000 || overlap_edges == begin_overlap || accepted_w == begin_w ||
                accepted_r == begin_r ||
                w_requests-begin_wrq != accepted_w-begin_w + denied_w-begin_dw ||
                r_requests-begin_rrq != accepted_r-begin_r + denied_r-begin_dr + bp_beats-begin_bp)
                $fatal(1, "FAIL MIX request accounting/concurrency ch=%0d", CH);
            $display("MIX ch=%0d groups=%0d elapsed_ps=%0t w_req=%0d r_req=%0d writes=%0d reads=%0d ovf=%0d unf=%0d bp_cycles=%0d overlap=%0d inv_start=%0d inv_end=%0d",
                     CH, n_groups, $time-start_at, w_requests-begin_wrq, r_requests-begin_rrq,
                     accepted_w-begin_w, accepted_r-begin_r, denied_w-begin_dw, denied_r-begin_dr,
                     bp_beats-begin_bp, overlap_edges-begin_overlap, begin_w-begin_r,
                     accepted_w-accepted_r);
        end
        stimulus = -1;
    endtask

    task automatic full_rate(input integer groups);
        integer ww, rr, window, writes, reads, start_inventory, end_inventory;
        manual_w = 1; manual_r = 1;
        #(512*group_ps);  // allow initial inventory to drain or settle at full
        ww = accepted_w;
        rr = accepted_r;
        window = groups * group_ps;
        #(window);
        writes = accepted_w - ww;
        reads = accepted_r - rr;
        start_inventory = ww - rr;
        end_inventory = accepted_w - accepted_r;
        $display("THROUGHPUT ch=%0d elapsed_ps=%0d writes=%0d reads=%0d inv_start=%0d inv_end=%0d latency_ps=%0d",
                 CH, window, writes, reads, start_inventory, end_inventory, fill_latency_ps);
        if (writes <= 0 || reads <= 0 || writes - reads != end_inventory - start_inventory)
            $fatal(1, "FAIL full-rate progress or conservation ch=%0d", CH);
        manual_w = 0; manual_r = 0;
        drain();
    endtask

    task automatic report;
        if (level_bins != 5'h1f || up_bins != 4'hf || down_bins != 4'hf ||
            flag_bins != 4'hf || threshold_bins != 4'hf || op_bins != 6'h3f ||
            w_modes != 4'hf || r_modes != 4'hf || cross_wrap != 2'b11 ||
            bp_length_bins != 3'b111 || reset_checks != 2 ||
            w_release_checks != 2 || r_release_checks != 2)
            $fatal(1, "FAIL coverage ch=%0d level=%h up=%h down=%h flags=%h thr=%h op=%h wmode=%h rmode=%h wrap=%h bp=%h rst=%0d",
                   CH, level_bins, up_bins, down_bins, flag_bins, threshold_bins, op_bins,
                   w_modes, r_modes, cross_wrap, bp_length_bins, reset_checks);
        $display("COVER ch=%0d level=%b up=%b down=%b flags=%b thresholds=%b operations=%b write_modes=%b read_modes=%b wrap=%b bp_lengths=%b reset_checks=%0d w_release_checks=%0d r_release_checks=%0d write_checks=%0d read_checks=%0d",
                 CH, level_bins, up_bins, down_bins, flag_bins, threshold_bins, op_bins,
                 w_modes, r_modes, cross_wrap, bp_length_bins, reset_checks,
                 w_release_checks, r_release_checks, w_checks, r_checks);
    endtask
endmodule
