module wave_capture_tb();
    reg clk, reset, new_sample_ready, wave_display_idle;
    reg [15:0] new_sample_in;
    wire [8:0] write_address;
    wire write_enable, read_index;
    wire [7:0] write_sample;

    wave_capture dut (
        .clk(clk),
        .reset(reset),
        .new_sample_ready(new_sample_ready),
        .new_sample_in(new_sample_in),
        .wave_display_idle(wave_display_idle),
        .write_address(write_address),
        .write_enable(write_enable),
        .write_sample(write_sample),
        .read_index(read_index)
    );

    // Clock and reset
    initial begin
        clk = 1'b0;
        reset = 1'b1;
        repeat (4) #5 clk = ~clk;
        reset = 1'b0;
        forever #5 clk = ~clk;
    end

    // Tests
    initial begin
        new_sample_ready = 1'b0;
        new_sample_in = 16'd0;
        wave_display_idle = 1'b0;
        #40;

        // Test 1: Wait for Zero Crossing
        $display("Test 1: Arming... Sending negative sample, then positive sample.");
        new_sample_in = 16'hF000; // Negative
        new_sample_ready = 1'b1;
        #10;
        new_sample_in = 16'h1000; // Positive (Zero Crossing!)
        #10;
        new_sample_ready = 1'b0;
        $display("  write_enable=%b, address=%d (expected: 1, 1)", write_enable, write_address[7:0]);

        // Test 2: Fill the buffer
        $display("Test 2: Filling buffer with 255 samples...");
        repeat (255) begin
            new_sample_ready = 1'b1;
            new_sample_in = new_sample_in + 16'd10;
            #10;
        end
        new_sample_ready = 1'b0;
        #20;
        $display("  Buffer full. Checking if write_enable is low: %b", write_enable);

        // Test 3: Buffer Swapping
        $display("Test 3: Waiting for display idle to swap buffers.");
        $display("  Current read_index: %b", read_index);
        wave_display_idle = 1'b1;
        #20;
        $display("  After idle, read_index: %b (expected: toggle)", read_index);

        #50;
        $display("Wave Capture tests complete!");
        $finish;
    end
endmodule