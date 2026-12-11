// Debounces SW9 (shuffle) and SW2-SW4 (collect face cards)
module game_switches #(
    parameter DEBOUNCE_BITS = 19       // about 10 ms at 50 MHz
) (
    input        clk, rst,
    input        sw_shuffle,           // SW9
    input  [2:0] sw_face,              // {black, red, green} = SW4..SW2
    output       shuffling,            // 1 while SW9 is on
    output       deal_now,             // pulse when SW9 turns off
    output [2:0] collect               // pulse when a face switch turns on
);
    reg [3:0] meta, sync, now, before;
    reg [DEBOUNCE_BITS-1:0] timer;

    always @(posedge clk or negedge rst) begin
        if (!rst) begin
            meta <= 0; sync <= 0; now <= 0; before <= 0; timer <= 0;
        end else begin
            meta  <= {sw_shuffle, sw_face};
            sync  <= meta;
            timer <= timer + 1'b1;
            if (&timer) now <= sync;
            before <= now;
        end
    end

    assign shuffling = now[3];
    assign deal_now  = before[3] & ~now[3];
    assign collect   = now[2:0] & ~before[2:0];
endmodule
