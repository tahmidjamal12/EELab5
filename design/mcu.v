`define PAUSED  1'b0
`define PLAYING 1'b1

module mcu(
    input clk,
    input reset,
    input play_button,
    input next_button,
    output play,
    output reset_player,
    output [1:0] song,
    input song_done
);

    wire state;
    reg next_state;

    dffr #(1) state_reg(
        .clk(clk),
        .r(reset),
        .d(next_state),
        .q(state)
    );

    always @(*) begin
        case (state)
            `PAUSED: begin
                if (play_button)
                    next_state = `PLAYING;
                else
                    next_state = `PAUSED;
            end

            `PLAYING: begin
                if (play_button || song_done)
                    next_state = `PAUSED;
                else
                    next_state = `PLAYING;
            end

            default: next_state = `PAUSED;
        endcase
    end

    wire [1:0] next_song;
    wire song_increment;

    assign song_increment = next_button || (song_done && state == `PLAYING);
    assign next_song = song + 2'b01;

    dffre #(2) song_reg(
        .clk(clk),
        .r(reset),
        .en(song_increment),
        .d(next_song),
        .q(song)
    );

    assign play = (state == `PLAYING);
    assign reset_player = next_button || (song_done && state == `PLAYING);

endmodule