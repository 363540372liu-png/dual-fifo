module fifo_reset_release (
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

module fifo_gray_sync #(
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
