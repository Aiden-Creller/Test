module ECE_287_Project(
    input rst, input clk,
    input [3:1] KEY,
    input [9:0] SW,
    output [7:0] VGA_R, VGA_G, VGA_B,
    output VGA_HS, VGA_VS, VGA_BLANK_N, VGA_CLK, VGA_SYNC_N
);

wire [239:0] deck;

// Shuffle, deal and face card collection
wire shuffling, deal_now;
wire [2:0] collect;                      // {black, red, green}
wire [89:0] deal_col0, deal_col1, deal_col2, deal_col3;
wire [89:0] deal_col4, deal_col5, deal_col6, deal_col7;
wire [89:0] face_col0, face_col1, face_col2, face_col3;
wire [89:0] face_col4, face_col5, face_col6, face_col7;
wire [5:0] face_hold0, face_hold1, face_hold2;
reg greenReady, redReady, blackReady;    // registered completeFace results
reg [10:0] greenWhere, redWhere, blackWhere;

// Hold slots
reg [5:0] hold0;
reg [5:0] hold1;
reg [5:0] hold2;

// Face card locations
wire [10:0] greenLocations;
wire [10:0] redLocations;
wire [10:0] blackLocations;

// Suit stacks
reg [89:0] greenStack;
reg [89:0] redStack;
reg [89:0] blackStack;

// Rose slot
reg [5:0] roseSlot;

wire greenInd; // Shows if green face cards can be stacked
wire redInd; // Shows if red face cards can be stacked
wire blackInd; // Shows if black face cards can be stacked

// Columns
reg [89:0] col0;
reg [89:0] col1;
reg [89:0] col2;
reg [89:0] col3;
reg [89:0] col4;
reg [89:0] col5;
reg [89:0] col6;
reg [89:0] col7;

// Cursor and moves
wire [2:0] cur_col;
wire [3:0] cur_row;
wire holding, move_en;
wire [5:0] new_hold0, new_hold1, new_hold2, new_rose;
wire [89:0] new_green, new_red, new_black;
wire [89:0] new_col0, new_col1, new_col2, new_col3;
wire [89:0] new_col4, new_col5, new_col6, new_col7;


// Registering these keeps the logic paths short
always @(posedge clk)
begin
    greenReady <= greenInd;  greenWhere <= greenLocations;
    redReady   <= redInd;    redWhere   <= redLocations;
    blackReady <= blackInd;  blackWhere <= blackLocations;
end

wire do_collect = (collect[0] && greenReady) ||
                  (collect[1] && redReady) ||
                  (collect[2] && blackReady);


// Board registers
always @(posedge clk or negedge rst)
begin
    if (!rst)
    begin
        hold0 <= 6'd0;  hold1 <= 6'd0;  hold2 <= 6'd0;  roseSlot <= 6'd0;
        greenStack <= 90'd0;  redStack <= 90'd0;  blackStack <= 90'd0;
        col0 <= 90'd0;
        col1 <= 90'd0;
        col2 <= 90'd0;
        col3 <= 90'd0;
        col4 <= 90'd0;
        col5 <= 90'd0;
        col6 <= 90'd0;
        col7 <= 90'd0;
    end
    else if (shuffling)     // SW9 on: clear the table
    begin
        hold0 <= 6'd0;  hold1 <= 6'd0;  hold2 <= 6'd0;  roseSlot <= 6'd0;
        greenStack <= 90'd0;  redStack <= 90'd0;  blackStack <= 90'd0;
        col0 <= 90'd0;
        col1 <= 90'd0;
        col2 <= 90'd0;
        col3 <= 90'd0;
        col4 <= 90'd0;
        col5 <= 90'd0;
        col6 <= 90'd0;
        col7 <= 90'd0;
    end
    else if (deal_now)      // SW9 off: deal the shuffled deck
    begin
        col0 <= deal_col0;
        col1 <= deal_col1;
        col2 <= deal_col2;
        col3 <= deal_col3;
        col4 <= deal_col4;
        col5 <= deal_col5;
        col6 <= deal_col6;
        col7 <= deal_col7;
    end
    else if (do_collect)
    begin
        hold0 <= face_hold0;  hold1 <= face_hold1;  hold2 <= face_hold2;
        col0 <= face_col0;
        col1 <= face_col1;
        col2 <= face_col2;
        col3 <= face_col3;
        col4 <= face_col4;
        col5 <= face_col5;
        col6 <= face_col6;
        col7 <= face_col7;
    end
    else if (move_en)
    begin
        hold0      <= new_hold0;
        hold1      <= new_hold1;
        hold2      <= new_hold2;
        roseSlot   <= new_rose;
        greenStack <= new_green;
        redStack   <= new_red;
        blackStack <= new_black;
        col0       <= new_col0;
        col1       <= new_col1;
        col2       <= new_col2;
        col3       <= new_col3;
        col4       <= new_col4;
        col5       <= new_col5;
        col6       <= new_col6;
        col7       <= new_col7;
    end
