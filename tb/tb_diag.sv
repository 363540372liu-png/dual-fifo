`timescale 1ps/1ps
module tb_diag #(parameter W=16,T=16);
    localparam BITS=2*W+42;
    reg arst_n=1;
    reg [1:0] wclk=0,rclk=0,w_req=0,r_req=0,r_ready=3;
    wire [63:0] w_data,r_data;
    wire [1:0] w_active,r_active,w_full,r_empty,w_almost_full,r_almost_empty,r_valid,r_backpressure;
    wire [149:0] write_status;
    wire [279:0] read_status;
    wire [2*BITS-1:0] diag_status;
    dual_async_fifo #(.STALL_WIDTH(W),.STALL_TIMEOUT_THRESHOLD(T)) dut(.*);
    always #5000 wclk[0]=!wclk[0];
    always #3000 rclk[0]=!rclk[0];
    always #7000 wclk[1]=!wclk[1];
    always #2000 rclk[1]=!rclk[1];

    for(genvar ch=0;ch<2;ch++) begin: lane
        integer sent,received;
        assign w_data[32*ch+:32]=sent+10000*ch;
        always @(posedge wclk[ch] or negedge w_active[ch])
            if(!w_active[ch]) sent<=0;
            else if(w_req[ch]&&!w_full[ch]) sent<=sent+1;
        always @(posedge rclk[ch] or negedge r_active[ch])
            if(!r_active[ch]) received<=0;
            else if(r_req[ch]&&r_ready[ch]&&!r_empty[ch]) begin
                if(r_data[ch*32+:32] !== received+10000*ch) $fatal(1,"FAIL ordered data");
                received<=received+1;
            end
        diag_check #(W,T,ch) check(rclk[ch],r_active[ch],r_req[ch],r_ready[ch],
            r_empty[ch],read_status[140*ch+:140],diag_status[BITS*ch+:BITS]);
    end
`ifdef COMPARE_BASE
    base_compare mirror(.*);
`endif
    task automatic reset_all;
        #53; arst_n=0; #101;
        if(diag_status !== 0) $fatal(1,"FAIL reset record");
        w_req=0; r_req=0; r_ready=3;
        #26003; arst_n=1; wait(&w_active && &r_active); #11;
    endtask
    task automatic p_rclk(input int ch);
        if(ch==0) @(posedge rclk[0]); else @(posedge rclk[1]);
    endtask
    task automatic n_rclk(input int ch);
        if(ch==0) @(negedge rclk[0]); else @(negedge rclk[1]);
    endtask
    task automatic p_wclk(input int ch);
        if(ch==0) @(posedge wclk[0]); else @(posedge wclk[1]);
    endtask
    task automatic n_wclk(input int ch);
        if(ch==0) @(negedge wclk[0]); else @(negedge wclk[1]);
    endtask
    task automatic write_n(input int ch,n);
        n_wclk(ch); w_req[ch]=1;
        repeat(n) p_wclk(ch);
        n_wclk(ch); w_req[ch]=0;
    endtask
    task automatic read_beats(input int ch,n,input bit ready);
        n_rclk(ch); r_req[ch]=1; r_ready[ch]=ready;
        repeat(n) p_rclk(ch);
        #2;
    endtask
    task automatic idle(input int ch);
        n_rclk(ch); r_req[ch]=0;
        p_rclk(ch); #2;
    endtask
    task automatic vector_check(input int ch,len,peak,seen,events,cycles);
        reg [BITS-1:0] recd;
        reg [139:0] stat;
        recd=diag_status[ch*BITS+:BITS]; stat=read_status[ch*140+:140];
        if({recd[BITS-1:41],stat[75:12]} !== {len[W-1:0],peak[W-1:0],seen[0],events,cycles})
            $fatal(1,"FAIL directed vector ch=%0d record=%h status=%h",ch,recd,stat);
        $display("VECTOR ch=%0d len=%0d max=%0d seen=%0d events=%0d cycles=%0d first_reads=%0d first_level=%0d",
                 ch,len,peak,seen,events,cycles,recd[40:9],recd[8:0]);
    endtask
    task automatic distribution(input int ch, input bit long_tail);
        integer n;
        reg [BITS-1:0] recd;
        reg [139:0] stat;
        for(integer segment=0;segment<4;segment++) begin
            n = long_tail ? (segment==3 ? 26 : 2) : 8;
            read_beats(ch,n,0);
            if (segment<3) read_beats(ch,1,1);
        end
        vector_check(ch,n,long_tail ? 26 : 8,long_tail,4,32);
        recd = diag_status[ch*BITS+:BITS];
        stat = read_status[ch*140+:140];
        if (recd[40:0] !== (long_tail ? {32'd3,9'd61} : 41'd0))
            $fatal(1,"FAIL D11 first record");
`ifdef COMPARE_BASE
        if(mirror.reference[ch*140+12+:64] !== stat[75:12]) $fatal(1,"FAIL D11 base totals");
        $display("D11_BASE ch=%0d tail=%0d events=%0d cycles=%0d",ch,long_tail,
                 mirror.reference[ch*140+44+:32],mirror.reference[ch*140+12+:32]);
