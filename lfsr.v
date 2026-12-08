module lfsr (
    input  wire       clk,      // Clock input
    input  wire       rst_n,    // Asynchronous active-low reset
    output reg  [5:0] out_val,  // Bounded output value (1 to 39)
    output reg        valid     // High when out_val is between 1 and 39
);

    reg [5:0] lfsr_q;
    wire feedback = lfsr_q[5] ^ lfsr_q[4]; // Maximal taps for 6-bit (X⁶ + X⁵ + 1)

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            lfsr_q  <= 6'b000001; // Seed with a non-zero value
            out_val <= 6'b000001;
            valid   <= 1'b0;
        end else begin
            // 1. Advance the internal LFSR every single clock cycle
            lfsr_q <= {lfsr_q[4:0], feedback};

            // 2. Peek at the NEXT LFSR state to check if it's within bounds
            // This prevents a 1-cycle latency gap when updating out_val
            if ({lfsr_q[4:0], feedback} >= 6'd1 && {lfsr_q[4:0], feedback} <= 6'd39) begin
                out_val <= {lfsr_q[4:0], feedback};
                valid   <= 1'b1;
            end else begin
                // Keep the last valid value on the output, but mark it invalid
                valid   <= 1'b0; 
            end
        end
    end

endmodule