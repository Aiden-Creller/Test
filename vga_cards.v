// vga_cards.v - draws the Shenzhen Solitaire board (plain Verilog)
// Instantiate board_draw inside ECE_287_Project.
//
// Card numbers: 0 none, 41 face down, 42 rose,
//   10-19 green, 20-29 red, 30-39 black (x0 = face card, x1..x9 = 1..9)

module board_draw #(
    // 0: the first card of a column/stack is nearest bits [5:0]
    // 1: the first card is nearest bits [89:84]
    parameter FIRST_AT_MSB = 0
) (
    input             clk,          // 50 MHz
    input      [5:0]  hold0, hold1, hold2,
    input      [5:0]  roseSlot,
    input      [89:0] greenStack, redStack, blackStack,
    input      [89:0] col0, col1, col2, col3, col4, col5, col6, col7,
    input      [2:0]  cur_col,
    input      [3:0]  cur_row,
    input             holding,
    output reg [7:0]  VGA_R, VGA_G, VGA_B,
    output reg        VGA_HS, VGA_VS, VGA_BLANK_N,
    output            VGA_CLK, VGA_SYNC_N
);
    localparam LEFT   = 14;   // x of the first column
    localparam PITCH  = 38;   // column to column
    localparam SPOT_Y = 4;    // y of the top row
    localparam TOP_Y  = 56;   // y of the bottom stacks
    localparam STEP   = 10;   // visible strip of a covered card

    // ---- scanner: read one card per clock, skipping empty slots ----
    reg [5:0]  board [0:127];       // [column*16 + position]
    reg [3:0]  len   [0:7];         // cards in each column
    reg [5:0]  green_top, red_top, black_top;

    reg [3:0]  src  = 0;            // 0-7 columns, 8-10 suit stacks
    reg [3:0]  step = 0;            // 0 = load, 1..15 = cards
    reg [3:0]  count;
    reg [5:0]  last;
    reg [89:0] shifter;
    reg [89:0] source;

    always @* begin
        case (src)
            4'd0:    source = col0;
            4'd1:    source = col1;
            4'd2:    source = col2;
            4'd3:    source = col3;
            4'd4:    source = col4;
            4'd5:    source = col5;
            4'd6:    source = col6;
            4'd7:    source = col7;
            4'd8:    source = greenStack;
            4'd9:    source = redStack;
            default: source = blackStack;
        endcase
    end

    wire [5:0] next_card = FIRST_AT_MSB ? shifter[89:84] : shifter[5:0];
    wire       occupied  = (next_card != 0);
    wire [3:0] new_count = count + (occupied ? 4'd1 : 4'd0);
    wire [5:0] new_last  = occupied ? next_card : last;

    always @(posedge clk) begin
        if (step == 0) begin
            shifter <= source;
            count   <= 0;
            last    <= 0;
            step    <= 1;
        end else begin
            if (occupied && src < 8)
                board[{src[2:0], count}] <= next_card;
            count   <= new_count;
            last    <= new_last;
            shifter <= FIRST_AT_MSB ? shifter << 6 : shifter >> 6;
            step    <= step + 4'd1;          // 15 wraps back to 0

            if (step == 15) begin
                if (src < 8)       len[src[2:0]] <= new_count;
                else if (src == 8) green_top     <= new_last;
                else if (src == 9) red_top       <= new_last;
                else               black_top     <= new_last;
                src <= (src == 10) ? 4'd0 : src + 4'd1;
            end
        end
    end

    // ---- VGA timing, 320x240 canvas shown at 2x ----
    reg tick = 0;
    reg [9:0] h = 0, v = 0;

    always @(posedge clk) begin
        tick <= ~tick;
        if (tick) begin
            if (h == 799) begin
                h <= 0;
                v <= (v == 524) ? 10'd0 : v + 10'd1;
            end else
                h <= h + 10'd1;
        end
    end

    assign VGA_CLK    = tick;
    assign VGA_SYNC_N = 1'b0;

    wire [9:0] x = h >> 1;
    wire [9:0] y = v >> 1;

    // ---- stage A: which column is this pixel in? ----
    reg       in_col;
    reg [2:0] col;
    reg [9:0] cx;
    integer i;

    always @* begin
        in_col = 0; col = 0; cx = 0;
        for (i = 0; i < 8; i = i + 1)
            if (x >= LEFT + i * PITCH && x < LEFT + i * PITCH + 32) begin
                in_col = 1;
                col    = i;
                cx     = x - (LEFT + i * PITCH);
            end
    end

    reg       in_col_a, vis_a, hs_a, vs_a;
    reg [2:0] col_a;
    reg [4:0] cx_a;
    reg [9:0] x_a, y_a;

    always @(posedge clk) if (tick) begin
        in_col_a <= in_col;
        col_a    <= col;
        cx_a     <= cx[4:0];
        x_a      <= x;
        y_a      <= y;
        vis_a    <= (h < 640) && (v < 480);
        hs_a     <= ~((h >= 656) && (h < 752));
        vs_a     <= ~((v >= 490) && (v < 492));
    end

    // ---- stage B: which card is on top here? ----
    reg  [5:0] card;
    reg  [9:0] cy;
    wire [9:0] dy = y_a - TOP_Y;
    integer j;

    always @* begin
        card = 0;
        cy   = 0;
        if (in_col_a) begin
            if (y_a >= TOP_Y) begin
                for (j = 0; j < 15; j = j + 1)   // later cards cover earlier
                    if (j < len[col_a] &&
                        dy >= j * STEP && dy < j * STEP + 48) begin
                        card = board[col_a * 16 + j];
                        cy   = dy - j * STEP;
                    end
            end else if (y_a >= SPOT_Y && y_a < SPOT_Y + 48) begin
                cy = y_a - SPOT_Y;
                case (col_a)
                    3'd0: card = hold0;
                    3'd1: card = hold1;
                    3'd2: card = hold2;
                    3'd4: card = roseSlot;
                    3'd5: card = green_top;
                    3'd6: card = red_top;
                    3'd7: card = black_top;
                    default: card = 0;           // column 3 = buttons
                endcase
            end
        end
    end

    // card number -> renderer's suit (0 red, 1 green, 2 black, 3 rose)
    wire [1:0] suit = (card == 42) ? 2'd3 :
                      (card >= 30) ? 2'd2 :
                      (card >= 20) ? 2'd0 : 2'd1;
    wire [5:0] ones = (card >= 30) ? card - 6'd30 :
                      (card >= 20) ? card - 6'd20 : card - 6'd10;
    wire [3:0] rank = (ones == 0) ? 4'd9 : ones[3:0] - 4'd1;
    wire valid = (card >= 10 && card <= 39) || card == 41 || card == 42;

    reg       here_b, back_b, vis_b, hs_b, vs_b;
    reg [1:0] suit_b;
    reg [3:0] rank_b;
    reg [4:0] cx_b;
    reg [5:0] cy_b;
    reg [9:0] x_b, y_b;

    always @(posedge clk) if (tick) begin
        here_b <= valid;
        back_b <= (card == 41);
        suit_b <= suit;
        rank_b <= rank;
        cx_b   <= cx_a;
        cy_b   <= cy[5:0];
        x_b    <= x_a;
        y_b    <= y_a;
        vis_b  <= vis_a;
        hs_b   <= hs_a;
        vs_b   <= vs_a;
    end

    // ---- stage C: read the art ----
    wire [16:0] bg_addr = y_b * 17'd320 + x_b;
    wire [23:0] bg_color, face_color;

    image_rom #(.FILE("background.mif"), .AW(17), .WORDS(76800))
        u_bg (.clk(clk), .addr(bg_addr), .q(bg_color));

    card_renderer renderer (
        .clk(clk), .cx(cx_b), .cy(cy_b),
        .suit(suit_b), .rank(rank_b), .color(face_color)
    );

    // face-down card is drawn with logic, no MIF needed
    wire edge_px = (cx_b == 0) || (cx_b == 31) || (cy_b == 0) || (cy_b == 47);
    wire inset   = (cx_b >= 3) && (cx_b <= 28) && (cy_b >= 3) && (cy_b <= 44);
    wire [23:0] back_color = edge_px ? 24'h5A5A5A :
                             !inset  ? 24'hFFFFFF :
                             (cx_b[2] ^ cy_b[2]) ? 24'h14873C : 24'h0C5A32;

    // ---- mouse pointer, 7x9, between the rank and suit icons ----
    wire [9:0] ptr_x = LEFT + cur_col * PITCH + 13;
    wire [9:0] ptr_y = (cur_row == 0) ? SPOT_Y + 1
                                      : TOP_Y + (cur_row - 1) * STEP + 1;
    wire [9:0] px = x_b - ptr_x;
    wire [9:0] py = y_b - ptr_y;

    reg [6:0] line_bits, fill_bits;      // leftmost pixel = bit 6
    always @* begin
        case (py[3:0])
            4'd0: begin line_bits = 7'b1000000; fill_bits = 7'b0000000; end
            4'd1: begin line_bits = 7'b1100000; fill_bits = 7'b0000000; end
            4'd2: begin line_bits = 7'b1010000; fill_bits = 7'b0100000; end
            4'd3: begin line_bits = 7'b1001000; fill_bits = 7'b0110000; end
            4'd4: begin line_bits = 7'b1000100; fill_bits = 7'b0111000; end
            4'd5: begin line_bits = 7'b1000010; fill_bits = 7'b0111100; end
            4'd6: begin line_bits = 7'b1001111; fill_bits = 7'b0110000; end
            4'd7: begin line_bits = 7'b1011000; fill_bits = 7'b0100000; end
            4'd8: begin line_bits = 7'b1100000; fill_bits = 7'b0000000; end
            default: begin line_bits = 0; fill_bits = 0; end
        endcase
    end
    wire in_ptr   = (px < 7) && (py < 9);
    wire ptr_line = in_ptr && line_bits[3'd6 - px[2:0]];
    wire ptr_fill = in_ptr && fill_bits[3'd6 - px[2:0]];
    wire [23:0] fill_color = holding ? 24'hFFD000 : 24'hFFFFFF;

    always @(posedge clk) if (tick) begin
        {VGA_R, VGA_G, VGA_B} <= !vis_b ? 24'h000000 :
                                 ptr_line ? 24'h000000 :
                                 ptr_fill ? fill_color :
                                 !here_b ? bg_color :
                                 back_b ? back_color : face_color;
        VGA_BLANK_N <= vis_b;
        VGA_HS      <= hs_b;
        VGA_VS      <= vs_b;
    end
endmodule

// Color of pixel (cx, cy) inside a 32x48 card.
// Inputs must hold steady for 2 clk cycles (one VGA pixel).
module card_renderer (
    input             clk,
    input      [4:0]  cx,      // 0..31
    input      [5:0]  cy,      // 0..47
    input      [1:0]  suit,
    input      [3:0]  rank,
    output reg [23:0] color
);
    // where each piece sits (no two overlap)
    wire rank_tl = (cx >= 2)  && (cx < 7)  && (cy >= 2)  && (cy < 9);
    wire rank_br = (cx >= 25) && (cx < 30) && (cy >= 39) && (cy < 46);
    wire suit_tr = (cx >= 23) && (cx < 30) && (cy >= 2)  && (cy < 9);
    wire suit_bl = (cx >= 2)  && (cx < 9)  && (cy >= 39) && (cy < 46);
    wire big     = (cx >= 9)  && (cx < 23) && (cy >= 17) && (cy < 31);
    wire dragon  = (cx >= 8)  && (cx < 24) && (cy >= 16) && (cy < 32);
    wire is_dragon = (rank == 9);

    // position inside each piece (bottom copies are rotated 180)
    wire [5:0] r_col = rank_br ? 6'd29 - cx : cx - 6'd2;
    wire [5:0] r_row = rank_br ? 6'd45 - cy : cy - 6'd2;
    wire [5:0] big_col = cx - 6'd9;
    wire [5:0] big_row = cy - 6'd17;
    wire [5:0] s_col = suit_tr ? cx - 6'd23 :
                       suit_bl ? 6'd8 - cx : big_col >> 1;   // 2x center
    wire [5:0] s_row = suit_tr ? cy - 6'd2 :
                       suit_bl ? 6'd45 - cy : big_row >> 1;
    wire [5:0] d_col = cx - 6'd8;
    wire [5:0] d_row = cy - 6'd16;

    wire [10:0] card_addr   = {cy, cx};
    wire [8:0]  rank_addr   = (rank * 9'd7 + r_row) * 9'd5 + r_col;
    wire [7:0]  suit_addr   = (suit * 8'd7 + s_row) * 8'd7 + s_col;
    wire [7:0]  dragon_addr = {d_row[3:0], d_col[3:0]};

    wire [23:0] blank_q, flower_q, rank_q, suit_q, dragon_q;

    image_rom #(.FILE("card_blank.mif"), .AW(11), .WORDS(1536))
        u_blank (.clk(clk), .addr(card_addr), .q(blank_q));
    image_rom #(.FILE("flower.mif"), .AW(11), .WORDS(1536))
        u_flower (.clk(clk), .addr(card_addr), .q(flower_q));
    image_rom #(.FILE("ranks.mif"), .AW(9), .WORDS(350))
        u_rank (.clk(clk), .addr(rank_addr), .q(rank_q));
    image_rom #(.FILE("suits.mif"), .AW(8), .WORDS(147))
        u_suit (.clk(clk), .addr(suit_addr), .q(suit_q));
    image_rom #(.FILE("dragon.mif"), .AW(8), .WORDS(256))
        u_dragon (.clk(clk), .addr(dragon_addr), .q(dragon_q));

    // ranks and dragon are stored black, then recolored
    wire [23:0] ink = (suit == 0) ? 24'hC81E28 :
                      (suit == 1) ? 24'h14873C : 24'h191919;

    always @* begin
        color = blank_q;
        if (suit == 3)
            color = flower_q;
        else if (rank_tl || rank_br) begin
            if (rank_q[23:16] < 8'd128) color = ink;
        end else if (suit_tr || suit_bl)
            color = suit_q;
        else if (is_dragon) begin
            if (dragon && dragon_q[23:16] < 8'd128) color = ink;
        end else if (big)
            color = suit_q;
    end
endmodule

module image_rom #(
    parameter FILE  = "image.mif",
    parameter AW    = 12,
    parameter WORDS = 2240
) (
    input           clk,
    input  [AW-1:0] addr,
    output [23:0]   q
);
    altsyncram #(
        .operation_mode("ROM"),
        .width_a(24),
        .widthad_a(AW),
        .numwords_a(WORDS),
        .init_file(FILE),
        .outdata_reg_a("UNREGISTERED")
    ) rom (
        .clock0(clk),
        .address_a(addr),
        .q_a(q)
    );
endmodule
