module lcd_test(
        input clk,
        input reset,
        input shift_R,
        input shift_L,
        input enter,
        input wire [3:0] map,
        output wire strataflash_ce,  // strataflash_ce = 1 to enable LCD for Spartan-3E
        output wire LCD_E, LCD_RS, LCD_RW,
        output wire [3:0] data,
        output wire [2:0] position_reg
    );
    wire [2:0] db;
    debounce_explicit btn_db_unit0
                      (.clk(clk), .reset(reset), .sw(shift_R),
                       .db_level(), .db_tick(db[0]));

    debounce_explicit btn_db_unit1
                      (.clk(clk), .reset(reset), .sw(shift_L),
                       .db_level(), .db_tick(db[1]));

    debounce_explicit btn_db_unit2
                      (.clk(clk), .reset(reset), .sw(enter),
                       .db_level(), .db_tick(db[2]));


    lcd lcd_unit(.clk(clk), .reset(reset), .shift_R(db[0]), .shift_L(db[1]), .map(map),
                 .enter(db[2]), .strataflash_ce(strataflash_ce),
                 .LCD_E(LCD_E), .LCD_RS(LCD_RS), .LCD_RW(LCD_RW),
                 .data(data), .position_reg(position_reg));



endmodule
