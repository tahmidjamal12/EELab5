module wave_display (
    input clk,
    input reset,
    input [10:0] x,
    input [9:0]  y,
    input valid,
    input read_index,
    input [7:0] read_value,
    output [8:0] read_address,
    output valid_pixel,
    output [7:0] r,
    output [7:0] g,
    output [7:0] b
);

    // 1. Address Translation
    // We display in the "valid VGA area" (middle 512 pixels).
    // X ranges: 256 to 767.
    // Logic: x[9] determines the quadrant offset (0 for 256-511, 1 for 512-767).
    // x[7:1] provides the 0-127 index within that block (dropping LSB x[0]).
    assign read_address = {read_index, x[9], x[7:1]};

    // 2. Data Logic & "Connectivity"
    // We need to draw a line from the previous value to the current value.
    // Because RAM has latency and x advances, we need to carefully latch values.
    
    reg [7:0] current_val;
    reg [7:0] prev_val;
    reg [8:0] last_address;

    wire [7:0] adj_current = (current_val >> 1) + 8'd32;
    wire [7:0] adj_prev    = (prev_val >> 1) + 8'd32;

    always @(posedge clk) begin
        if (reset) begin
            current_val <= 8'd0;
            prev_val <= 8'd0;
            last_address <= 9'd0;
        end else begin
            // Detect when the computed read address changes.
            // When it changes, the 'read_value' currently on the input 
            // is the data for the *previous* address (due to RAM latency).
            // Actually, simplified approach:
            // When address changes, shift current -> prev, and load new.
            // Note: Since x LSB is dropped, address changes every 2 cycles.
            if (read_address != last_address) begin
                 prev_val <= current_val;
                 current_val <= read_value; // Load the new value coming from RAM
                 last_address <= read_address;
            end
        end
    end

    // 3. Region Validation
    // Valid X: 256 <= x < 768. 
    // In binary: 001... or 010... => (x[10:8] == 3'b001) || (x[10:8] == 3'b010)
    // Simplified: !x[10] && (x[9] ^ x[8])? No, simpler to just check ranges.
    wire x_valid = (x >= 11'd256) && (x < 11'd768);

    // Valid Y: Top half of screen (y < 512) => y[9] == 0.
    wire y_valid = (y[9] == 1'b0);

    // 4. Pixel Logic
    // Translate Y to "value space" by dropping MSB (checked by y_valid) and LSB.
    wire [7:0] y_val = y[8:1];
    
    // Determine bounds for the line segment
    reg [7:0] min_val, max_val;
    always @(*) begin
        if (adj_current < adj_prev) begin
            min_val = adj_current;
            max_val = adj_prev;
        end else begin
            min_val = adj_prev;
            max_val = adj_current;
        end
    end

    // Pixel is on if within X/Y bounds and Y value is between wave points
    assign valid_pixel = valid && x_valid && y_valid && 
                         (y_val >= min_val) && (y_val <= max_val);

    // 5. Color Output
    // White for the wave, Black background.
    assign r = valid_pixel ? 8'hFF : 8'h00;
    assign g = valid_pixel ? 8'hFF : 8'h00;
    assign b = valid_pixel ? 8'hFF : 8'h00;

endmodule
