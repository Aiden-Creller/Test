module removeFaces(

    // User activation inputs
    input greenActivate,
    input redActivate,
    input blackActivate,

    // Suit indicators
    input greenInd,
    input redInd,
    input blackInd,

    // Face card locations
    input [10:0] greenLocations,
    input [10:0] redLocations,
    input [10:0] blackLocations,

    // Current columns
    input [89:0] col0,
    input [89:0] col1,
    input [89:0] col2,
    input [89:0] col3,
    input [89:0] col4,
    input [89:0] col5,
    input [89:0] col6,
    input [89:0] col7,

    // Current hold slots
    input [5:0] hold0,
    input [5:0] hold1,
    input [5:0] hold2,

    // Updated columns
    output reg [89:0] nextCol0,
    output reg [89:0] nextCol1,
    output reg [89:0] nextCol2,
    output reg [89:0] nextCol3,
    output reg [89:0] nextCol4,
    output reg [89:0] nextCol5,
    output reg [89:0] nextCol6,
    output reg [89:0] nextCol7,

    // Updated hold slots
    output reg [5:0] nextHold0,
    output reg [5:0] nextHold1,
    output reg [5:0] nextHold2

);


// Temporary board storage
reg [89:0] columns [0:7];
reg [5:0] holds [0:2];

// Loop variables
integer i;
integer j;
integer topIndex;

reg [5:0] topCard;
reg topFound;

// Track successful removals
reg removedGreen;
reg removedRed;
reg removedBlack;


always @(*) begin

    // ------------------------------------------------
    // STEP 1: Copy current board
    // ------------------------------------------------

    columns[0] = col0;
    columns[1] = col1;
    columns[2] = col2;
    columns[3] = col3;
    columns[4] = col4;
    columns[5] = col5;
    columns[6] = col6;
    columns[7] = col7;

    holds[0] = hold0;
    holds[1] = hold1;
    holds[2] = hold2;

    removedGreen = 1'b0;
    removedRed = 1'b0;
    removedBlack = 1'b0;


    // ------------------------------------------------
    // STEP 2: Remove eligible face cards from columns
    // ------------------------------------------------

    for (i = 0; i < 8; i = i + 1) begin

        topFound = 1'b0;
        topIndex = 0;
        topCard = 6'd0;

        // Find the highest nonzero card
        for (j = 14; j >= 0; j = j - 1) begin

            if (!topFound &&
                columns[i][j*6 +: 6] != 6'd0) begin

                topCard = columns[i][j*6 +: 6];
                topIndex = j;
                topFound = 1'b1;

            end

        end


        // Green face card
        if (topFound &&
            greenActivate && greenInd &&
            greenLocations[i] &&
            topCard == 6'd10) begin

            columns[i][topIndex*6 +: 6] = 6'd0;
            removedGreen = 1'b1;

        end

        // Red face card
        else if (topFound &&
                 redActivate && redInd &&
                 redLocations[i] &&
                 topCard == 6'd20) begin

            columns[i][topIndex*6 +: 6] = 6'd0;
            removedRed = 1'b1;

        end

        // Black face card
        else if (topFound &&
                 blackActivate && blackInd &&
                 blackLocations[i] &&
                 topCard == 6'd30) begin

            columns[i][topIndex*6 +: 6] = 6'd0;
            removedBlack = 1'b1;

        end

    end


    // ------------------------------------------------
    // STEP 3: Remove eligible face cards from hold slots
    // ------------------------------------------------

    // Hold0
    if (greenActivate && greenInd &&
        greenLocations[8] && holds[0] == 6'd10) begin

        holds[0] = 6'd0;
        removedGreen = 1'b1;

    end

    else if (redActivate && redInd &&
             redLocations[8] && holds[0] == 6'd20) begin

        holds[0] = 6'd0;
        removedRed = 1'b1;

    end

    else if (blackActivate && blackInd &&
             blackLocations[8] && holds[0] == 6'd30) begin

        holds[0] = 6'd0;
        removedBlack = 1'b1;

    end


    // Hold1
    if (greenActivate && greenInd &&
        greenLocations[9] && holds[1] == 6'd10) begin

        holds[1] = 6'd0;
        removedGreen = 1'b1;

    end

    else if (redActivate && redInd &&
             redLocations[9] && holds[1] == 6'd20) begin

        holds[1] = 6'd0;
        removedRed = 1'b1;

    end

    else if (blackActivate && blackInd &&
             blackLocations[9] && holds[1] == 6'd30) begin

        holds[1] = 6'd0;
        removedBlack = 1'b1;

    end


    // Hold2
    if (greenActivate && greenInd &&
        greenLocations[10] && holds[2] == 6'd10) begin

        holds[2] = 6'd0;
        removedGreen = 1'b1;

    end

    else if (redActivate && redInd &&
             redLocations[10] && holds[2] == 6'd20) begin

        holds[2] = 6'd0;
        removedRed = 1'b1;

    end

    else if (blackActivate && blackInd &&
             blackLocations[10] && holds[2] == 6'd30) begin

        holds[2] = 6'd0;
        removedBlack = 1'b1;

    end


    // ------------------------------------------------
    // STEP 4: Insert one 41 for each successful suit
    // ------------------------------------------------

    // Green
    if (removedGreen) begin

        if (holds[0] == 6'd0)
            holds[0] = 6'd41;

        else if (holds[1] == 6'd0)
            holds[1] = 6'd41;

        else if (holds[2] == 6'd0)
            holds[2] = 6'd41;

    end


    // Red
    if (removedRed) begin

        if (holds[0] == 6'd0)
            holds[0] = 6'd41;

        else if (holds[1] == 6'd0)
            holds[1] = 6'd41;

        else if (holds[2] == 6'd0)
            holds[2] = 6'd41;

    end


    // Black
    if (removedBlack) begin

        if (holds[0] == 6'd0)
            holds[0] = 6'd41;

        else if (holds[1] == 6'd0)
            holds[1] = 6'd41;

        else if (holds[2] == 6'd0)
            holds[2] = 6'd41;

    end


    // ------------------------------------------------
    // STEP 5: Output updated board
    // ------------------------------------------------

    nextCol0 = columns[0];
    nextCol1 = columns[1];
    nextCol2 = columns[2];
    nextCol3 = columns[3];
    nextCol4 = columns[4];
    nextCol5 = columns[5];
    nextCol6 = columns[6];
    nextCol7 = columns[7];

    nextHold0 = holds[0];
    nextHold1 = holds[1];
    nextHold2 = holds[2];

end

endmodule
