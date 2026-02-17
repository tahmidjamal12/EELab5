module wave_capture (
    input clk,
    input reset,
    input new_sample_ready,
    input [15:0] new_sample_in,
    input wave_display_idle,
    output reg [8:0] write_address,
    output reg write_enable,
    output [7:0] write_sample,
    output reg read_index
);

    // State definitions
    localparam ARMED  = 2'd0;
    localparam ACTIVE = 2'd1;
    localparam WAIT   = 2'd2;

    reg [1:0] state, next_state;
    reg [7:0] counter, next_counter;
    reg next_read_index;
    reg [15:0] last_sample; // To detect zero crossing

    // Sample processing:
    // 1. Convert 16-bit signed to 8-bit unsigned (0-255). 
    //    Invert MSB of the top 8 bits: {-128 to 127} -> {0 to 255}
    assign write_sample = {~new_sample_in[15], new_sample_in[14:8]};

    // State Update
    always @(posedge clk) begin
        if (reset) begin
            state <= ARMED;
            counter <= 8'd0;
            read_index <= 1'b0;
            last_sample <= 16'd0;
        end else begin
            state <= next_state;
            counter <= next_counter;
            read_index <= next_read_index;
            if (new_sample_ready) begin
                last_sample <= new_sample_in;
            end
        end
    end

    // FSM Logic
    always @(*) begin
        // Default assignments
        next_state = state;
        next_counter = counter;
        next_read_index = read_index;
        write_enable = 1'b0;
        
        // Address is composed of the INVERTED read_index (write to the other buffer) 
        // and the current counter.
        write_address = {~read_index, counter};

        case (state)
            ARMED: begin
                next_counter = 8'd0;
                // Detect Positive Zero Crossing: 
                // Previous sample was negative (MSB=1), Current is positive (MSB=0)
                if (new_sample_ready && last_sample[15] == 1'b1 && new_sample_in[15] == 1'b0) begin
                    next_state = ACTIVE;
                    // Write the first sample immediately upon entering ACTIVE
                    write_enable = 1'b1; 
                    next_counter = 8'd1;
                end
            end

            ACTIVE: begin
                if (new_sample_ready) begin
                    write_enable = 1'b1;
                    if (counter == 8'd255) begin
                        next_state = WAIT;
                        next_counter = 8'd0;
                    end else begin
                        next_counter = counter + 8'd1;
                    end
                end
            end

            WAIT: begin
                // Wait for the display to finish its frame before swapping buffers
                if (wave_display_idle) begin
                    next_read_index = ~read_index; // Flip the buffer
                    next_state = ARMED;
                end
            end
            
            default: next_state = ARMED;
        endcase
    end

endmodule
