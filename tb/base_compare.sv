`timescale 1ps/1ps
// Identical input wires and clocks. Compare the complete legacy interface pre-NBA.
module base_compare #(parameter STAGES=2, AF=224, AE=32)(
    input arst_n, input [1:0] wclk,rclk,w_req,r_req,r_ready,
    input [63:0] w_data,r_data,
    input [1:0] w_active,r_active,w_full,r_empty,w_almost_full,r_almost_empty,r_valid,r_backpressure,
    input [149:0] write_status,input [279:0] read_status
);
    wire [509:0] actual={w_active,r_active,w_full,r_empty,w_almost_full,r_almost_empty,
                         r_valid,r_backpressure,r_data,write_status,read_status};
    wire [509:0] reference;
    base_dual_async_fifo #(STAGES,AF,AE) original(arst_n,wclk,rclk,w_req,w_data,r_req,r_ready,
        reference[509:508],reference[507:506],reference[505:504],reference[503:502],
        reference[501:500],reference[499:498],reference[497:496],reference[495:494],
        reference[493:430],reference[429:280],reference[279:0]);
    for(genvar ch=0;ch<2;ch++) begin
        always @(posedge rclk[ch]) if(arst_n && actual !== reference) $fatal(1,"FAIL lockstep read");
        always @(posedge wclk[ch]) if(arst_n && actual !== reference) $fatal(1,"FAIL lockstep write");
    end
endmodule
