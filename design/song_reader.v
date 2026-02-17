`define IDLE          3'd0
`define LOAD_NOTE     3'd1
`define WAIT_FOR_ROM  3'd2
`define SEND_NOTE     3'd3
`define WAIT_FOR_DONE 3'd4

module song_reader(
    input clk,
    input reset,
    input play,
    input [1:0] song,
    input note_done,
    output song_done,
    output [5:0] note,
    output [5:0] duration,
    output new_note
);
    wire [2:0] state;
    reg [2:0] next_state;
    
    wire [4:0] note_counter;
    reg [4:0] next_note_counter;
    
    wire [6:0] rom_address;
    wire [11:0] rom_data;
    
    wire [5:0] curr_note;
    reg [5:0] next_note;
    
    wire [5:0] curr_duration;
    reg [5:0] next_duration;
    
    dffr #(3) state_reg (
        .clk(clk),
        .r(reset),
        .d(next_state),
        .q(state)
    );
    
    dffr #(5) counter_reg (
        .clk(clk),
        .r(reset),
        .d(next_note_counter),
        .q(note_counter)
    );
    
    dffr #(6) note_reg (
        .clk(clk),
        .r(reset),
        .d(next_note),
        .q(curr_note)
    );
    
    dffr #(6) duration_reg (
        .clk(clk),
        .r(reset),
        .d(next_duration),
        .q(curr_duration)
    );

    assign rom_address = { song, note_counter };
    
    song_rom rom (
        .clk(clk),
        .addr(rom_address),
        .dout(rom_data)
    );
    
    wire [5:0] rom_note = rom_data[11:6];
    wire [5:0] rom_duration = rom_data[5:0];
    
    wire is_song_done = (note_counter == 5'd31) || (rom_duration == 6'd0);
    
    assign note = curr_note;
    assign duration = curr_duration;
    assign new_note = (state == `SEND_NOTE);
    assign song_done = (state == `WAIT_FOR_DONE) && note_done && is_song_done;
    
    
    always @(*) begin
        next_state = state;
        
        case (state)
            `IDLE: begin
                if (play && !reset)
                    next_state = `LOAD_NOTE;
                else
                    next_state = `IDLE;
            end
            
            `LOAD_NOTE: begin
                next_state = `WAIT_FOR_ROM;
            end
            
            `WAIT_FOR_ROM: begin
                next_state = `SEND_NOTE;
            end
            
            `SEND_NOTE: begin
                next_state = `WAIT_FOR_DONE;
            end
            
            `WAIT_FOR_DONE: begin
                if (note_done) begin
                    if (is_song_done)
                        next_state = `IDLE;
                    else
                        next_state = `LOAD_NOTE;
                end else begin
                    next_state = `WAIT_FOR_DONE;
                end
            end
            
            default: begin
                next_state = `IDLE;
            end
        endcase
    end
    
    always @(*) begin
        next_note_counter = note_counter;
        
        case (state)
            `IDLE: begin
                next_note_counter = 5'd0;
            end
            
            `WAIT_FOR_DONE: begin
                if (note_done && !is_song_done) begin
                    next_note_counter = note_counter + 5'd1;
                end
            end
            
            default: begin
                next_note_counter = note_counter;
            end
        endcase
    end
    
    always @(*) begin
        next_note = curr_note;
        next_duration = curr_duration;
        
        case (state)
            `WAIT_FOR_ROM: begin
                next_note = rom_note;
                next_duration = rom_duration;
            end
            
            default: begin
                next_note = curr_note;
                next_duration = curr_duration;
            end
        endcase
    end

endmodule

