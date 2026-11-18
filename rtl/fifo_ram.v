// One write clock, combinational read. The FIFO qualifies the read data.
module fifo_ram #(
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
