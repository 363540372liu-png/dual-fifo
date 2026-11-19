`timescale 1ps/1ps

module tb_dual_fifo #(
    parameter integer STAGES = 2,
    parameter integer AF = 224,
    parameter integer AE = 32
);
    reg arst_n = 1;
    reg [1:0] wclk = 0, rclk = 0;
    wire [1:0] w_req, r_req, r_ready;
    wire [63:0] w_data, r_data;
    wire [1:0] w_active, r_active, w_full, r_empty, w_af, r_ae, r_valid, r_bp;
    wire [149:0] write_status;
    wire [279:0] read_status;
    integer tw [0:1], tr [0:1], pw [0:1], pr [0:1], group_ps [0:1];
    integer seed, groups, profile, phase, settle_ps;
    bit clock_enable;
    bit [6:0] joint_bins;
    bit joint_transfer_window, joint_opposite_window, joint_random_window;
    bit opposite_sample, transfer_sample, random_sample;
    string wavefile;

    dual_async_fifo #(.SYNC_STAGES(STAGES), .AF_THRESHOLD(AF), .AE_THRESHOLD(AE)) dut (
        .arst_n(arst_n), .wclk(wclk), .rclk(rclk), .w_req(w_req), .w_data(w_data),
        .r_req(r_req), .r_ready(r_ready), .w_active(w_active), .r_active(r_active),
        .w_full(w_full), .r_empty(r_empty), .w_almost_full(w_af), .r_almost_empty(r_ae),
        .r_valid(r_valid), .r_backpressure(r_bp), .r_data(r_data),
        .write_status(write_status), .read_status(read_status)
    );

    wire [147:0] diag_status = dut.diag_status;
`ifdef COMPARE_BASE
    base_compare #(STAGES,AF,AE) mirror(.w_almost_full(w_af),.r_almost_empty(r_ae),
        .r_backpressure(r_bp),.*);
`endif
    genvar ch;
    generate for (ch = 0; ch < 2; ch++) begin : test_ch
`ifdef COMPARE_BASE
        always @(posedge wclk[ch]) if (w_active[ch] &&
            {dut.channel[ch].fifo.wbin,dut.channel[ch].fifo.wgray} !==
            {mirror.original.channel[ch].fifo.wbin,mirror.original.channel[ch].fifo.wgray})
            $fatal(1,"FAIL write pointer lockstep");
        always @(posedge rclk[ch]) if (r_active[ch] &&
            {dut.channel[ch].fifo.rbin,dut.channel[ch].fifo.rgray} !==
            {mirror.original.channel[ch].fifo.rbin,mirror.original.channel[ch].fifo.rgray})
            $fatal(1,"FAIL read pointer lockstep");