end


game_switches switches(
    .clk(clk), .rst(rst),
    .sw_shuffle(SW[9]), .sw_face(SW[4:2]),
    .shuffling(shuffling), .deal_now(deal_now), .collect(collect)
);

shuffle getDeck(.clk(clk), .rst(rst), .start(shuffling), .deck(deck));

deal dealCards(
    .deck(deck),
    .col0(deal_col0), .col1(deal_col1), .col2(deal_col2), .col3(deal_col3),
    .col4(deal_col4), .col5(deal_col5), .col6(deal_col6), .col7(deal_col7)
);

removeFaces takeFaces(
    .greenActivate(collect[0]), .redActivate(collect[1]),
    .blackActivate(collect[2]),
    .greenInd(greenReady), .redInd(redReady), .blackInd(blackReady),
    .greenLocations(greenWhere), .redLocations(redWhere),
    .blackLocations(blackWhere),
    .col0(col0), .col1(col1), .col2(col2), .col3(col3),
    .col4(col4), .col5(col5), .col6(col6), .col7(col7),
    .hold0(hold0), .hold1(hold1), .hold2(hold2),
    .nextCol0(face_col0), .nextCol1(face_col1), .nextCol2(face_col2),
    .nextCol3(face_col3), .nextCol4(face_col4), .nextCol5(face_col5),
    .nextCol6(face_col6), .nextCol7(face_col7),
    .nextHold0(face_hold0), .nextHold1(face_hold1), .nextHold2(face_hold2)
);

completeFace checkFaceCards(
    col0, col1, col2, col3,
    col4, col5, col6, col7,

    hold0, hold1, hold2,

    greenInd,
    redInd,
    blackInd,

    greenLocations,
    redLocations,
    blackLocations
);

user_input controls(
    .clk(clk), .rst(rst), .KEY(KEY), .sw(SW[0]),
    .hold0(hold0), .hold1(hold1), .hold2(hold2), .roseSlot(roseSlot),
    .greenStack(greenStack), .redStack(redStack), .blackStack(blackStack),
    .col0(col0), .col1(col1), .col2(col2), .col3(col3),
    .col4(col4), .col5(col5), .col6(col6), .col7(col7),
    .cur_col(cur_col), .cur_row(cur_row), .holding(holding),
    .move_en(move_en),
    .new_hold0(new_hold0), .new_hold1(new_hold1), .new_hold2(new_hold2),
    .new_rose(new_rose),
    .new_green(new_green), .new_red(new_red), .new_black(new_black),
    .new_col0(new_col0), .new_col1(new_col1), .new_col2(new_col2),
    .new_col3(new_col3), .new_col4(new_col4), .new_col5(new_col5),
    .new_col6(new_col6), .new_col7(new_col7)
);

board_draw drawBoard(
    .clk(clk),
    .hold0(hold0), .hold1(hold1), .hold2(hold2), .roseSlot(roseSlot),
    .greenStack(greenStack), .redStack(redStack), .blackStack(blackStack),
    .col0(col0), .col1(col1), .col2(col2), .col3(col3),
    .col4(col4), .col5(col5), .col6(col6), .col7(col7),
    .cur_col(cur_col), .cur_row(cur_row), .holding(holding),
    .VGA_R(VGA_R), .VGA_G(VGA_G), .VGA_B(VGA_B),
    .VGA_HS(VGA_HS), .VGA_VS(VGA_VS), .VGA_BLANK_N(VGA_BLANK_N),
    .VGA_CLK(VGA_CLK), .VGA_SYNC_N(VGA_SYNC_N)
);

endmodule
