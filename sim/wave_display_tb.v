module wave_display_tb();
    reg clk, reset, valid, read_index;
    reg [10:0] x;
    reg [9:0] y;
    reg [7:0] read_value;
    
    wire [8:0] read_address;
    wire valid_pixel;
    wire [7:0] r, g, b;

    wave_display dut (
        .clk(clk),
        .reset(reset),
        .x(x),
        .y(y),
        .valid(valid),
        .read_index(read_index),
        .read_value(read_value),
        .read_address(read_address),
        .valid_pixel(valid_pixel),
        .r(r), .g(g), .b(b)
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
        x = 11'd0;
        y = 10'd0;
        valid = 1'b0;
        read_index = 1'b0;
        read_value = 8'd0;
        #40;

        // Test 1: Outside of valid X/Y range
        $display("Test 1: x=0, y=0. Should be inactive.");
        valid = 1'b1;
        #10;
        $display("  valid_pixel=%b (expected: 0)", valid_pixel);

        // Test 2: Enter valid Wave region (x=256)
        $display("Test 2: Entering wave region x=256.");
        x = 11'd256; 
        y = 10'd64; // Middle of upper half (y=128/2)
        #10;
        $display("  read_address requested: %h", read_address);
        
        // Simulate RAM delay
        // At x=256, addr 0 is requested. At x=257, we provide data for addr 0.
        x = 11'd257;
        read_value = 8'd64; // Wave sample value
        #10;
        
        // Test 3: Check pixel high at the wave height
        $display("Test 3: Checking if pixel is high at wave height.");
        // Note: Adjusted height in wave_display is (64 >> 1) + 32 = 64.
        y = 10'd128; // y_val = 64
        #10;
        $display("  At y=128 (y_val=64): valid_pixel=%b, color=%h", valid_pixel, {r,g,b});

        #100;
        $display("Wave Display tests complete!");
        $finish;
    end
endmodule