`endif
        $display("D11_DUT ch=%0d tail=%0d events=%0d cycles=%0d max=%0d seen=%0d first_reads=%0d first_level=%0d",
                 ch,long_tail,stat[75:44],stat[43:12],recd[57:42],recd[41],recd[40:9],recd[8:0]);
        read_beats(ch,61,1);
        if(!r_empty[ch] || read_status[ch*140+108+:32]!==32'd64) $fatal(1,"FAIL D11 drain");
        idle(ch);
    endtask

    string wave;
    initial begin
        if($value$plusargs("wave=%s",wave)) begin $dumpfile(wave); $dumpvars(0,tb_diag); end
        reset_all();
        if(W!=16 || T!=16) begin
            write_n(0,8); wait(!r_empty[0]); read_beats(0,2,1);
            read_beats(0,(1<<W)+4,0); vector_check(0,(1<<W)-1,(1<<W)-1,1,1,(1<<W)+4);
            reset_all(); write_n(0,5); wait(!r_empty[0]); read_beats(0,T,0);
            vector_check(0,T,T,1,1,T);
            $display("D9 PASS width=%0d threshold=%0d",W,T);
        end else begin
            write_n(0,32); read_beats(0,32,1); vector_check(0,0,0,0,0,0);
            if(lane[0].received!=32) $fatal;
            $display("D1 PASS");
            reset_all(); write_n(0,40);
            repeat(16) begin read_beats(0,4,0); read_beats(0,1,1); end
            vector_check(0,0,4,0,16,64); $display("D2 PASS");
            reset_all(); write_n(0,40); read_beats(0,3,1);
            read_beats(0,64,0); vector_check(0,64,64,1,1,64); $display("D3 PASS");
            for(integer n=15;n<=17;n++) begin
                reset_all(); write_n(0,8); read_beats(0,n,0); vector_check(0,n,n,n>=16,1,n);
            end
            $display("D4 PASS");
            read_beats(0,4,1); read_beats(0,29,0); vector_check(0,29,29,1,2,46);
            $display("D5 PASS");
            reset_all(); read_beats(0,70,0); vector_check(0,0,0,0,0,0);
            if(read_status[107:76]!=70) $fatal;
            $display("D6 PASS");
            reset_all(); write_n(0,4); wait(!r_empty[0]);
            fork write_n(0,270); read_beats(0,700,0); join
            if(!w_full[0] || read_status[11:3]!=256 || write_status[42:11]!=18) $fatal;
            vector_check(0,700,700,1,1,700); read_beats(0,256,1);
            if(!r_empty[0] || lane[0].received!=256) $fatal;
            $display("D7 PASS");
            reset_all(); fork write_n(0,64); write_n(1,64); join
            fork begin read_beats(0,32,0); idle(0); end
                 begin read_beats(1,4,0); idle(1); end join
            vector_check(0,0,32,1,1,32); vector_check(1,0,4,0,1,4);
            fork begin read_beats(0,3,0); idle(0); end
                 begin read_beats(1,2,1); read_beats(1,40,0); idle(1); end join
            vector_check(0,0,32,1,2,35); vector_check(1,0,40,1,2,44);
            $display("D8 PASS");
            for(integer swap=0;swap<2;swap++) begin
                reset_all();
                fork write_n(0,64); write_n(1,64); join
                wait(read_status[11:3]==64 && read_status[151:143]==64);
                fork distribution(0,swap!=0); distribution(1,swap==0); join
            end
            $display("D11 PASS");
        end
        $display("DIAG_PASS checks_A=%0d checks_B=%0d",lane[0].check.edges,lane[1].check.edges);
        $finish;
    end
    initial #100000000 $fatal(1,"FAIL watchdog");
endmodule
