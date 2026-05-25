`timescale 1ns/1ps

module tb_fft512_2ch_2par_contig_dif;

    localparam int DATA_W = 16;
    localparam int N      = 512;
    localparam int FRAC_W = 15;

    logic clk_i, resetn_i;
    logic frame_start_i, in_valid_i, in_ch_sel_i;
    logic signed [DATA_W-1:0] in0_re_i, in0_im_i;
    logic signed [DATA_W-1:0] in1_re_i, in1_im_i;

    logic out_valid_o, out_ch_sel_o, out_last_o;
    logic [8:0] out_idx0_o, out_idx1_o;
    logic signed [DATA_W-1:0] out0_re_o, out0_im_o;
    logic signed [DATA_W-1:0] out1_re_o, out1_im_o;

    logic signed [DATA_W-1:0] stim_ch0_re [0:N-1];
    logic signed [DATA_W-1:0] stim_ch0_im [0:N-1];
    logic signed [DATA_W-1:0] stim_ch1_re [0:N-1];
    logic signed [DATA_W-1:0] stim_ch1_im [0:N-1];

    logic signed [DATA_W-1:0] exp_ch0_re [0:N-1];
    logic signed [DATA_W-1:0] exp_ch0_im [0:N-1];
    logic signed [DATA_W-1:0] exp_ch1_re [0:N-1];
    logic signed [DATA_W-1:0] exp_ch1_im [0:N-1];

    integer error_count;
    integer timeout_count;

    fft512_2ch_2par_contig_dif_top #(
        .DATA_W(DATA_W),
        .N(N),
        .FRAC_W(FRAC_W)
    ) dut (
        .clk_i(clk_i),
        .resetn_i(resetn_i),
        .frame_start_i(frame_start_i),
        .in_valid_i(in_valid_i),
        .in_ch_sel_i(in_ch_sel_i),
        .in0_re_i(in0_re_i),
        .in0_im_i(in0_im_i),
        .in1_re_i(in1_re_i),
        .in1_im_i(in1_im_i),
        .out_valid_o(out_valid_o),
        .out_ch_sel_o(out_ch_sel_o),
        .out_last_o(out_last_o),
        .out_idx0_o(out_idx0_o),
        .out_idx1_o(out_idx1_o),
        .out0_re_o(out0_re_o),
        .out0_im_o(out0_im_o),
        .out1_re_o(out1_re_o),
        .out1_im_o(out1_im_o)
    );

    always #5 clk_i = ~clk_i;

    task automatic load_input_vectors();
        integer fd;
        integer r;
        begin
            fd = $fopen("./tb/input_fft512.txt", "r");

            if (fd == 0) begin
                $display("ERROR: cannot open ./tb/input_fft512.txt");
                $finish;
            end

            for (int i = 0; i < N; i++) begin
                r = $fscanf(fd, "%d %d %d %d\n",
                    stim_ch0_re[i],
                    stim_ch0_im[i],
                    stim_ch1_re[i],
                    stim_ch1_im[i]
                );

                if (r != 4) begin
                    $display("ERROR: input file read failed at line %0d", i);
                    $finish;
                end
            end

            $fclose(fd);
        end
    endtask

    task automatic load_expected_vectors();
        integer fd;
        integer r;
        integer idx;
        begin
            fd = $fopen("./tb/expected_fft512.txt", "r");

            if (fd == 0) begin
                $display("ERROR: cannot open ./tb/expected_fft512.txt");
                $finish;
            end

            for (int i = 0; i < N; i++) begin
                r = $fscanf(fd, "%d %d %d %d %d\n",
                    idx,
                    exp_ch0_re[i],
                    exp_ch0_im[i],
                    exp_ch1_re[i],
                    exp_ch1_im[i]
                );

                if (r != 5) begin
                    $display("ERROR: expected file read failed at line %0d", i);
                    $finish;
                end
            end

            $fclose(fd);
        end
    endtask

    task automatic apply_reset();
        begin
            resetn_i      = 1'b0;
            frame_start_i = 1'b0;
            in_valid_i    = 1'b0;
            in_ch_sel_i   = 1'b0;

            in0_re_i = '0;
            in0_im_i = '0;
            in1_re_i = '0;
            in1_im_i = '0;

            repeat (8) @(posedge clk_i);
            resetn_i = 1'b1;
            repeat (4) @(posedge clk_i);
        end
    endtask

    task automatic drive_frames();
        begin
            for (int i = 0; i < N; i += 2) begin
                @(posedge clk_i);
                frame_start_i <= (i == 0);
                in_valid_i    <= 1'b1;
                in_ch_sel_i   <= 1'b0;

                in0_re_i <= stim_ch0_re[i];
                in0_im_i <= stim_ch0_im[i];
                in1_re_i <= stim_ch0_re[i+1];
                in1_im_i <= stim_ch0_im[i+1];
            end

            for (int i = 0; i < N; i += 2) begin
                @(posedge clk_i);
                frame_start_i <= 1'b0;
                in_valid_i    <= 1'b1;
                in_ch_sel_i   <= 1'b1;

                in0_re_i <= stim_ch1_re[i];
                in0_im_i <= stim_ch1_im[i];
                in1_re_i <= stim_ch1_re[i+1];
                in1_im_i <= stim_ch1_im[i+1];
            end

            @(posedge clk_i);
            frame_start_i <= 1'b0;
            in_valid_i    <= 1'b0;
            in_ch_sel_i   <= 1'b0;
            in0_re_i      <= '0;
            in0_im_i      <= '0;
            in1_re_i      <= '0;
            in1_im_i      <= '0;
        end
    endtask

    task automatic check_output(
        input logic ch,
        input logic [8:0] idx,
        input logic signed [DATA_W-1:0] got_re,
        input logic signed [DATA_W-1:0] got_im
    );
        logic signed [DATA_W-1:0] exp_re;
        logic signed [DATA_W-1:0] exp_im;

        begin
            if (ch == 1'b0) begin
                exp_re = exp_ch0_re[idx];
                exp_im = exp_ch0_im[idx];
            end
            else begin
                exp_re = exp_ch1_re[idx];
                exp_im = exp_ch1_im[idx];
            end

            if ((got_re !== exp_re) || (got_im !== exp_im)) begin
                $display("FAIL CH%0d idx=%0d GOT=(%0d,%0d) EXP=(%0d,%0d)",
                    ch, idx, got_re, got_im, exp_re, exp_im
                );
                error_count = error_count + 1;
            end
        end
    endtask

    task automatic wait_and_check();
        begin
            timeout_count = 0;

            while (!(out_valid_o && out_last_o && out_ch_sel_o)) begin
                @(posedge clk_i);
                timeout_count++;

                if (timeout_count > 12000) begin
                    $display("FAIL: TIMEOUT waiting for FFT outputs");
                    error_count = error_count + 1;
                    break;
                end

                if (out_valid_o) begin
                    check_output(out_ch_sel_o, out_idx0_o, out0_re_o, out0_im_o);
                    check_output(out_ch_sel_o, out_idx1_o, out1_re_o, out1_im_o);
                end
            end
        end
    endtask

    initial begin
        clk_i       = 1'b0;
        error_count = 0;

        $display("==================================================");
        $display("FFT512 VERSION 102 FILE-BASED VERIFICATION");
        $display("Folded iterative core: one butterfly reused across all stages");
        $display("==================================================");

        load_input_vectors();
        load_expected_vectors();

        apply_reset();
        drive_frames();
        wait_and_check();

        if (error_count == 0) begin
            $display("==================================================");
            $display("PASS: MATLAB golden output matches DUT");
            $display("==================================================");
        end
        else begin
            $display("==================================================");
            $display("FAIL: DUT mismatches found. error_count=%0d", error_count);
            $display("==================================================");
        end

        #20;
        $finish;
    end

endmodule