`endif
        diag_check #(16,16,ch) diagnostic_check(rclk[ch],r_active[ch],r_req[ch],r_ready[ch],
            r_empty[ch],read_status[ch*140+:140],diag_status[ch*74+:74]);
        time last_w, last_r;
        integer w_edges = 0, r_edges = 0, ties = 0, near_edges = 0;
        fifo_check #(.CH(ch), .STAGES(STAGES), .AF(AF), .AE(AE)) test (
            .arst_n(arst_n), .wclk(wclk[ch]), .rclk(rclk[ch]), .group_ps(group_ps[ch]),
            .w_active(w_active[ch]), .r_active(r_active[ch]), .w_full(w_full[ch]),
            .r_empty(r_empty[ch]), .w_af(w_af[ch]), .r_ae(r_ae[ch]),
            .r_valid(r_valid[ch]), .r_bp(r_bp[ch]), .r_data(r_data[ch*32 +: 32]),
            .write_record(write_status[ch*75 +: 75]), .read_record(read_status[ch*140 +: 140]),
            .wbin(dut.channel[ch].fifo.wbin), .rbin(dut.channel[ch].fifo.rbin),
            .wgray(dut.channel[ch].fifo.wgray), .rgray(dut.channel[ch].fifo.rgray),
            .ram_we(dut.channel[ch].fifo.wr_fire),
            .w_req(w_req[ch]), .w_data(w_data[ch*32 +: 32]), .r_req(r_req[ch]), .r_ready(r_ready[ch])
        );
        initial begin
            wait (clock_enable);
            #(pw[ch]);
            forever #(tw[ch]/2) wclk[ch] = !wclk[ch];
        end
        initial begin
            wait (clock_enable);
            #(pr[ch]);
            forever #(tr[ch]/2) rclk[ch] = !rclk[ch];
        end
        always @(posedge wclk[ch]) begin
            if (w_edges > 0 && $time-last_w != tw[ch]) $fatal(1, "FAIL write period");
            last_w = $time;
            w_edges++;
            if (joint_transfer_window && w_req[ch] && !w_full[ch] && w_req[1-ch] && !w_full[1-ch] &&
                r_req[ch] && r_ready[ch] && r_valid[ch] &&
                r_req[1-ch] && r_ready[1-ch] && r_valid[1-ch]) transfer_sample = 1;
            if (joint_opposite_window && ch == 0 && w_req[0] && !w_full[0] &&
                r_req[1] && r_ready[1] && r_valid[1]) opposite_sample = 1;
            if (joint_random_window && test_ch[0].test.stimulus >= 0 &&
                test_ch[1].test.stimulus >= 0 &&
                test_ch[0].test.stimulus != test_ch[1].test.stimulus) random_sample = 1;
        end
        always @(posedge rclk[ch]) begin : phase_monitor
            time edge_at;
            if (r_edges > 0 && $time-last_r != tr[ch]) $fatal(1, "FAIL read period");
            edge_at = $time;
            last_r = $time;
            r_edges++;
            #1;
            if (w_edges > 0 && last_w == edge_at) ties++;
            if (w_edges > 0 && (last_w == edge_at + 1 || last_w + 1 == edge_at)) near_edges++;
        end
    end endgenerate

    task automatic settle_both;
        #(settle_ps * (STAGES+5));
    endtask

    task automatic expect_joint(input reg condition, input integer index);
        if (condition !== 1)
            $fatal(1, "FAIL combined state bin=%0d t=%0t", index, $time);
        joint_bins[index] = 1;
    endtask

    initial begin : run_tests
        integer option_value;
        integer prior_w_a, prior_r_b;
        option_value = $value$plusargs("seed=%d", seed);
        if (!option_value) seed = 17;
        option_value = $value$plusargs("groups=%d", groups);
        if (!option_value) groups = 6000;
        option_value = $value$plusargs("profile=%d", profile);
        if (!option_value) profile = 0;
        option_value = $value$plusargs("phase=%d", phase);
        if (!option_value) phase = 0;
        if (groups < 5000 || groups > 40000 || profile < 0 || profile > 1 || phase < 0 || phase > 2)
            $fatal(1, "FAIL arguments");
        tw[0] = 10000; tr[0] = 6000; tw[1] = 14000; tr[1] = 4000;
        if (profile == 1) begin
            tw[0] = 2000; tr[0] = 32000;
            tw[1] = 32000; tr[1] = 2000;
        end
        pw[0] = 0; pw[1] = 0;
        pr[0] = (profile == 0) ? 0 : 1000; pr[1] = 1000;
        case (phase)
            1: begin pr[0] += 1; pr[1] += 1; end
            2: begin pw[0] += 137; pw[1] += 907; pr[0] += 863; pr[1] += 1823; end
        endcase
        group_ps[0] = (tw[0] > tr[0] ? tw[0] : tr[0]) + 2;
        group_ps[1] = (tw[1] > tr[1] ? tw[1] : tr[1]) + 2;
        settle_ps = (group_ps[0] > group_ps[1]) ? group_ps[0] : group_ps[1];
        test_ch[0].test.init_rng(seed);
        test_ch[1].test.init_rng(seed);
        test_ch[0].test.w_pct = (tw[0] > tr[0]) ? 90 : (90*tw[0])/tr[0] + 1;
        test_ch[0].test.r_pct = (tr[0] > tw[0]) ? 96 : (96*tr[0])/tw[0] + 1;
        test_ch[1].test.w_pct = (tw[1] > tr[1]) ? 90 : (90*tw[1])/tr[1] + 1;
        test_ch[1].test.r_pct = (tr[1] > tw[1]) ? 96 : (96*tr[1])/tw[1] + 1;
        $display("CONFIG seed=%0d stages=%0d profile=%0d phase=%0d groups=%0d aw=%0d ar=%0d bw=%0d br=%0d aw_phase=%0d ar_phase=%0d bw_phase=%0d br_phase=%0d AF=%0d AE=%0d",
                 seed, STAGES, profile, phase, groups, tw[0], tr[0], tw[1], tr[1],
                 pw[0], pr[0], pw[1], pr[1], AF, AE);
        if ($value$plusargs("wave=%s", wavefile)) begin
            $dumpfile(wavefile);
            $dumpvars(0, arst_n, wclk, rclk, w_req, w_data, r_req, r_ready, w_active, r_active,
                      w_full, r_empty, w_af, r_ae, r_valid, r_bp, r_data, write_status, read_status);
            $dumpvars(0, dut.channel[0].fifo.wbin, dut.channel[0].fifo.rbin,
                      dut.channel[0].fifo.wgray, dut.channel[0].fifo.rgray,
                      dut.channel[1].fifo.wbin, dut.channel[1].fifo.rbin,
                      dut.channel[1].fifo.wgray, dut.channel[1].fifo.rgray);
        end

        #2; arst_n = 0; clock_enable = 1;
        settle_both();
        #37; arst_n = 1;
        wait ((&w_active) && (&r_active));
        settle_both();
        fork
            test_ch[0].test.latency();
            test_ch[1].test.latency();
        join
        fork
            test_ch[0].test.fill_and_drain();
            test_ch[1].test.fill_and_drain();
        join
        $display("SCENARIO 6.1 PASS t_ps=%0t", $time);

        fork
            test_ch[0].test.traffic(groups, 0, 1);
            test_ch[1].test.traffic(groups, 1, 1);
        join
        fork
            test_ch[0].test.drain();
            test_ch[1].test.drain();
        join
        $display("SCENARIO 6.2 PASS t_ps=%0t", $time);

        fork
            test_ch[0].test.errors_and_recovery();
            test_ch[1].test.errors_and_recovery();
        join
        $display("SCENARIO 6.3 PASS t_ps=%0t", $time);

        fork
            test_ch[0].test.thresholds();
            test_ch[1].test.thresholds();
        join
        $display("SCENARIO 6.4 PASS t_ps=%0t", $time);

        fork
            test_ch[0].test.backpressure();
            test_ch[1].test.backpressure();
        join
        // Both independent producers randomize w_req, and both consumers randomize r_ready.
        fork
            test_ch[0].test.traffic(384, 3, 0);
            test_ch[1].test.traffic(384, 3, 0);
        join
        fork
            test_ch[0].test.drain();
            test_ch[1].test.drain();
        join
        $display("SCENARIO 6.5 PASS t_ps=%0t", $time);
        // One full FIFO and one empty FIFO, then reverse their roles.
        test_ch[0].test.write_words(256);
        settle_both();
        expect_joint(w_full[0] && r_empty[1], 0);
        test_ch[0].test.drain();
        test_ch[1].test.write_words(256);
        settle_both();
        expect_joint(r_empty[0] && w_full[1], 1);
        test_ch[1].test.drain();

        fork
            test_ch[0].test.write_words(AF);
            test_ch[1].test.write_words(AF);
        join
        settle_both();
        expect_joint(w_af == 2'b11, 2);
        fork
            test_ch[0].test.stall(40);
            test_ch[1].test.stall(40);
            begin
                wait (r_bp == 2'b11);
                #1;
                expect_joint(r_bp == 2'b11, 3);
            end
        join

        joint_transfer_window = 1;
        fork
            test_ch[0].test.full_rate(2400);
            test_ch[1].test.full_rate(2400);
        join
        joint_transfer_window = 0;
        expect_joint(transfer_sample, 4);

        test_ch[1].test.write_words(128);
        settle_both();
        prior_w_a = test_ch[0].test.accepted_w;
        prior_r_b = test_ch[1].test.accepted_r;
        joint_opposite_window = 1;
        fork
            test_ch[0].test.write_words(128);
            test_ch[1].test.read_words(128);
        join
        joint_opposite_window = 0;
        expect_joint(opposite_sample && test_ch[0].test.accepted_w == prior_w_a + 128 &&
                     test_ch[1].test.accepted_r == prior_r_b + 128 && r_empty[1], 5);
        joint_random_window = 1;
        fork
            test_ch[0].test.traffic(384, 0, 0);
            test_ch[1].test.traffic(384, 2, 0);
        join
        joint_random_window = 0;
        expect_joint(random_sample, 6);
        fork
            test_ch[0].test.drain();
            test_ch[1].test.drain();
        join
        $display("SCENARIO 6.6 PASS t_ps=%0t joint=%b", $time, joint_bins);

        // Reset with queued words and requests held. Both FIFOs must start fresh.
        fork
            test_ch[0].test.write_words(8);
            test_ch[1].test.write_words(8);
        join
        test_ch[0].test.manual_w = 1; test_ch[1].test.manual_w = 1;
        test_ch[0].test.manual_r = 1; test_ch[1].test.manual_r = 1;
        test_ch[0].test.manual_ready = 0; test_ch[1].test.manual_ready = 0;
        #41; arst_n = 0;
        settle_both();
        test_ch[0].test.manual_w = 0; test_ch[1].test.manual_w = 0;
        test_ch[0].test.manual_r = 0; test_ch[1].test.manual_r = 0;
        test_ch[0].test.manual_ready = 1; test_ch[1].test.manual_ready = 1;
        settle_both();
        #57; arst_n = 1;
        wait ((&w_active) && (&r_active));
        settle_both();
        if (r_data !== 64'b0 || write_status !== 150'b0 ||
            read_status !== {137'b0, 3'b110, 137'b0, 3'b110})
            $fatal(1, "FAIL reset restart state");
        fork
            test_ch[0].test.write_words(257);
            begin
                #(2*settle_ps);
                test_ch[0].test.read_words(257);
            end
            test_ch[1].test.write_words(257);
            begin
                #(2*settle_ps);
                test_ch[1].test.read_words(257);
            end
        join
        test_ch[0].test.level_is(0);
        test_ch[1].test.level_is(0);
        $display("RESET_RESTART PASS t_ps=%0t writes_per_channel=257 reads_per_channel=257", $time);

        if (phase == 0 && (test_ch[0].ties == 0 || test_ch[1].ties == 0))
            $fatal(1, "FAIL coincident edges not exercised");
        if (phase == 1 && (test_ch[0].near_edges == 0 || test_ch[1].near_edges == 0))
            $fatal(1, "FAIL near edges not exercised");
        $display("PHASE ties_a=%0d ties_b=%0d near_a=%0d near_b=%0d",
                 test_ch[0].ties, test_ch[1].ties, test_ch[0].near_edges, test_ch[1].near_edges);
        test_ch[0].test.report();
        test_ch[1].test.report();
        $display("FIFO_REGRESSION_PASS errors=0 t_ps=%0t", $time);
        $finish;
    end
    initial begin
        #4000000000;
        $fatal(1, "FAIL WATCHDOG t=%0t", $time);
    end
endmodule
