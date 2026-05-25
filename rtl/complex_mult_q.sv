`timescale 1ns/1ps

module complex_mult_q #(
    parameter int DATA_W = 16,
    parameter int FRAC_W = 15
)(
    input  logic signed [DATA_W-1:0] ar,
    input  logic signed [DATA_W-1:0] ai,
    input  logic signed [DATA_W-1:0] br,
    input  logic signed [DATA_W-1:0] bi,

    output logic signed [DATA_W-1:0] pr,
    output logic signed [DATA_W-1:0] pi
);

    logic signed [2*DATA_W-1:0] p_rr, p_ii, p_ri, p_ir;
    logic signed [2*DATA_W:0]   tmp_re, tmp_im;

    always_comb begin
        p_rr   = ar * br;
        p_ii   = ai * bi;
        p_ri   = ar * bi;
        p_ir   = ai * br;

        tmp_re = p_rr - p_ii;
        tmp_im = p_ri + p_ir;

        pr = tmp_re >>> FRAC_W;
        pi = tmp_im >>> FRAC_W;
    end

endmodule
