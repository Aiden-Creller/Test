//Disclaimer, this was programmed by AI and has not been tested.



module completeFace(
    // Columns
    input [89:0] col0,
    input [89:0] col1,
    input [89:0] col2,
    input [89:0] col3,
    input [89:0] col4,
    input [89:0] col5,
    input [89:0] col6,
    input [89:0] col7,

    // Hold slots
    input [5:0] hold0,
    input [5:0] hold1,
    input [5:0] hold2,

    // Indicators
    output reg greenInd,
    output reg redInd,
    output reg blackInd,

    // Location masks
    output reg [10:0] greenLocations,
    output reg [10:0] redLocations,
    output reg [10:0] blackLocations
);

integer i;
integer j;

integer greenCount;
integer redCount;
integer blackCount;

reg [89:0] currentColumn;

reg [5:0] highest [0:7];

always @(*) begin

    // Initialize counters
    greenCount = 0;
    redCount = 0;
    blackCount = 0;

    // Initialize indicators
    greenInd = 0;
    redInd = 0;
    blackInd = 0;

    // Initialize masks
    greenLocations = 11'b0;
    redLocations = 11'b0;
    blackLocations = 11'b0;

    currentColumn = 0;

    for (i = 0; i < 8; i = i + 1)
        highest[i] = 0;

    // Check all 8 columns
    for (i = 0; i < 8; i = i + 1) begin

        // Select current column
        case (i)
            0: currentColumn = col0;
            1: currentColumn = col1;
            2: currentColumn = col2;
            3: currentColumn = col3;
            4: currentColumn = col4;
            5: currentColumn = col5;
            6: currentColumn = col6;
            7: currentColumn = col7;
        endcase

        // Find highest non-zero card
        for (j = 0; j < 15; j = j + 1) begin
            if (currentColumn[j*6 +: 6] != 6'b0)
                highest[i] = currentColumn[j*6 +: 6];
        end

        // Check for 10
        if (highest[i] == 6'd10) begin
            greenCount = greenCount + 1;
            greenLocations[i] = 1'b1;
        end

        // Check for 20
        if (highest[i] == 6'd20) begin
            redCount = redCount + 1;
            redLocations[i] = 1'b1;
        end

        // Check for 30
        if (highest[i] == 6'd30) begin
            blackCount = blackCount + 1;
            blackLocations[i] = 1'b1;
        end

    end

    // Check hold slots for 10s
    if (hold0 == 6'd10) begin
        greenCount = greenCount + 1;   // hold slots count too
        greenLocations[8] = 1'b1;
    end

    if (hold1 == 6'd10) begin
        greenCount = greenCount + 1;   // hold slots count too
        greenLocations[9] = 1'b1;
    end

    if (hold2 == 6'd10) begin
        greenCount = greenCount + 1;   // hold slots count too
        greenLocations[10] = 1'b1;
    end

    // Check hold slots for 20s
    if (hold0 == 6'd20) begin
        redCount = redCount + 1;   // hold slots count too
        redLocations[8] = 1'b1;
    end

    if (hold1 == 6'd20) begin
        redCount = redCount + 1;   // hold slots count too
        redLocations[9] = 1'b1;
    end

    if (hold2 == 6'd20) begin
        redCount = redCount + 1;   // hold slots count too
        redLocations[10] = 1'b1;
    end

    // Check hold slots for 30s
    if (hold0 == 6'd30) begin
        blackCount = blackCount + 1;   // hold slots count too
        blackLocations[8] = 1'b1;
    end

    if (hold1 == 6'd30) begin
        blackCount = blackCount + 1;   // hold slots count too
        blackLocations[9] = 1'b1;
    end

    if (hold2 == 6'd30) begin
        blackCount = blackCount + 1;   // hold slots count too
        blackLocations[10] = 1'b1;
    end

    // Green indicator (10s)
    if ((greenCount >= 4) &&
        ((hold0 == 6'd10 || hold0 == 6'd0) ||
         (hold1 == 6'd10 || hold1 == 6'd0) ||
         (hold2 == 6'd10 || hold2 == 6'd0)))
        greenInd = 1'b1;

    // Red indicator (20s)
    if ((redCount >= 4) &&
        ((hold0 == 6'd20 || hold0 == 6'd0) ||
         (hold1 == 6'd20 || hold1 == 6'd0) ||
         (hold2 == 6'd20 || hold2 == 6'd0)))
        redInd = 1'b1;

    // Black indicator (30s)
    if ((blackCount >= 4) &&
        ((hold0 == 6'd30 || hold0 == 6'd0) ||
         (hold1 == 6'd30 || hold1 == 6'd0) ||
         (hold2 == 6'd30 || hold2 == 6'd0)))
        blackInd = 1'b1;

end

endmodule
