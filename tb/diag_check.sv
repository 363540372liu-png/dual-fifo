`timescale 1ps/1ps
module diag_check #(parameter W=16, T=16, CH=0)(
    input clk, active, req, ready, empty,
    input [139:0] status,
    input [2*W+41:0] record
);
    integer length, peak, transfers, cycles, segments;
    bit seen;
    reg [31:0] first_read;
    reg [8:0] first_level;
    integer edges=0;
    always @(posedge clk or negedge active) begin
        if (!active) begin
            length=0; peak=0; transfers=0; cycles=0; segments=0;
            seen=0; first_read=0; first_level=0;
        end else begin
            edges++;
            if (req && !ready && !empty) begin
                if (length==0) segments++;
                cycles++;
                if (length < (64'd1<<W)-1) length++;
                if (length>peak) peak=length;
                if (length>=T && !seen) begin
                    seen=1;
                    first_read=transfers;
                    first_level=status[11:3];
                end
            end else length=0;
            if (req && ready && !empty) transfers++;
        end
        #1;
        if (record !== {length[W-1:0],peak[W-1:0],seen,first_read,first_level} ||
            {status[139:108],status[75:12]} !== {transfers,segments,cycles})
            $fatal(1,"FAIL DIAG ch=%0d t=%0t expected length=%0d peak=%0d seen=%b first=%0d/%0d record=%h",
                   CH,$time,length,peak,seen,first_read,first_level,record);
    end
endmodule
