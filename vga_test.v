// vga_test.v - minimal VGA bring-up test (no game logic, no ROMs).
// Same port names as ECE_287_Project, so your existing pin assignments apply.
// Shows 8 vertical color bars. Use it as the TEMPORARY top-level entity:
//   Assignments > Settings > General > Top-level entity = vga_test
module vga_test(
    input clk,                                   // CLOCK_50
    output reg [7:0] VGA_R, VGA_G, VGA_B,
    output reg VGA_HS, VGA_VS, VGA_BLANK_N,
    output VGA_CLK, VGA_SYNC_N
);
    reg tick = 0;                                // 25 MHz pixel clock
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

    wire visible = (h < 640) && (v < 480);
    wire [2:0] bar = h[9:7] ;                    // 8 bars, 80 px wide (approx.)

    always @(posedge clk) if (tick) begin
        VGA_HS      <= ~((h >= 656) && (h < 752));
        VGA_VS      <= ~((v >= 490) && (v < 492));
        VGA_BLANK_N <= visible;
        {VGA_R, VGA_G, VGA_B} <= !visible ? 24'h000000 :
            {{8{bar[0]}}, {8{bar[1]}}, {8{bar[2]}}};
    end
endmodule
