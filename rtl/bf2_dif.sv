`timescale 1ns/1ps

module bf2_dif #(
    parameter int DATA_W = 16,
    parameter int FRAC_W = 15
)(
    input  logic signed [DATA_W-1:0] xr,
    input  logic signed [DATA_W-1:0] xi,
    input  logic signed [DATA_W-1:0] yr,
    input  logic signed [DATA_W-1:0] yi,

    input  logic signed [DATA_W-1:0] wr,
    input  logic signed [DATA_W-1:0] wi,

    output logic signed [DATA_W-1:0] sumr,
    output logic signed [DATA_W-1:0] sumi,
    output logic signed [DATA_W-1:0] twr,
    output logic signed [DATA_W-1:0] twi
);

    logic signed [DATA_W-1:0] diff_r;
    logic signed [DATA_W-1:0] diff_i;

    always_comb begin
        sumr   = xr + yr;
        sumi   = xi + yi;
        diff_r = xr - yr;
        diff_i = xi - yi;
    end

    complex_mult_q #(
        .DATA_W(DATA_W),
        .FRAC_W(FRAC_W)
    ) u_cmul (
        .ar(diff_r),
        .ai(diff_i),
        .br(wr),
        .bi(wi),
        .pr(twr),
        .pi(twi)
    );

endmodule
