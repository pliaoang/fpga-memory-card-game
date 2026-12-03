`timescale 1ns / 1ps
// Self-checking testbench for the memory card game core (rtl/lcd.v).
//
// * The DUT is the game FSMD + LCD driver (`lcd`). Buttons are driven as
//   one-clock ticks, which is exactly what `debounce_explicit` delivers on
//   the board.
// * A small behavioural model of the HD44780-compatible character LCD
//   (4-bit bus, 2 x 40 DDRAM, cursor/display shift) decodes every write,
//   so the test can check the text that would appear on the 16x2 screen.
// * Time compression: on the board one nibble is sent every 2^18 clocks
//   (5.24 ms) and the waits are 1.3 s / 5.4 s. The testbench fast-forwards
//   `count` and `long_cnt` on the falling clock edge so the whole run takes
//   a few hundred thousand cycles. The sequence and content of the LCD
//   writes are unchanged; only the idle time between them is skipped.
//
// Scenarios
//   1. Map 1, cursor wrap-around in both directions, all four pairs -> "Win!"
//   2. Map 3, first pair mismatched -> "Game Over!!!"
//   3. Known issue: opening the same card twice is counted as a match.
//
// Run:  iverilog -g2005 -Wall -o sim/tb.vvp sim/tb_memory_game.v rtl/lcd.v
//       vvp sim/tb.vvp            (add +vcd to dump sim/tb_memory_game.vcd)
module tb_memory_game;

    // ------------------------------------------------------------------
    // DUT
    // ------------------------------------------------------------------
    reg clk = 1'b0, reset = 1'b1;
    reg shift_R = 1'b0, shift_L = 1'b0, enter = 1'b0;
    reg [3:0] map = 4'b0000;
    wire strataflash_ce, LCD_E, LCD_RS, LCD_RW;
    wire [3:0] data;
    wire [2:0] position_reg;

    lcd dut (.clk(clk), .reset(reset), .shift_R(shift_R), .shift_L(shift_L),
             .enter(enter), .map(map), .strataflash_ce(strataflash_ce),
             .LCD_E(LCD_E), .LCD_RS(LCD_RS), .LCD_RW(LCD_RW),
             .data(data), .position_reg(position_reg));

    always #10 clk = ~clk;  // 50 MHz

    // ------------------------------------------------------------------
    // Time compression (see header)
    // ------------------------------------------------------------------
    always @(negedge clk) if (!reset) begin
        if (dut.count[16:0] == 17'd4)
            dut.count = {dut.count[25:17], 17'h1FFF8};
        case (dut.state)
            1, 16: if (dut.long_cnt < 29'h3FF_FFF8)  dut.long_cnt = 29'h3FF_FFF8;  // 2^26 - 8
            3:     if (dut.long_cnt < 29'hFFF_FFF8)  dut.long_cnt = 29'hFFF_FFF8;  // 2^28 - 8
            default: ;
        endcase
    end

    // ------------------------------------------------------------------
    // HD44780-compatible LCD model
    // ------------------------------------------------------------------
    reg  [7:0] ddram [0:127];      // indexed by DDRAM address (0x00-0x27, 0x40-0x67)
    reg  [6:0] ac;                 // address counter = cursor position
    integer    disp_shift;         // display shift (0..39), + = shifted left
    reg        bus8, have_hi, cursor_on, blink_on;
    reg  [3:0] hi_nibble;
    integer    i, errors, n_writes;

    function [6:0] ac_inc(input [6:0] a);   // 2-line mode wraps 0x27 -> 0x40 -> ... 0x67 -> 0x00
        ac_inc = (a == 7'h27) ? 7'h40 : (a == 7'h67) ? 7'h00 : a + 7'd1;
    endfunction
    function [6:0] ac_dec(input [6:0] a);
        ac_dec = (a == 7'h00) ? 7'h67 : (a == 7'h40) ? 7'h27 : a - 7'd1;
    endfunction

    task lcd_reset_model;
        begin
            for (i = 0; i < 128; i = i + 1) ddram[i] = 8'h20;
            ac = 0; disp_shift = 0; bus8 = 1'b1; have_hi = 1'b0;
            cursor_on = 1'b0; blink_on = 1'b0; n_writes = 0;
        end
    endtask

    task lcd_exec(input rs, input [7:0] b);
        begin
            n_writes = n_writes + 1;
            if (rs) begin                               // write data to DDRAM
                ddram[ac] = b; ac = ac_inc(ac);
            end
            else if (b[7]) ac = b[6:0];                 // set DDRAM address
            else if (b[6]) ;                            // set CGRAM address (unused)
            else if (b[5]) begin                        // function set
                bus8 = b[4]; have_hi = 1'b0;
            end
            else if (b[4]) begin                        // cursor / display shift
                if (b[3]) disp_shift = b[2] ? (disp_shift + 39) % 40 : (disp_shift + 1) % 40;
                else      ac = b[2] ? ac_inc(ac) : ac_dec(ac);
            end
            else if (b[3]) begin                        // display on/off control
                cursor_on = b[1]; blink_on = b[0];
            end
            else if (b[2]) ;                            // entry mode (design uses I/D=1, S=0)
            else if (b[1]) begin                        // return home
                ac = 0; disp_shift = 0;
            end
            else if (b[0]) begin                        // clear display
                for (i = 0; i < 128; i = i + 1) ddram[i] = 8'h20;
                ac = 0; disp_shift = 0;
            end
        end
    endtask

    // Data is stable for the whole E-high phase; sample on the rising edge.
    always @(posedge LCD_E) if (!reset && LCD_RW === 1'b0) begin
        if (bus8)
            lcd_exec(LCD_RS, {data, 4'b0000});
        else if (!have_hi) begin
            hi_nibble = data; have_hi = 1'b1;
        end
        else begin
            have_hi = 1'b0;
            lcd_exec(LCD_RS, {hi_nibble, data});
        end
    end

    // Visible 16 characters of a row (0xA0 is a blank glyph in the ROM).
    function [8*16-1:0] row_text(input integer row);
        integer c; reg [7:0] ch;
        begin
            for (c = 0; c < 16; c = c + 1) begin
                ch = ddram[(row ? 64 : 0) + (c + disp_shift) % 40];
                if (ch < 8'h20 || ch > 8'h7E) ch = " ";
                row_text[8*(15-c) +: 8] = ch;
            end
        end
    endfunction

    // ------------------------------------------------------------------
    // Checks
    // ------------------------------------------------------------------
    task check_screen(input [8*16-1:0] e1, input [8*16-1:0] e2, input [8*32-1:0] what);
        reg [8*16-1:0] a1, a2;
        begin
            a1 = row_text(0); a2 = row_text(1);
            if (a1 !== e1 || a2 !== e2) begin
                errors = errors + 1;
                $display("  FAIL %0s: got |%s|%s|  expected |%s|%s|", what, a1, a2, e1, e2);
            end
            else
                $display("  ok   %-28s |%s|", what, a1);
            if (a1 === e1 && a2 === e2)
                $display("       %-28s |%s|", "", a2);
        end
    endtask

    task check_cursor(input integer p);
        reg [6:0] exp_ac;
        begin
            exp_ac = (p < 4) ? p : 7'h40 + p - 4;
            if (ac !== exp_ac || position_reg !== p) begin
                errors = errors + 1;
                $display("  FAIL cursor: card %0d expected (DDRAM 0x%02h), got DDRAM 0x%02h, LEDs %0d",
                         p, exp_ac, ac, position_reg);
            end
            else
                $display("  ok   cursor on card %0d (DDRAM 0x%02h, LEDs %b)", p, ac, position_reg);
        end
    endtask

    // ------------------------------------------------------------------
    // Stimulus helpers
    // ------------------------------------------------------------------
    localparam BTN_R = 0, BTN_L = 1, BTN_ENTER = 2;

    task wait_hub;  // idle in state 5 and no pair check pending
        begin
            wait (dut.state == 5 && dut.open_cnt != 2);
            repeat (3) @(posedge clk);
        end
    endtask

    task press(input integer btn);  // one-clock tick, like debounce_explicit.db_tick
        begin
            wait_hub;
            @(negedge clk);
            case (btn)
                BTN_R: shift_R = 1'b1;
                BTN_L: shift_L = 1'b1;
                default: enter = 1'b1;
            endcase
            @(negedge clk);
            shift_R = 1'b0; shift_L = 1'b0; enter = 1'b0;
            wait (dut.state != 5);
            wait (dut.state == 5 || dut.state >= 12);
        end
    endtask

    task start_game(input [3:0] map_sw);
        begin
            map = 4'b0000; reset = 1'b1;
            repeat (5) @(posedge clk);   // LCD model keeps its state: the design must re-sync it
            @(negedge clk) reset = 1'b0;
            wait (dut.state == 1);
            check_screen("      Game      ", "     Start!!    ", "S0  title screen");
            wait (dut.state == 16);
            check_screen("   Enter Map    ", "   Choice:      ", "S15 map prompt");
            wait (dut.state == 17);
            repeat (10) @(posedge clk);
            map = map_sw;
            wait (dut.state == 3);
        end
    endtask

    // ------------------------------------------------------------------
    // Scenarios
    // ------------------------------------------------------------------
    initial begin
        errors = 0;
        lcd_reset_model;
        if ($test$plusargs("vcd")) begin
            $dumpfile("sim/tb_memory_game.vcd");
            $dumpvars(0, tb_memory_game);
        end

        // ---------------- 1. win path on map 1 ----------------
        $display("\n=== Scenario 1: map 1 (AABB / CCDD), cursor wrap, win ===");
        start_game(4'b1000);
        check_screen("AABB            ", "CCDD            ", "S2  memorise board");
        wait (dut.state == 5);
        check_screen("                ", "                ", "S4  cards hidden");
        if (!(cursor_on && blink_on)) begin
            errors = errors + 1; $display("  FAIL blinking cursor not enabled");
        end
        check_cursor(0);

        press(BTN_L);   check_cursor(7);   // 0 -> 7 : 43 right shifts (state 8)
        press(BTN_R);   check_cursor(0);   // 7 -> 0 : 37 right shifts (state 7)

        press(BTN_ENTER); check_cursor(0);
        press(BTN_R);     press(BTN_ENTER);
        check_screen("AA              ", "                ", "pair A");
        press(BTN_R);     press(BTN_ENTER);
        press(BTN_R);     press(BTN_ENTER);
        check_screen("AABB            ", "                ", "pair B");
        press(BTN_R);   check_cursor(4);   // 3 -> 4 : 37 right shifts
        press(BTN_ENTER);
        press(BTN_L);   check_cursor(3);   // 4 -> 3 : 37 left shifts
        press(BTN_R);   press(BTN_R);   check_cursor(5);
        press(BTN_ENTER);
        check_screen("AABB            ", "CC              ", "pair C");
        press(BTN_R);     press(BTN_ENTER);
        press(BTN_R);     press(BTN_ENTER);
        wait (dut.state == 14);
        check_screen("      Win!      ", "                ", "S13 win message");
        wait (disp_shift == 3);
        check_screen("   Win!         ", "                ", "S14 marquee (3 shifts)");

        // ---------------- 2. game over on map 3 ----------------
        $display("\n=== Scenario 2: map 3 (ABCD / ABCD), mismatch -> game over ===");
        start_game(4'b0010);
        check_screen("ABCD            ", "ABCD            ", "S2  memorise board");
        press(BTN_ENTER);
        press(BTN_R);     press(BTN_ENTER);   // A vs B
        wait (dut.state == 14);
        check_screen("      Game      ", "     Over!!!    ", "S12 game over");

        // ---------------- 3. known issue ----------------
        $display("\n=== Scenario 3: known issue - same card opened twice ===");
        start_game(4'b1000);
        wait (dut.state == 5);
        press(BTN_ENTER); press(BTN_ENTER);   // card 0 twice
        wait_hub;
        if (dut.correct_cnt == 1)
            $display("  note reproduced: opening card 0 twice counts as a matched pair (correct_cnt = 1)");
        else
            $display("  note not reproduced: correct_cnt = %0d", dut.correct_cnt);

        // ---------------- summary ----------------
        $display("\n%0d LCD instructions/characters decoded", n_writes);
        if (errors == 0) $display("PASS: all checks passed");
        else             $display("FAIL: %0d check(s) failed", errors);
        $finish;
    end

    initial begin
        #50_000_000;  // 50 ms of compressed simulation time
        $display("FAIL: timeout (state = %0d)", dut.state);
        $finish;
    end

endmodule
