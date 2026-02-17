`define NP_IDLE           3'd0
`define NP_LOAD           3'd1
`define NP_WAIT_FREQ      3'd2
`define NP_PLAYING        3'd3
`define NP_DONE           3'd4

module note_player(
    input clk,
    input reset,
    input play_enable, 
    input [5:0] note_to_load, 
    input [5:0] duration_to_load, 
    input load_new_note, 
    output done_with_note, 
    input beat, 
    input generate_next_sample, 
    output [15:0] sample_out, 
    output new_sample_ready  
);
    

    wire [2:0] state;
    reg [2:0] next_state;
    wire [5:0] current_note;
    reg [5:0] next_note;
    wire [5:0] duration_counter;
    reg [5:0] next_duration_counter;
    

    dffr #(3) state_reg (
        .clk(clk),
        .r(reset),
        .d(next_state),
        .q(state)
    );
    

    dffr #(6) note_reg (
        .clk(clk),
        .r(reset),
        .d(next_note),
        .q(current_note)
    );
    

    dffr #(6) duration_reg (
        .clk(clk),
        .r(reset),
        .d(next_duration_counter),
        .q(duration_counter)
    );
    

    wire [19:0] step_size;
    frequency_rom freq_rom (
        .clk(clk),
        .addr(current_note),
        .dout(step_size)
    );
    

    wire active_generate_next;
    assign active_generate_next = generate_next_sample && play_enable && (state == `NP_PLAYING);
    
    sine_reader sine_reader (
        .clk(clk),
        .reset(reset),
        .step_size(step_size),
        .generate_next(active_generate_next),
        .sample_ready(new_sample_ready),
        .sample(sample_out)
    );
    

    assign done_with_note = (state == `NP_DONE);
    

    always @(*) begin
        next_state = state;
        
        case (state)
            `NP_IDLE: begin
                if (load_new_note)
                    next_state = `NP_LOAD;
                else
                    next_state = `NP_IDLE;
            end
            
            `NP_LOAD: begin
                next_state = `NP_WAIT_FREQ;
            end
            
            `NP_WAIT_FREQ: begin
                next_state = `NP_PLAYING;
            end
            
            `NP_PLAYING: begin
                if (duration_counter == 6'd0)
                    next_state = `NP_DONE;
                else if (load_new_note)
                    next_state = `NP_LOAD;
                else
                    next_state = `NP_PLAYING;
            end
            
            `NP_DONE: begin
                if (load_new_note)
                    next_state = `NP_LOAD;
                else
                    next_state = `NP_IDLE;
            end
            
            default: begin
                next_state = `NP_IDLE;
            end
        endcase
    end
    

    always @(*) begin
        next_note = current_note;
        
        case (state)
            `NP_LOAD: begin
                next_note = note_to_load;
            end
            
            default: begin
                next_note = current_note;
            end
        endcase
    end
    

    always @(*) begin
        next_duration_counter = duration_counter;
        
        case (state)
            `NP_LOAD: begin
                next_duration_counter = duration_to_load;
            end
            
            `NP_PLAYING: begin
                if (play_enable && beat && duration_counter > 6'd0) begin
                    next_duration_counter = duration_counter - 6'd1;
                end else begin
                    next_duration_counter = duration_counter;
                end
            end
            
            default: begin
                next_duration_counter = duration_counter;
            end
        endcase
    end

endmodule