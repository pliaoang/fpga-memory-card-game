module lcd(
        input clk,
        input reset,
        input shift_R,
        input shift_L,
        input enter,
        input wire [3:0] map,
        output reg strataflash_ce,  // strataflash_ce = 1 to enable LCD for Spartan-3E
        output reg LCD_E, LCD_RS, LCD_RW,
        output reg [3:0] data,
        output reg [2:0] position_reg
    );

    reg [25:0] count;	// timing counter: count[17] drives LCD_E, count[24:18] (or [25:18]) indexes the nibble sequence (one nibble per 2^18 clocks = 5.24 ms)
    reg [25:0] count_next;
    reg [5:0] code;	// 6-bits different signals to give out
    reg lcd_en_next;	// lcd_en_next LCD rate @ about 200Hz

    reg [5:0] state;
    reg [5:0] state_next;

    reg [28:0] long_cnt; // (2^28-1)*20ns = 5.3 sec ~ 5 sec
    reg [28:0] long_cnt_next;



    reg [2:0] position_next;

    reg [95:0] board;
    reg [95:0] board_next;


    reg [1:0] open_cnt, open_cnt_next;

    reg [2:0] card1, card1_next;
    reg [2:0] card2, card2_next;

    reg [2:0] correct_cnt, correct_cnt_next;

    reg [3:0] direction;
    reg [3:0] direction_next;

    always @* begin
        // default config
        state_next = state;
        lcd_en_next = 0;
        code = 6'h10;
        count_next = count;
        long_cnt_next = long_cnt;
        position_next = position_reg;
        open_cnt_next = open_cnt;
        card1_next = card1;
        card2_next = card2;
        correct_cnt_next =  correct_cnt;
        direction_next = direction;
        // board_next = board;
        case (state)
            0: begin // show Game Start!!!
                count_next = count + 1; // counter increment
                lcd_en_next = count[17];
                case (count [24:18]) // every 2^19 clocks = 10 ms (0 for 5 ms, 1 for 5 ms)
                    //////////////////////////////
                    // power-on initialization sequence
                    0:
                        code = 6'h03;
                    1:
                        code = 6'h03;
                    2:
                        code = 6'h03;
                    3:
                        code = 6'h02;
                    ////////////////////////////
                    // configuration
                    4: // function set
                        code = 6'h02;
                    5:
                        code = 6'h08;
                    6: // entry mode
                        code = 6'h00;
                    7:
                        code = 6'h06;
                    8: // display on/off
                        code = 6'h00;
                    9:
                        code = 6'h0C;
                    10: // clear display!!!
                        code = 6'h00;
                    11:
                        code = 6'h01;
                    ///////////////////////////////////////
                    12: // set DD RAM addr1
                        code = 6'h08;
                    13:
                        code = 6'h00;
                    /////////////////////////////////////////
                    14:
                        code = 6'h2A;
                    15:
                        code = 6'h20;
                    16:
                        code = 6'h2A;
                    17:
                        code = 6'h20;
                    18:
                        code = 6'h2A;
                    19:
                        code = 6'h20;
                    20:
                        code = 6'h2A;
                    21:
                        code = 6'h20;
                    22:
                        code = 6'h2A;
                    23:
                        code = 6'h20;
                    24:
                        code = 6'h2A;
                    25:
                        code = 6'h20;
                    26: // G
                        code = 6'h24;
                    27:
                        code = 6'h27;
                    28: // a
                        code = 6'h26;
                    29:
                        code = 6'h21;
                    30: // m
                        code = 6'h26;
                    31:
                        code = 6'h2D;
                    32: // e
                        code = 6'h26;
                    33:
                        code = 6'h25;
                    34:
                        code = 6'h2A;
                    35:
                        code = 6'h20;
                    36:
                        code = 6'h2A;
                    37:
                        code = 6'h20;
                    38:
                        code = 6'h2A;
                    39:
                        code = 6'h20;
                    40:
                        code = 6'h2A;
                    41:
                        code = 6'h20;
                    42:
                        code = 6'h2A;
                    43:
                        code = 6'h20;
                    44:
                        code = 6'h2A;
                    45:
                        code = 6'h20;
                    /////////////////////////////////
                    46:// set DD RAM addr2
                        code = 6'h0C;
                    47:
                        code = 6'h00;
                    //////////////////////////////////
                    48:
                        code = 6'h2A;
                    49:
                        code = 6'h20;
                    50:
                        code = 6'h2A;
                    51:
                        code = 6'h20;
                    52:
                        code = 6'h2A;
                    53:
                        code = 6'h20;
                    54:
                        code = 6'h2A;
                    55:
                        code = 6'h20;
                    56:
                        code = 6'h2A;
                    57:
                        code = 6'h20;
                    58: // S
                        code = 6'h25;
                    59:
                        code = 6'h23;
                    60: // t
                        code = 6'h27;
                    61:
                        code = 6'h24;
                    62: // a
                        code = 6'h26;
                    63:
                        code = 6'h21;
                    64: // r
                        code = 6'h27;
                    65:
                        code = 6'h22;
                    66: // t
                        code = 6'h27;
                    67:
                        code = 6'h24;
                    68: // !
                        code = 6'h22;
                    69:
                        code = 6'h21;
                    70: // !
                        code = 6'h22;
                    71:
                        code = 6'h21;
                    72:
                        code = 6'h2A;
                    73:
                        code = 6'h20;
                    74:
                        code = 6'h2A;
                    75:
                        code = 6'h20;
                    76:
                        code = 6'h2A;
                    77:
                        code = 6'h20;
                    78:
                        code = 6'h2A;
                    79:
                        code = 6'h20;
                    default: begin
                        count_next = 0;
                        state_next = state + 1;
                    end
                endcase
            end
            1: begin // wait for 1 second
                long_cnt_next = long_cnt + 1;
                if (long_cnt[26] == 1) begin
                    long_cnt_next = 0;
                    state_next = 15; // jump to map choice
                end
            end
            2: begin // Show init board
                count_next = count + 1; // counter increment
                lcd_en_next = count[17];
                case (count [24:18]) // every 2^19 clocks = 10 ms (0 for 5 ms, 1 for 5 ms)
                    //////////////////////////////
                    // power-on initialization sequence
                    0:
                        code = 6'h03;
                    1:
                        code = 6'h03;
                    2:
                        code = 6'h03;
                    3:
                        code = 6'h02;
                    ////////////////////////////
                    // configuration
                    4: // function set
                        code = 6'h02;
                    5:
                        code = 6'h08;
                    6: // entry mode
                        code = 6'h00;
                    7:
                        code = 6'h06;
                    8: // display on/off
                        code = 6'h00;
                    9:
                        code = 6'h0C;
                    10: // clear display!!!
                        code = 6'h00;
                    11:
                        code = 6'h01;
                    ///////////////////////////////////////
                    12: // set DD RAM addr1
                        code = 6'h08;
                    13:
                        code = 6'h00;
                    /////////////////////////////////////////
                    14:
                        code = board[90+:6];
                    15:
                        code = board[84+:6];
                    16:
                        code = board[78+:6];
                    17:
                        code = board[72+:6];
                    18:
                        code = board[66+:6];
                    19:
                        code = board[60+:6];
                    20:
                        code = board[54+:6];
                    21:
                        code = board[48+:6];
                    /////////////////////////////////
                    22:// set DD RAM addr2
                        code = 6'h0C;
                    23:
                        code = 6'h00;
                    //////////////////////////////////
                    24:
                        code = board[42+:6];
                    25:
                        code = board[36+:6];
                    26:
                        code = board[30+:6];
                    27:
                        code = board[24+:6];
                    28:
                        code = board[18+:6];
                    29:
                        code = board[12+:6];
                    30:
                        code = board[6+:6];
                    31:
                        code = board[0+:6];
                    default: begin
                        count_next = 0;
                        state_next = state + 1;
                    end
                endcase
            end
            3: begin // wait for 5 second
                long_cnt_next = long_cnt + 1;
                if (long_cnt[28] == 1) begin // 5 second
                    long_cnt_next = 0;
                    state_next = state + 1;
                end
            end
            4: begin // cursor blinking
                count_next = count + 1;
                lcd_en_next = count[17];
                case (count [24:18]) // every 2^19 clocks = 10 ms (0 for 5 ms, 1 for 5 ms)
                    //////////////////////////////
                    // power-on initialization sequence
                    0:
                        code = 6'h03;
                    1:
                        code = 6'h03;
                    2:
                        code = 6'h03;
                    3:
                        code = 6'h02;
                    ////////////////////////////
                    // configuration
                    4: // function set
                        code = 6'h02;
                    5:
                        code = 6'h08;
                    6: // entry mode
                        code = 6'h00;
                    7:
                        code = 6'h06;
                    8: // display on/off (set cursor blinking)
                        code = 6'h00;
                    9:
                        code = 6'h0F;
                    10: // clear display!!!
                        code = 6'h00;
                    11:
                        code = 6'h01;
                    default: begin
                        count_next = 0;
                        state_next = state + 1;
                    end
                endcase
            end
            5: begin // hub state: poll buttons / win condition / pair check
                if (correct_cnt == 4) begin // if open all card correct
                    state_next = 13;
                end
                else if (shift_R) begin // moving right
                    direction_next = 1;
                    if (position_reg == 3 || position_reg == 7) begin
                        if (position_reg == 7) begin
                            position_next = 0;
                            state_next = 7;
                        end
                        else begin
                            position_next = position_reg + 1;
                            state_next = 7;
                        end
                    end
                    else begin
                        position_next = position_reg + 1;
                        state_next = 6;
                    end
                end
                else if (shift_L) begin // moving left
                    direction_next = 0;
                    if (position_reg == 0 || position_reg == 4) begin
                        if (position_reg == 4) begin
                            position_next = 3;
                            state_next = 7;
                        end
                        else begin // special case 0 -> 7: wrap by shifting the cursor RIGHT 43 times (see state 8)
                            position_next = 7;
                            state_next = 8;
                        end
                    end
                    else begin
                        position_next = position_reg - 1;
                        state_next = 6;
                    end
                end
                else if (enter) begin // when press ROT center
                    if (open_cnt == 0) begin // opening first card
                        open_cnt_next = open_cnt + 1;
                        card1_next = position_reg;
                        if (position_reg <= 3) begin // first line
                            state_next = 9;
                        end
                        else begin // second line
                            state_next = 10;
                        end
                    end
                    else if (open_cnt == 1) begin // opening second card
                        open_cnt_next = open_cnt + 1;
                        card2_next = position_reg;
                        if (position_reg <= 3) begin // first line
                            state_next = 9;
                        end
                        else begin // second line
                            state_next = 10;
                        end
                    end
                end
                else if (open_cnt == 2) begin // jump to checking state
                    open_cnt_next = 0;
                    state_next = 11;
                end
            end
            6: begin // moving cursor(1 step)
                count_next = count + 1;
                lcd_en_next = count[17];
                case (count [24:18]) // every 2^19 clocks = 10 ms (0 for 5 ms, 1 for 5 ms)
                    0:
                        code = 6'h01;
                    1:
                        code = {2'h0, direction*4'd4};
                    default: begin
                        count_next = 0;
                        state_next = 5;
                    end
                endcase
            end
            7: begin // moving cursor across rows (37 shifts, 3 <-> 4 and 7 -> 0)
                count_next = count + 1;
                lcd_en_next = count[17];
                case (count [24:18]) // every 2^19 clocks = 10 ms (0 for 5 ms, 1 for 5 ms)
                    0:
                        code = 6'h01;
                    1:
                        code = {2'h0, direction*4'd4};
                    2:
                        code = 6'h01;
                    3:
                        code = {2'h0, direction*4'd4};
                    4:
                        code = 6'h01;
                    5:
                        code = {2'h0, direction*4'd4};
                    6:
                        code = 6'h01;
                    7:
                        code = {2'h0, direction*4'd4};
                    8:
                        code = 6'h01;
                    9:
                        code = {2'h0, direction*4'd4};
                    10:
                        code = 6'h01;
                    11:
                        code = {2'h0, direction*4'd4};
                    12:
                        code = 6'h01;
                    13:
                        code = {2'h0, direction*4'd4};
                    14:
                        code = 6'h01;
                    15:
                        code = {2'h0, direction*4'd4};
                    16:
                        code = 6'h01;
                    17:
                        code = {2'h0, direction*4'd4};
                    18:
                        code = 6'h01;
                    19:
                        code = {2'h0, direction*4'd4};
                    20:
                        code = 6'h01;
                    21:
                        code = {2'h0, direction*4'd4};
                    22:
                        code = 6'h01;
                    23:
                        code = {2'h0, direction*4'd4};
                    24:
                        code = 6'h01;
                    25:
                        code = {2'h0, direction*4'd4};
                    26:
                        code = 6'h01;
                    27:
                        code = {2'h0, direction*4'd4};
                    28:
                        code = 6'h01;
                    29:
                        code = {2'h0, direction*4'd4};
                    30:
                        code = 6'h01;
                    31:
                        code = {2'h0, direction*4'd4};
                    32:
                        code = 6'h01;
                    33:
                        code = {2'h0, direction*4'd4};
                    34:
                        code = 6'h01;
                    35:
                        code = {2'h0, direction*4'd4};
                    36:
                        code = 6'h01;
                    37:
                        code = {2'h0, direction*4'd4};
                    38:
                        code = 6'h01;
                    39:
                        code = {2'h0, direction*4'd4};
                    40:
                        code = 6'h01;
                    41:
                        code = {2'h0, direction*4'd4};
                    42:
                        code = 6'h01;
                    43:
                        code = {2'h0, direction*4'd4};
                    44:
                        code = 6'h01;
                    45:
                        code = {2'h0, direction*4'd4};
                    46:
                        code = 6'h01;
                    47:
                        code = {2'h0, direction*4'd4};
                    48:
                        code = 6'h01;
                    49:
                        code = {2'h0, direction*4'd4};
                    50:
                        code = 6'h01;
                    51:
                        code = {2'h0, direction*4'd4};
                    52:
                        code = 6'h01;
                    53:
                        code = {2'h0, direction*4'd4};
                    54:
                        code = 6'h01;
                    55:
                        code = {2'h0, direction*4'd4};
                    56:
                        code = 6'h01;
                    57:
                        code = {2'h0, direction*4'd4};
                    58:
                        code = 6'h01;
                    59:
                        code = {2'h0, direction*4'd4};
                    60:
                        code = 6'h01;
                    61:
                        code = {2'h0, direction*4'd4};
                    62:
                        code = 6'h01;
                    63:
                        code = {2'h0, direction*4'd4};
                    64:
                        code = 6'h01;
                    65:
                        code = {2'h0, direction*4'd4};
                    66:
                        code = 6'h01;
                    67:
                        code = {2'h0, direction*4'd4};
                    68:
                        code = 6'h01;
                    69:
                        code = {2'h0, direction*4'd4};
                    70:
                        code = 6'h01;
                    71:
                        code = {2'h0, direction*4'd4};
                    72:
                        code = 6'h01;
                    73:
                        code = {2'h0, direction*4'd4};
                    default: begin
                        count_next = 0;
                        state_next = 5;
                    end
                endcase
            end
            8: begin // moving cursor 0 -> 7 (43 right shifts)
                count_next = count + 1;
                lcd_en_next = count[17];
                case (count [24:18]) // every 2^19 clocks = 10 ms (0 for 5 ms, 1 for 5 ms)
                    0:
                        code = 6'h01;
                    1:
                        code = 6'h04;
                    2:
                        code = 6'h01;
                    3:
                        code = 6'h04;
                    4:
                        code = 6'h01;
                    5:
                        code = 6'h04;
                    6:
                        code = 6'h01;
                    7:
                        code = 6'h04;
                    8:
                        code = 6'h01;
                    9:
                        code = 6'h04;
                    10:
                        code = 6'h01;
                    11:
                        code = 6'h04;
                    12:
                        code = 6'h01;
                    13:
                        code = 6'h04;
                    14:
                        code = 6'h01;
                    15:
                        code = 6'h04;
                    16:
                        code = 6'h01;
                    17:
                        code = 6'h04;
                    18:
                        code = 6'h01;
                    19:
                        code = 6'h04;
                    20:
                        code = 6'h01;
                    21:
                        code = 6'h04;
                    22:
                        code = 6'h01;
                    23:
                        code = 6'h04;
                    24:
                        code = 6'h01;
                    25:
                        code = 6'h04;
                    26:
                        code = 6'h01;
                    27:
                        code = 6'h04;
                    28:
                        code = 6'h01;
                    29:
                        code = 6'h04;
                    30:
                        code = 6'h01;
                    31:
                        code = 6'h04;
                    32:
                        code = 6'h01;
                    33:
                        code = 6'h04;
                    34:
                        code = 6'h01;
                    35:
                        code = 6'h04;
                    36:
                        code = 6'h01;
                    37:
                        code = 6'h04;
                    38:
                        code = 6'h01;
                    39:
                        code = 6'h04;
                    40:
                        code = 6'h01;
                    41:
                        code = 6'h04;
                    42:
                        code = 6'h01;
                    43:
                        code = 6'h04;
                    44:
                        code = 6'h01;
                    45:
                        code = 6'h04;
                    46:
                        code = 6'h01;
                    47:
                        code = 6'h04;
                    48:
                        code = 6'h01;
                    49:
                        code = 6'h04;
                    50:
                        code = 6'h01;
                    51:
                        code = 6'h04;
                    52:
                        code = 6'h01;
                    53:
                        code = 6'h04;
                    54:
                        code = 6'h01;
                    55:
                        code = 6'h04;
                    56:
                        code = 6'h01;
                    57:
                        code = 6'h04;
                    58:
                        code = 6'h01;
                    59:
                        code = 6'h04;
                    60:
                        code = 6'h01;
                    61:
                        code = 6'h04;
                    62:
                        code = 6'h01;
                    63:
                        code = 6'h04;
                    64:
                        code = 6'h01;
                    65:
                        code = 6'h04;
                    66:
                        code = 6'h01;
                    67:
                        code = 6'h04;
                    68:
                        code = 6'h01;
                    69:
                        code = 6'h04;
                    70:
                        code = 6'h01;
                    71:
                        code = 6'h04;
                    72:
                        code = 6'h01;
                    73:
                        code = 6'h04;
                    74:
                        code = 6'h01;
                    75:
                        code = 6'h04;
                    76:
                        code = 6'h01;
                    77:
                        code = 6'h04;
                    78:
                        code = 6'h01;
                    79:
                        code = 6'h04;
                    80:
                        code = 6'h01;
                    81:
                        code = 6'h04;
                    82:
                        code = 6'h01;
                    83:
                        code = 6'h04;
                    84:
                        code = 6'h01;
                    85:
                        code = 6'h04;
                    default: begin
                        count_next = 0;
                        state_next = 5;
                    end
                endcase
            end
            9: begin // open card (first line)
                count_next = count + 1; // counter increment
                lcd_en_next = count[17];
                case (count [24:18]) // every 2^19 clocks = 10 ms (0 for 5 ms, 1 for 5 ms)
                    ///////////////////////////////////////
                    0: // set DD RAM addr1
                        code = 6'h08;
                    1:
                        code = position_reg;
                    /////////////////////////////////////////
                    2:
                        code = board[((7-position_reg)*12+6)+:6];
                    3:
                        code = board[((7-position_reg)*12)+:6];
                    4:
                        code = 6'h01;
                    5:
                        code = 6'h00;
                    default: begin
                        count_next = 0;
                        state_next = 5;
                    end
                endcase
            end
            10: begin // open card (second line)
                count_next = count + 1; // counter increment
                lcd_en_next = count[17];
                case (count [24:18]) // every 2^19 clocks = 10 ms (0 for 5 ms, 1 for 5 ms)
                    ///////////////////////////////////////
                    0: // set DD RAM addr2
                        code = 6'h0C;
                    1:
                        code = position_reg - 4;
                    /////////////////////////////////////////
                    2:
                        code = board[((7-position_reg)*12+6)+:6];
                    3:
                        code = board[((7-position_reg)*12)+:6];
                    4:
                        code = 6'h01;
                    5:
                        code = 6'h00;
                    default: begin
                        count_next = 0;
                        state_next = 5;
                    end
                endcase
            end
            11: begin
                if (board[((7-card1)*12)+:6] != board[((7-card2)*12)+:6]) begin
                    state_next = 12;
                end
                else begin
                    correct_cnt_next = correct_cnt + 1;
                    state_next = 5;
                end
            end
            12: begin // show GAME OVER!!!
                count_next = count + 1; // counter increment
                lcd_en_next = count[17];
                case (count [25:18]) // every 2^19 clocks = 10 ms (0 for 5 ms, 1 for 5 ms)
                    //////////////////////////////
                    // power-on initialization sequence
                    0:
                        code = 6'h03;
                    1:
                        code = 6'h03;
                    2:
                        code = 6'h03;
                    3:
                        code = 6'h02;
                    ////////////////////////////
                    // configuration
                    4: // function set
                        code = 6'h02;
                    5:
                        code = 6'h08;
                    6: // entry mode
                        code = 6'h00;
                    7:
                        code = 6'h06;
                    8: // display on/off
                        code = 6'h00;
                    9:
                        code = 6'h0C;
                    10: // clear display!!!
                        code = 6'h00;
                    11:
                        code = 6'h01;
                    ///////////////////////////////////////
                    12: // set DD RAM addr1
                        code = 6'h08;
                    13:
                        code = 6'h00;
                    /////////////////////////////////////////
                    14:
                        code = 6'h2A;
                    15:
                        code = 6'h20;
                    16:
                        code = 6'h2A;
                    17:
                        code = 6'h20;
                    18:
                        code = 6'h2A;
                    19:
                        code = 6'h20;
                    20:
                        code = 6'h2A;
                    21:
                        code = 6'h20;
                    22:
                        code = 6'h2A;
                    23:
                        code = 6'h20;
                    24:
                        code = 6'h2A;
                    25:
                        code = 6'h20;
                    26: // G
                        code = 6'h24;
                    27:
                        code = 6'h27;
                    28: // a
                        code = 6'h26;
                    29:
                        code = 6'h21;
                    30: // m
                        code = 6'h26;
                    31:
                        code = 6'h2D;
                    32: // e
                        code = 6'h26;
                    33:
                        code = 6'h25;
                    34:
                        code = 6'h2A;
                    35:
                        code = 6'h20;
                    36:
                        code = 6'h2A;
                    37:
                        code = 6'h20;
                    38:
                        code = 6'h2A;
                    39:
                        code = 6'h20;
                    40:
                        code = 6'h2A;
                    41:
                        code = 6'h20;
                    42:
                        code = 6'h2A;
                    43:
                        code = 6'h20;
                    44:
                        code = 6'h2A;
                    45:
                        code = 6'h20;
                    46: // second copy of the text, for the scrolling marquee
                        code = 6'h2A;
                    47:
                        code = 6'h20;
                    48:
                        code = 6'h2A;
                    49:
                        code = 6'h20;
                    50:
                        code = 6'h2A;
                    51:
                        code = 6'h20;
                    52:
                        code = 6'h2A;
                    53:
                        code = 6'h20;
                    54:
                        code = 6'h2A;
                    55:
                        code = 6'h20;
                    56:
                        code = 6'h2A;
                    57:
                        code = 6'h20;
                    58: // G
                        code = 6'h24;
                    59:
                        code = 6'h27;
                    60: // a
                        code = 6'h26;
                    61:
                        code = 6'h21;
                    62: // m
                        code = 6'h26;
                    63:
                        code = 6'h2D;
                    64: // e
                        code = 6'h26;
                    65:
                        code = 6'h25;
                    66:
                        code = 6'h2A;
                    67:
                        code = 6'h20;
                    68:
                        code = 6'h2A;
                    69:
                        code = 6'h20;
                    70:
                        code = 6'h2A;
                    71:
                        code = 6'h20;
                    72:
                        code = 6'h2A;
                    73:
                        code = 6'h20;
                    74:
                        code = 6'h2A;
                    75:
                        code = 6'h20;
                    76:
                        code = 6'h2A;
                    77:
                        code = 6'h20;
                    /////////////////////////////////
                    78:// set DD RAM addr2
                        code = 6'h0C;
                    79:
                        code = 6'h00;
                    //////////////////////////////////
                    80:
                        code = 6'h2A;
                    81:
                        code = 6'h20;
                    82:
                        code = 6'h2A;
                    83:
                        code = 6'h20;
                    84:
                        code = 6'h2A;
                    85:
                        code = 6'h20;
                    86:
                        code = 6'h2A;
                    87:
                        code = 6'h20;
                    88:
                        code = 6'h2A;
                    89:
                        code = 6'h20;
                    90: // O
                        code = 6'h24;
                    91:
                        code = 6'h2F;
                    92: // v
                        code = 6'h27;
                    93:
                        code = 6'h26;
                    94: // e
                        code = 6'h26;
                    95:
                        code = 6'h25;
                    96: // r
                        code = 6'h27;
                    97:
                        code = 6'h22;
                    98: // !
                        code = 6'h22;
                    99:
                        code = 6'h21;
                    100: // !
                        code = 6'h22;
                    101:
                        code = 6'h21;
                    102: // !
                        code = 6'h22;
                    103:
                        code = 6'h21;
                    104:
                        code = 6'h2A;
                    105:
                        code = 6'h20;
                    106:
                        code = 6'h2A;
                    107:
                        code = 6'h20;
                    108:
                        code = 6'h2A;
                    109:
                        code = 6'h20;
                    110:
                        code = 6'h2A;
                    111:
                        code = 6'h20;
                    112:
                        code = 6'h2A;
                    113:
                        code = 6'h20;
                    114:
                        code = 6'h2A;
                    115:
                        code = 6'h20;
                    116:
                        code = 6'h2A;
                    117:
                        code = 6'h20;
                    118:
                        code = 6'h2A;
                    119:
                        code = 6'h20;
                    120:
                        code = 6'h2A;
                    121:
                        code = 6'h20;
                    122: // O
                        code = 6'h24;
                    123:
                        code = 6'h2F;
                    124: // v
                        code = 6'h27;
                    125:
                        code = 6'h26;
                    126: // e
                        code = 6'h26;
                    127:
                        code = 6'h25;
                    128: // r
                        code = 6'h27;
                    129:
                        code = 6'h22;
                    130: // !
                        code = 6'h22;
                    131:
                        code = 6'h21;
                    132: // !
                        code = 6'h22;
                    133:
                        code = 6'h21;
                    134: // !
                        code = 6'h22;
                    135:
                        code = 6'h21;
                    136:
                        code = 6'h2A;
                    137:
                        code = 6'h20;
                    138:
                        code = 6'h2A;
                    139:
                        code = 6'h20;
                    140:
                        code = 6'h2A;
                    141:
                        code = 6'h20;
                    142:
                        code = 6'h2A;
                    143:
                        code = 6'h20;
                    default: begin
                        count_next = 0;
                        state_next = 14;
                    end
                endcase
            end
            13: begin // show WIN!!!
                count_next = count + 1; // counter increment
                lcd_en_next = count[17];
                case (count [24:18]) // every 2^19 clocks = 10 ms (0 for 5 ms, 1 for 5 ms)
                    //////////////////////////////
                    // power-on initialization sequence
                    0:
                        code = 6'h03;
                    1:
                        code = 6'h03;
                    2:
                        code = 6'h03;
                    3:
                        code = 6'h02;
                    ////////////////////////////
                    // configuration
                    4: // function set
                        code = 6'h02;
                    5:
                        code = 6'h08;
                    6: // entry mode
                        code = 6'h00;
                    7:
                        code = 6'h06;
                    8: // display on/off
                        code = 6'h00;
                    9:
                        code = 6'h0C;
                    10: // clear display!!!
                        code = 6'h00;
                    11:
                        code = 6'h01;
                    ///////////////////////////////////////
                    12: // set DD RAM addr1
                        code = 6'h08;
                    13:
                        code = 6'h00;
                    /////////////////////////////////////////
                    14:
                        code = 6'h2A;
                    15:
                        code = 6'h20;
                    16:
                        code = 6'h2A;
                    17:
                        code = 6'h20;
                    18:
                        code = 6'h2A;
                    19:
                        code = 6'h20;
                    20:
                        code = 6'h2A;
                    21:
                        code = 6'h20;
                    22:
                        code = 6'h2A;
                    23:
                        code = 6'h20;
                    24:
                        code = 6'h2A;
                    25:
                        code = 6'h20;
                    26: // W
                        code = 6'h25;
                    27:
                        code = 6'h27;
                    28: // i
                        code = 6'h26;
                    29:
                        code = 6'h29;
                    30: // n
                        code = 6'h26;
                    31:
                        code = 6'h2E;
                    32: // !
                        code = 6'h22;
                    33:
                        code = 6'h21;
                    34:
                        code = 6'h2A;
                    35:
                        code = 6'h20;
                    36:
                        code = 6'h2A;
                    37:
                        code = 6'h20;
                    38:
                        code = 6'h2A;
                    39:
                        code = 6'h20;
                    40:
                        code = 6'h2A;
                    41:
                        code = 6'h20;
                    42:
                        code = 6'h2A;
                    43:
                        code = 6'h20;
                    44:
                        code = 6'h2A;
                    45:
                        code = 6'h20;
                    46:
                        code = 6'h2A;
                    47:
                        code = 6'h20;
                    48:
                        code = 6'h2A;
                    49:
                        code = 6'h20;
                    50:
                        code = 6'h2A;
                    51:
                        code = 6'h20;
                    52:
                        code = 6'h2A;
                    53:
                        code = 6'h20;
                    54:
                        code = 6'h2A;
                    55:
                        code = 6'h20;
                    56:
                        code = 6'h2A;
                    57:
                        code = 6'h20;
                    58: // W
                        code = 6'h25;
                    59:
                        code = 6'h27;
                    60: // i
                        code = 6'h26;
                    61:
                        code = 6'h29;
                    62: // n
                        code = 6'h26;
                    63:
                        code = 6'h2E;
                    64: // !
                        code = 6'h22;
                    65:
                        code = 6'h21;
                    66:
                        code = 6'h2A;
                    67:
                        code = 6'h20;
                    68:
                        code = 6'h2A;
                    69:
                        code = 6'h20;
                    70:
                        code = 6'h2A;
                    71:
                        code = 6'h20;
                    72:
                        code = 6'h2A;
                    73:
                        code = 6'h20;
                    74:
                        code = 6'h2A;
                    75:
                        code = 6'h20;
                    76:
                        code = 6'h2A;
                    77:
                        code = 6'h20;
                    default: begin
                        count_next = 0;
                        state_next = 14;
                    end
                endcase
            end
            14: begin // END state
                count_next = count + 1; // counter increment
                lcd_en_next = count[17];
                case (count [24:18]) 
                    ///////////////////////////////////////
                    0: 
                        code = 6'h01;
                    1:
                        code = 6'h08;
                    64:
                        count_next = 0;
                    default: begin
                        // count_next = 0;
                        state_next = state;
                    end
                endcase
            end
            15: begin // show Enter map choice
                count_next = count + 1; // counter increment
                lcd_en_next = count[17];
                case (count [24:18]) // every 2^19 clocks = 10 ms (0 for 5 ms, 1 for 5 ms)
                    //////////////////////////////
                    // power-on initialization sequence
                    0:
                        code = 6'h03;
                    1:
                        code = 6'h03;
                    2:
                        code = 6'h03;
                    3:
                        code = 6'h02;
                    ////////////////////////////
                    // configuration
                    4: // function set
                        code = 6'h02;
                    5:
                        code = 6'h08;
                    6: // entry mode
                        code = 6'h00;
                    7:
                        code = 6'h06;
                    8: // display on/off
                        code = 6'h00;
                    9:
                        code = 6'h0C;
                    10: // clear display!!!
                        code = 6'h00;
                    11:
                        code = 6'h01;
                    ///////////////////////////////////////
                    12: // set DD RAM addr1
                        code = 6'h08;
                    13:
                        code = 6'h00;
                    /////////////////////////////////////////
                    14:
                        code = 6'h2A;
                    15:
                        code = 6'h20;
                    16:
                        code = 6'h2A;
                    17:
                        code = 6'h20;
                    18:
                        code = 6'h2A;
                    19:
                        code = 6'h20;
                    20: // E
                        code = 6'h24;
                    21:
                        code = 6'h25;
                    22: // n
                        code = 6'h26;
                    23:
                        code = 6'h2E;
                    24: // t
                        code = 6'h27;
                    25:
                        code = 6'h24;
                    26: // e
                        code = 6'h26;
                    27:
                        code = 6'h25;
                    28: // r
                        code = 6'h27;
                    29:
                        code = 6'h22;
                    30: // " "
                        code = 6'h2A;
                    31:
                        code = 6'h20;
                    32: // M
                        code = 6'h24;
                    33:
                        code = 6'h2D;
                    34: // a
                        code = 6'h26;
                    35:
                        code = 6'h21;
                    36: // p
                        code = 6'h27;
                    37:
                        code = 6'h20;
                    38:
                        code = 6'h2A;
                    39:
                        code = 6'h20;
                    40:
                        code = 6'h2A;
                    41:
                        code = 6'h20;
                    42:
                        code = 6'h2A;
                    43:
                        code = 6'h20;
                    44:
                        code = 6'h2A;
                    45:
                        code = 6'h20;
                    /////////////////////////////////
                    46:// set DD RAM addr2
                        code = 6'h0C;
                    47:
                        code = 6'h00;
                    //////////////////////////////////
                    48:
                        code = 6'h2A;
                    49:
                        code = 6'h20;
                    50:
                        code = 6'h2A;
                    51:
                        code = 6'h20;
                    52:
                        code = 6'h2A;
                    53:
                        code = 6'h20;
                    54: // C
                        code = 6'h24;
                    55:
                        code = 6'h23;
                    56: // h
                        code = 6'h26;
                    57:
                        code = 6'h28;
                    58: // o
                        code = 6'h26;
                    59:
                        code = 6'h2F;
                    60: // i
                        code = 6'h26;
                    61:
                        code = 6'h29;
                    62: // c
                        code = 6'h26;
                    63:
                        code = 6'h23;
                    64: // e
                        code = 6'h26;
                    65:
                        code = 6'h25;
                    66: // :
                        code = 6'h23;
                    67:
                        code = 6'h2A;
                    68:
                        code = 6'h2A;
                    69:
                        code = 6'h20;
                    70:
                        code = 6'h2A;
                    71:
                        code = 6'h20;
                    72:
                        code = 6'h2A;
                    73:
                        code = 6'h20;
                    74:
                        code = 6'h2A;
                    75:
                        code = 6'h20;
                    76:
                        code = 6'h2A;
                    77:
                        code = 6'h20;
                    78:
                        code = 6'h2A;
                    79:
                        code = 6'h20;
                    default: begin
                        count_next = 0;
                        state_next = state + 1;
                    end
                endcase
            end
            16: begin // wait 1 s
                long_cnt_next = long_cnt + 1;
                if (long_cnt[26] == 1) begin
                    long_cnt_next = 0;
                    state_next = state + 1;
                end
            end
            17: begin // choose map (there are four choices)
                if (map == 4'b1000) begin
                    board_next[90+:6] = 6'h24;
                    board_next[84+:6] = 6'h21;
                    board_next[78+:6] = 6'h24;
                    board_next[72+:6] = 6'h21;
                    board_next[66+:6] = 6'h24;
                    board_next[60+:6] = 6'h22;
                    board_next[54+:6] = 6'h24;
                    board_next[48+:6] = 6'h22;
                    board_next[42+:6] = 6'h24;
                    board_next[36+:6] = 6'h23;
                    board_next[30+:6] = 6'h24;
                    board_next[24+:6] = 6'h23;
                    board_next[18+:6] = 6'h24;
                    board_next[12+:6] = 6'h24;
                    board_next[6+:6] = 6'h24;
                    board_next[0+:6] = 6'h24;
                    state_next = 2;
                end
                else if (map ==4'b0100) begin
                    board_next[90+:6] = 6'h24;
                    board_next[84+:6] = 6'h21;
                    board_next[78+:6] = 6'h24;
                    board_next[72+:6] = 6'h22;
                    board_next[66+:6] = 6'h24;
                    board_next[60+:6] = 6'h22;
                    board_next[54+:6] = 6'h24;
                    board_next[48+:6] = 6'h21;
                    board_next[42+:6] = 6'h24;
                    board_next[36+:6] = 6'h23;
                    board_next[30+:6] = 6'h24;
                    board_next[24+:6] = 6'h24;
                    board_next[18+:6] = 6'h24;
                    board_next[12+:6] = 6'h24;
                    board_next[6+:6] = 6'h24;
                    board_next[0+:6] = 6'h23;
                    state_next = 2;

                end
                else if (map ==4'b0010) begin
                    board_next[90+:6] = 6'h24;
                    board_next[84+:6] = 6'h21;
                    board_next[78+:6] = 6'h24;
                    board_next[72+:6] = 6'h22;
                    board_next[66+:6] = 6'h24;
                    board_next[60+:6] = 6'h23;
                    board_next[54+:6] = 6'h24;
                    board_next[48+:6] = 6'h24;
                    board_next[42+:6] = 6'h24;
                    board_next[36+:6] = 6'h21;
                    board_next[30+:6] = 6'h24;
                    board_next[24+:6] = 6'h22;
                    board_next[18+:6] = 6'h24;
                    board_next[12+:6] = 6'h23;
                    board_next[6+:6] = 6'h24;
                    board_next[0+:6] = 6'h24;
                    state_next = 2;

                end
                else if (map ==4'b0001) begin
                    board_next[90+:6] = 6'h24;
                    board_next[84+:6] = 6'h24;
                    board_next[78+:6] = 6'h24;
                    board_next[72+:6] = 6'h24;
                    board_next[66+:6] = 6'h24;
                    board_next[60+:6] = 6'h21;
                    board_next[54+:6] = 6'h24;
                    board_next[48+:6] = 6'h22;
                    board_next[42+:6] = 6'h24;
                    board_next[36+:6] = 6'h22;
                    board_next[30+:6] = 6'h24;
                    board_next[24+:6] = 6'h21;
                    board_next[18+:6] = 6'h24;
                    board_next[12+:6] = 6'h23;
                    board_next[6+:6] = 6'h24;
                    board_next[0+:6] = 6'h23;
                    state_next = 2;
                end
                else
                    state_next = state;
            end
            default: begin
                code = 6'h10;
            end


        endcase
    end

    always @ (posedge clk) begin
        if (reset) begin
            count <= 0;
            state <= 0;
            long_cnt <= 0;
            position_reg <= 0;
            open_cnt <= 0;
            card1 <= 0;
            card2 <= 0;
            correct_cnt <= 0;
            direction <= 0;
            board <= 0;
        end
        else begin
            board <= board_next;
            direction <= direction_next;
            correct_cnt <= correct_cnt_next;
            card1 <= card1_next;
            card2 <= card2_next;
            open_cnt <= open_cnt_next;
            position_reg <= position_next;
            long_cnt <= long_cnt_next;
            state <= state_next;
            count <= count_next;
            strataflash_ce <= 1; // for Spartan 3E
            LCD_E <= lcd_en_next;
            LCD_RS <= code[5];
            LCD_RW <= code[4];
            data[3] <= code[3];
            data[2] <= code[2];
            data[1] <= code[1];
            data[0] <= code[0];
        end
    end
endmodule
