module shuffle(
    input clk,
    input rst,                 // active low
    input start,               // shuffle while this is 1
    output reg [239:0] deck    // card i is deck[i*6 +: 6]
);

wire [5:0] randNum;            // 1..39 when valid
wire valid;
reg  [5:0] pos;                // steps through 0..39

always @(posedge clk or negedge rst)
begin
    if (!rst) begin
        pos  <= 6'd0;
        // unshuffled deck, card 39 listed first, card 0 last
        deck <= {6'd30, 6'd30, 6'd30, 6'd30, 6'd20, 6'd20, 6'd20, 6'd20,
                6'd10, 6'd10, 6'd10, 6'd10, 6'd39, 6'd38, 6'd37, 6'd36,
                6'd35, 6'd34, 6'd33, 6'd32, 6'd31, 6'd29, 6'd28, 6'd27,
                6'd26, 6'd25, 6'd24, 6'd23, 6'd22, 6'd21, 6'd19, 6'd18,
                6'd17, 6'd16, 6'd15, 6'd14, 6'd13, 6'd12, 6'd11, 6'd42};
    end
    else if (start && valid) begin
        // swap the card at pos with a random card
        deck[pos*6 +: 6]     <= deck[randNum*6 +: 6];
        deck[randNum*6 +: 6] <= deck[pos*6 +: 6];
        pos <= (pos == 6'd39) ? 6'd0 : pos + 6'd1;
    end
end

lfsr makeRand(
    clk,
    rst,
    randNum,
    valid
);

endmodule
