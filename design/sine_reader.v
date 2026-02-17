`define STATE_IDLE    1'b0
`define STATE_WAITING 1'b1

module sine_reader(
    input clk,
    input reset,
    input [19:0] step_size,
    input generate_next,

    output sample_ready,
    output wire [15:0] sample
);

    wire [15:0] sine_rom_out;
    wire [9:0] sine_rom_addr;
    
    sine_rom srom(
        .clk(clk), 
        .addr(sine_rom_addr), 
        .dout(sine_rom_out)
    );
    wire [21:0] current_address;
    reg [21:0] next_address;
    
    wire [1:0] quadrant;
    wire [9:0] raw_address;
    
    assign quadrant = current_address[21:20];
    assign raw_address = current_address[19:10];
    
    wire state;
    reg next_state;
    
    dffr #(1) state_reg(
        .clk(clk), 
        .r(reset), 
        .d(next_state), 
        .q(state)
    );
    
    dffr #(22) address_reg(
        .clk(clk), 
        .r(reset), 
        .d(next_address), 
        .q(current_address)
    );
    
    assign sine_rom_addr = (quadrant[0]) ? (10'd1023 - raw_address) : raw_address;
    assign sample = (quadrant[1]) ? (16'd0 - sine_rom_out) : sine_rom_out;
    
    assign sample_ready = (state == `STATE_WAITING);
    
    always @(*) begin
        case (state)
            `STATE_IDLE: begin
                if (generate_next)
                    next_state = `STATE_WAITING;
                else
                    next_state = `STATE_IDLE;
            end
            
            `STATE_WAITING: begin
                next_state = `STATE_IDLE;
            end
            
            default: next_state = `STATE_IDLE;
        endcase
    end
    
    always @(*) begin
        if (generate_next && state == `STATE_IDLE) begin
            next_address = current_address + {2'b00, step_size};
        end else begin
            next_address = current_address;
        end
    end

endmodule