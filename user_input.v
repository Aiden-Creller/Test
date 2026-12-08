// user_input.v - cursor movement, pick up / put down, move validation
// KEY1 = right, KEY2 = down, KEY3 = up (active low). SW0 = hold card(s).
// Columns and stacks are 90 bits: first card in [5:0], no gaps.
// Card numbers: 0 none, 41 face down, 42 rose,
//   10-19 green, 20-29 red, 30-39 black (x0 = face card)

module user_input #(
    parameter STACK_UP      = 0,   // 1: moved card is one BIGGER, 0: one SMALLER
    parameter REQUIRE_RUN   = 1,   // 1: a moved pile must itself be in order
    parameter DEBOUNCE_BITS = 19   // about 10 ms at 50 MHz
) (
    input             clk, rst,    // rst is active low
    input      [3:1]  KEY,
    input             sw,
    input      [5:0]  hold0, hold1, hold2, roseSlot,
    input      [89:0] greenStack, redStack, blackStack,
    input      [89:0] col0, col1, col2, col3, col4, col5, col6, col7,

    output reg [2:0]  cur_col,     // 0..7, left to right
    output reg [3:0]  cur_row,     // 0 = top row, 1..15 = card in a column
    output reg        holding,
    output reg        move_en,     // 1 for one clock: load the new_ values
    output reg [5:0]  new_hold0, new_hold1, new_hold2, new_rose,
    output reg [89:0] new_green, new_red, new_black,
    output     [89:0] new_col0, new_col1, new_col2, new_col3,
    output     [89:0] new_col4, new_col5, new_col6, new_col7
);
    // ---------------- helper functions ----------------
    function [3:0] count_cards;
        input [89:0] s;
        integer k;
        begin
            count_cards = 0;
            for (k = 0; k < 15; k = k + 1)
                if (s[6*k +: 6] != 0) count_cards = k + 1;
        end
    endfunction

    function [6:0] offs;           // bit position of card number idx
        input [3:0] idx;
        offs = idx * 7'd6;
    endfunction

    function [1:0] suit_of;        // 1 green, 2 red, 3 black
        input [5:0] c;
        suit_of = (c >= 30) ? 2'd3 : (c >= 20) ? 2'd2 : 2'd1;
    endfunction

    function [5:0] value_of;
        input [5:0] c;
        value_of = (c >= 30) ? c - 6'd30 : (c >= 20) ? c - 6'd20 : c - 6'd10;
    endfunction

    function is_number;            // a 1..9 card
        input [5:0] c;
        is_number = (c >= 11) && (c <= 39) && (c != 20) && (c != 30);
    endfunction

    function stackable;            // may "over" be placed on "under"?
        input [5:0] under, over;
        stackable = is_number(under) && is_number(over) &&
                    (suit_of(under) != suit_of(over)) &&
                    (STACK_UP ? (value_of(over) == value_of(under) + 6'd1)
                              : (value_of(under) == value_of(over) + 6'd1));
    endfunction

    wire [89:0] cols [0:7];
    assign cols[0] = col0;  assign cols[1] = col1;
    assign cols[2] = col2;  assign cols[3] = col3;
    assign cols[4] = col4;  assign cols[5] = col5;
    assign cols[6] = col6;  assign cols[7] = col7;

    // ---------------- synchronize and debounce ----------------
    reg [3:0] meta, sync;                 // {sw, KEY3, KEY2, KEY1}
    reg [3:0] now, before;                // 1 = pressed / on
    reg [DEBOUNCE_BITS-1:0] timer;

    always @(posedge clk or negedge rst) begin
        if (!rst) begin
            meta <= 0; sync <= 0; now <= 0; before <= 0; timer <= 0;
        end else begin
            meta   <= {sw, ~KEY};
            sync   <= meta;
            timer  <= timer + 1'b1;
            if (&timer) now <= sync;
            before <= now;
        end
    end

    wire press_right = now[0] & ~before[0];
    wire press_down  = now[1] & ~before[1];
    wire press_up    = now[2] & ~before[2];
    wire pick_up     = now[3] & ~before[3];
    wire put_down    = ~now[3] & before[3];

    // ---------------- cursor ----------------
    wire [3:0] cur_len = count_cards(cols[cur_col]);
    wire [3:0] max_row = (cur_len == 0) ? 4'd1 : cur_len;
    wire [3:0] min_row = (cur_col == 3) ? 4'd1 : 4'd0;  // no top spot there
    wire [2:0] right_col = cur_col + 3'd1;              // 7 wraps to 0

    always @(posedge clk or negedge rst) begin
        if (!rst) begin
            cur_col <= 0;
            cur_row <= 0;
        end else if (press_right) begin
            cur_col <= (cur_row == 0 && right_col == 3) ? 3'd4 : right_col;
        end else if (press_down) begin
            cur_row <= (cur_row >= max_row) ? min_row : cur_row + 4'd1;
        end else if (press_up) begin
            cur_row <= (cur_row <= min_row) ? max_row : cur_row - 4'd1;
        end else if (cur_row > max_row) begin
            cur_row <= max_row;                 // shorter column
        end
    end

    // ---------------- move logic ----------------
    localparam IDLE = 3'd0, SRC = 3'd1, DST = 3'd2, CHECK = 3'd3, APPLY = 3'd4;
    reg [2:0]  state;
    reg [2:0]  sel_col, dst_col;
    reg [3:0]  sel_row, dst_row;

    reg [89:0] src_run;            // the card(s) being moved
    reg [3:0]  src_n, src_start;
    reg [89:0] dst_bits, add_bits;
    reg [3:0]  dst_len;
    reg        legal;
    reg [89:0] nc [0:7];

    assign new_col0 = nc[0];  assign new_col1 = nc[1];
    assign new_col2 = nc[2];  assign new_col3 = nc[3];
    assign new_col4 = nc[4];  assign new_col5 = nc[5];
    assign new_col6 = nc[6];  assign new_col7 = nc[7];

    // source, if it is in the top row
    reg [89:0] sel_stack;
    always @* begin
        case (sel_col)
            3'd0:    sel_stack = {84'd0, hold0};
            3'd1:    sel_stack = {84'd0, hold1};
            3'd2:    sel_stack = {84'd0, hold2};
            3'd4:    sel_stack = {84'd0, roseSlot};
            3'd5:    sel_stack = greenStack;
            3'd6:    sel_stack = redStack;
            3'd7:    sel_stack = blackStack;
            default: sel_stack = 90'd0;
        endcase
    end
    wire [3:0] top_len = count_cards(sel_stack);
    wire [3:0] top_idx = (top_len == 0) ? 4'd0 : top_len - 4'd1;
    wire [5:0] top_one = sel_stack >> offs(top_idx);
    wire [3:0] col_len = count_cards(cols[sel_col]);
    wire [3:0] start   = sel_row - 4'd1;

    // is the moved pile in order?
    reg run_ok;
    integer k;
    always @* begin
        run_ok = 1;
        for (k = 0; k < 14; k = k + 1)
            if (REQUIRE_RUN && src_run[6*(k+1) +: 6] != 0 &&
                !stackable(src_run[6*k +: 6], src_run[6*(k+1) +: 6]))
                run_ok = 0;
    end

    // destination checks
    wire [5:0] first    = src_run[5:0];
    wire [3:0] last_idx = (dst_len == 0) ? 4'd0 : dst_len - 4'd1;
    wire [5:0] dst_last = dst_bits >> offs(last_idx);
    wire       single   = (src_n == 1);
    wire       next_up  = (dst_len == 0) ? (value_of(first) == 1)
                          : (value_of(first) == value_of(dst_last) + 6'd1);
    wire       is_face  = (first == 10) || (first == 20) || (first == 30);
    // flower and suit slots (top row, columns 4-7) are permanent
    wire       locked   = (sel_row == 0) && (sel_col >= 4);
    wire       movable  = (src_n != 0) && (first != 41) && !locked &&
                          !((sel_col == dst_col) &&
                            ((sel_row == 0) == (dst_row == 0)));
    reg ok;
    always @* begin
        ok = 0;
        if (dst_row != 0) begin                       // a column
            ok = run_ok &&        // no face cards in columns
                 ({1'b0, dst_len} + {1'b0, src_n} <= 5'd15) &&
                 (dst_len == 0 || stackable(dst_last, first));
        end else begin
            case (dst_col)
                3'd0: ok = single && (hold0 == 0);
                3'd1: ok = single && (hold1 == 0);
                3'd2: ok = single && (hold2 == 0);
                3'd4: ok = single && (first == 42) && (roseSlot == 0);
                3'd5: ok = single && is_number(first) &&
                           suit_of(first) == 1 && next_up;
                3'd6: ok = single && is_number(first) &&
                           suit_of(first) == 2 && next_up;
                3'd7: ok = single && is_number(first) &&
                           suit_of(first) == 3 && next_up;
                default: ok = 0;
            endcase
        end
        if (!movable) ok = 0;
    end

    integer m;
    always @(posedge clk or negedge rst) begin
        if (!rst) begin
            state   <= IDLE;
            holding <= 0;
            move_en <= 0;
        end else begin
            move_en <= 0;

            if (pick_up) begin
                sel_col <= cur_col;
                sel_row <= cur_row;
                holding <= 1;
            end

            case (state)
                IDLE:
                    if (put_down && holding) begin
                        dst_col <= cur_col;
                        dst_row <= cur_row;
                        holding <= 0;
                        state   <= SRC;
                    end

                SRC: begin
                    if (sel_row == 0) begin
                        src_run   <= {84'd0, top_one};
                        src_n     <= (top_one != 0) ? 4'd1 : 4'd0;
                        src_start <= top_idx;
                    end else begin
                        src_run   <= cols[sel_col] >> offs(start);
                        src_n     <= (sel_row <= col_len) ? col_len - start
                                                          : 4'd0;
                        src_start <= start;
                    end
                    state <= DST;
                end

                DST: begin
                    if (dst_row != 0) begin
                        dst_bits <= cols[dst_col];
                        dst_len  <= count_cards(cols[dst_col]);
                    end else if (dst_col == 5) begin
                        dst_bits <= greenStack;
                        dst_len  <= count_cards(greenStack);
                    end else if (dst_col == 6) begin
                        dst_bits <= redStack;
                        dst_len  <= count_cards(redStack);
                    end else if (dst_col == 7) begin
                        dst_bits <= blackStack;
                        dst_len  <= count_cards(blackStack);
                    end else begin
                        dst_bits <= 0;
                        dst_len  <= 0;
                    end
                    state <= CHECK;
                end

                CHECK: begin
                    legal    <= ok;
                    add_bits <= src_run << offs(dst_len);
                    state    <= APPLY;
                end

                APPLY: begin
                    if (legal) begin
                        // start from the current board
                        new_hold0 <= hold0;  new_hold1 <= hold1;
                        new_hold2 <= hold2;  new_rose  <= roseSlot;
                        new_green <= greenStack;
                        new_red   <= redStack;
                        new_black <= blackStack;
                        for (m = 0; m < 8; m = m + 1) nc[m] <= cols[m];

                        // remove from the old place
                        if (sel_row != 0)
                            nc[sel_col] <= cols[sel_col] &
                                           ~({90{1'b1}} << offs(src_start));
                        else case (sel_col)
                            3'd0: new_hold0 <= 0;
                            3'd1: new_hold1 <= 0;
                            3'd2: new_hold2 <= 0;
                            3'd4: new_rose  <= 0;
                            3'd5: new_green <= greenStack &
                                      ~({90{1'b1}} << offs(src_start));
                            3'd6: new_red   <= redStack &
                                      ~({90{1'b1}} << offs(src_start));
                            3'd7: new_black <= blackStack &
                                      ~({90{1'b1}} << offs(src_start));
                            default: ;
                        endcase

                        // add to the new place
                        if (dst_row != 0)
                            nc[dst_col] <= cols[dst_col] | add_bits;
                        else case (dst_col)
                            3'd0: new_hold0 <= first;
                            3'd1: new_hold1 <= first;
                            3'd2: new_hold2 <= first;
                            3'd4: new_rose  <= first;
                            3'd5: new_green <= greenStack | add_bits;
                            3'd6: new_red   <= redStack   | add_bits;
                            3'd7: new_black <= blackStack | add_bits;
                            default: ;
                        endcase
                        move_en <= 1;
                    end
                    state <= IDLE;
                end

                default: state <= IDLE;
            endcase
        end
    end
endmodule
