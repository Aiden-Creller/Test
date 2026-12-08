module deal(
    input  [239:0] deck,

    output reg [89:0] col0,
    output reg [89:0] col1,
    output reg [89:0] col2,
    output reg [89:0] col3,
    output reg [89:0] col4,
    output reg [89:0] col5,
    output reg [89:0] col6,
    output reg [89:0] col7
);

integer i;

always @(*) begin

    // Initialize all columns to zero
    col0 = 90'b0;
    col1 = 90'b0;
    col2 = 90'b0;
    col3 = 90'b0;
    col4 = 90'b0;
    col5 = 90'b0;
    col6 = 90'b0;
    col7 = 90'b0;

    // Deal 5 cards to each column
	 // Each card is read as a 6 bit substring of the register.
    for (i = 0; i < 5; i = i + 1) begin
        col0[i*6 +: 6] = deck[(i+0)*6 +: 6];
        col1[i*6 +: 6] = deck[(i+5)*6 +: 6];
        col2[i*6 +: 6] = deck[(i+10)*6 +: 6];
        col3[i*6 +: 6] = deck[(i+15)*6 +: 6];
        col4[i*6 +: 6] = deck[(i+20)*6 +: 6];
        col5[i*6 +: 6] = deck[(i+25)*6 +: 6];
        col6[i*6 +: 6] = deck[(i+30)*6 +: 6];
        col7[i*6 +: 6] = deck[(i+35)*6 +: 6];
    end

end

endmodule