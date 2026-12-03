# FPGA Memory Card Game — a card-flipping memory game in Verilog on a Spartan-3E, drawn on the 16×2 character LCD

> Course: FPGA System Design (U3027), National Taipei University, Spring 2023 | Individual

**Design notes (PDF):** [docs/report.pdf](docs/report.pdf): hand-drawn FSMD state diagram, the four card layouts and the LCD cursor-addressing notes.

<p align="center">
  <img src="docs/demo.gif" width="560" alt="Finishing map 1 on the Spartan-3E board: AABB / CCDD revealed pair by pair, then the scrolling Win! message">
</p>
<p align="center"><sub>Last pairs of a game on the Spartan-3E Starter Kit, ending with the scrolling “Win!” message (9.5 s clip, also as <a href="docs/demo_clip.mp4">MP4</a>). Full demo video: <i>link to be added</i>.</sub></p>

## Overview

A two-row memory game implemented entirely in RTL: no soft processor, no IP cores. Eight cards (four pairs, letters A–D) sit in a 2 × 4 grid at the left edge of the board's HD44780-compatible 16×2 LCD.

1. The player picks one of four card layouts with the slide switches.
2. The board is shown face up for about 5 s.
3. The cards are hidden. The player moves a blinking cursor with two push buttons and flips cards by pressing the rotary knob.
4. Finding all four pairs shows **Win!**. The first wrong pair shows **Game Over!!!**. Both end in a scrolling marquee.

**Motivation:** practise FSMD (finite-state machine with datapath) design on a real board. The design drives a slow external peripheral at the bit level: it controls a 4-bit LCD bus, meets the controller's timing, and keeps track of DDRAM addresses and cursor movement in hardware.

**My contribution (individual project):** game rules and card layouts, the 18-state game FSMD, the LCD command sequencer, the pin constraints and the on-board demo. The button debouncer is adapted from Listing 6.1 of P. P. Chu, *FPGA Prototyping by Verilog Examples*. For this repository I also added a self-checking testbench with an LCD model ([Verification](#verification)).

## Method

### Architecture

```mermaid
flowchart LR
    BTN["BTN_EAST / BTN_WEST<br/>rotary push"] --> DB["debounce_explicit ×3<br/>(~42 ms, 1-clock tick)"]
    DB --> CORE
    SW["SW3..SW0<br/>(map select)"] --> CORE
    subgraph CORE["lcd: game FSMD + LCD sequencer"]
        FSM["control FSM<br/>18 states"] <--> DP["datapath<br/>board[95:0], cursor, card1/card2,<br/>open_cnt, correct_cnt, timers"]
    end
    CORE -->|"E, RS, RW, D[3:0]"| LCD["16×2 character LCD<br/>(HD44780-compatible)"]
    CORE -->|"cursor index"| LED["LD2..LD0"]
```

`lcd_top.v` (module `lcd_test`) instantiates three debouncers and the game core `lcd.v`. All logic runs on the 50 MHz on-board clock.

### Game FSMD

<p align="center">
  <img src="docs/fsmd_part1.png" width="400" alt="FSMD part 1: title, map choice, show board, wait">
  <img src="docs/fsmd_part2.png" width="400" alt="FSMD part 2: hub state, cursor move, open card, compare, win / game over, marquee">
</p>

| State | Role | What it does | Next |
|---|---|---|---|
| S0 | Title | Initialise the LCD, write `Game` / `Start!!` | S1 |
| S1 | Wait | 2²⁶ clocks ≈ 1.3 s | S15 |
| S15 | Prompt | Write `Enter Map` / `Choice:` | S16 |
| S16 | Wait | ≈ 1.3 s | S17 |
| S17 | Map select | Wait until exactly one of SW3..SW0 is on, load the 96-bit board | S2 |
| S2 | Show board | Write the 4 + 4 cards face up | S3 |
| S3 | Memorise | 2²⁸ clocks ≈ 5.4 s | S4 |
| S4 | Hide | Display on with blinking cursor (`0x0F`), clear display | S5 |
| S5 | Hub | Priority: all pairs found → right → left → enter → pair check | S13 / S6–S11 |
| S6 | Move | One cursor shift (`0x14` right, `0x10` left) | S5 |
| S7 | Change row | 37 cursor shifts (3 ↔ 4, 7 → 0) | S5 |
| S8 | Wrap 0 → 7 | 43 right shifts | S5 |
| S9 / S10 | Open card | Set DDRAM address (`0x80+n` / `0xC0+n−4`), write the letter, shift the cursor back | S5 |
| S11 | Compare | Equal → `correct_cnt + 1` | S5 / S12 |
| S12 | Game over | `Game` / `Over!!!`, written twice across the 40-column DDRAM rows | S14 |
| S13 | Win | `Win!`, written twice | S14 |
| S14 | Marquee | Display shift left (`0x18`) every 2²⁴ clocks ≈ 0.34 s | S14 |

**Board encoding:** each card is stored as the LCD character code it will print: 12 bits = two 6-bit bus words `{RS, RW, D[3:0]}`. Eight cards make a 96-bit `board` register, with card *n* at bits `[(7−n)·12 +: 12]`. Opening a card copies those two words onto the LCD bus. Checking a pair compares the low-nibble word of `card1` and `card2`.

### LCD driver

The LCD is driven over its 4-bit interface. Every display state is a sequence of 6-bit words `code = {RS, RW, D[3:0]}` indexed by a free-running counter:

- `count[24:18]` selects the current nibble, so one nibble is sent every 2¹⁸ clocks (5.24 ms).
- `LCD_E = count[17]`, so E is high for the second half of each slot (2.6 ms) while the data is stable.
- Each screen starts with the 4-bit power-on sequence `3, 3, 3, 2`, then function set `0x28` (4-bit, 2 lines), entry mode `0x06`, display control `0x0C` / `0x0F`, clear `0x01`, and DDRAM addresses `0x80` (row 1) / `0xC0` (row 2).

These delays are far longer than the controller needs (≈ 40 µs per instruction, 1.5 ms for clear), so the busy flag is never read. A full title screen (80 nibbles) takes ≈ 0.42 s.

### Moving the cursor between rows

<p align="center"><img src="docs/lcd_cursor_wrap.png" width="420" alt="LCD DDRAM addresses and the 37 / 43 cursor-shift paths between card positions"></p>

In 2-line mode the DDRAM rows are `0x00–0x27` and `0x40–0x67`. The cursor-shift instruction steps through them in order (`0x27 → 0x40`, `0x67 → 0x00`). The cards sit at `0x00–0x03` and `0x40–0x43`, so a move that crosses rows is a burst of cursor shifts:

| Move | Path | Shifts |
|---|---|---|
| 3 → 4 (right) | `0x03 → 0x27 → 0x40` | 37 |
| 7 → 0 (right) | `0x43 → 0x67 → 0x00` | 37 |
| 4 → 3 (left) | `0x40 → 0x27 → 0x03` | 37 (left) |
| 0 → 7 (left) | `0x00 → 0x27 → 0x40 → 0x43` | 43 (right) |

### Debouncing

`debounce_explicit` is a 4-state FSMD (`zero`, `wait1`, `one`, `wait0`) with a 21-bit down-counter: 2²¹ × 20 ns ≈ 42 ms of stable input is needed before a press is accepted. Each press produces a one-clock `db_tick`, so one press moves the cursor exactly once.

## Results

### On the board

The design was demonstrated on a Digilent Spartan-3E Starter Kit (XC3S500E). The demo plays all four maps through to both the **Win!** and the **Game Over!!!** endings. The cursor position is also shown in binary on LEDs LD2..LD0.

<p align="center"><img src="docs/board_maps.png" width="360" alt="Card position numbering and the four card layouts"></p>

| Switch | Map | Row 1 (cards 0–3) | Row 2 (cards 4–7) |
|---|---|---|---|
| SW3 | Map 1 | `A A B B` | `C C D D` |
| SW2 | Map 2 | `A B B A` | `C D D C` |
| SW1 | Map 3 | `A B C D` | `A B C D` |
| SW0 | Map 4 | `D D A B` | `B A C C` |

### Verification

| Check | Tool | Result |
|---|---|---|
| Parse + elaborate full design (top `lcd_test`) | Icarus Verilog 11.0, `-g2005 -Wall` | Pass, no warnings |
| Parse + elaborate full design | Vivado 2025.1 `xvlog` / `xelab` | Pass |
| Self-checking testbench [`sim/tb_memory_game.v`](sim/tb_memory_game.v) | Icarus Verilog 11.0 | **PASS**: all screen, cursor and LED checks |

The testbench drives the game core with one-clock button ticks, as the debouncers deliver them. It also contains a behavioural model of the HD44780-compatible LCD: the 4-bit bus with nibble pairing and the 8-bit → 4-bit re-sync, the 2 × 40 DDRAM, cursor/display shift and clear. With this model it can check the text that would appear on the 16×2 screen. The waits are time-compressed by fast-forwarding the timing counters. The order and content of the LCD writes are unchanged.

| Scenario | Checked |
|---|---|
| Map 1, full game | Title, map prompt, face-up board, hidden board with blinking cursor. Cursor wrap 0 → 7 → 0 and 3 → 4 → 3 (DDRAM address and LEDs). All four pairs, then **Win!** and the marquee shift. |
| Map 3, wrong pair | A vs B → **Game Over!!!** |
| Map 1, same card twice | Confirms that the RTL counts opening the same card twice as a pair (it does not compare positions) |

```text
=== Scenario 1: map 1 (AABB / CCDD), cursor wrap, win ===
  ok   S2  memorise board           |AABB            |
                                    |CCDD            |
  ok   cursor on card 7 (DDRAM 0x43, LEDs 111)
  ok   cursor on card 0 (DDRAM 0x00, LEDs 000)
  ...
  ok   S13 win message              |      Win!      |
  ok   S14 marquee (3 shifts)       |   Win!         |
=== Scenario 2: map 3 (ABCD / ABCD), mismatch -> game over ===
  ok   S12 game over                |      Game      |
                                    |     Over!!!    |
PASS: all checks passed
```

**Changes from the 2023 source:** comment typos fixed, and one construct made standard-compliant. `{2'h0, direction*4}` uses an unsized constant inside a concatenation; ISE XST accepted it, but IEEE 1364 does not allow it and Icarus rejects it. It is now `{2'h0, direction*4'd4}`, which gives the same value for `direction ∈ {0, 1}`. Line endings were normalised to LF. Logic and constraints are otherwise unchanged.

## Usage

### Controls (Spartan-3E Starter Kit)

| Signal | Board control | Pin |
|---|---|---|
| `shift_R` | BTN_EAST: move cursor right | H13 |
| `shift_L` | BTN_WEST: move cursor left | D18 |
| `enter` | Rotary knob push (ROT_CENTER): flip card | V16 |
| `reset` | BTN_SOUTH: restart (synchronous) | K17 |
| `map[3:0]` | SW3..SW0: choose map (exactly one on) | N17, H18, L14, L13 |
| `position_reg[2:0]` | LD2..LD0: cursor index | E11, E12, F12 |
| LCD | `LCD_E`, `LCD_RS`, `LCD_RW`, `SF_D[11:8]` | M18, L18, L17, M15/P17/R16/R15 |

To play: press **reset**, wait for *Enter Map Choice:*, turn on one map switch, memorise the board, then use the two buttons and the knob push to flip pairs.

### Build for the board

1. Create a Xilinx ISE project (e.g. ISE 14.7) for **XC3S500E-4FG320** (Spartan-3E Starter Kit).
2. Add `rtl/*.v` and `constraints/lcd.ucf`, and set `lcd_test` as the top module.
3. Generate the bitstream and program the board with iMPACT.

`strataflash_ce` has no `LOC` in the UCF; the original build let ISE place it. To drive the StrataFlash chip-enable high on purpose (it shares the LCD data lines), add a `LOC` for SF_CE0 from the board user guide.

### Simulate

Requires [Icarus Verilog](https://steveicarus.github.io/iverilog/).

```bash
make lint   # parse + elaborate the full design
make sim    # run the self-checking testbench (prints PASS / FAIL)
```

Without `make`:

```bash
iverilog -g2005 -Wall -o sim/tb.vvp sim/tb_memory_game.v rtl/lcd.v
vvp -n sim/tb.vvp          # add +vcd to dump sim/tb_memory_game.vcd
```

## Project Structure

```text
fpga-memory-card-game/
├── rtl/
│   ├── lcd_top.v              # top level (module lcd_test): 3 debouncers + game core
│   ├── lcd.v                  # game FSMD + LCD command sequencer (18 states)
│   └── debounce_explicit.v    # FSMD push-button debouncer (~42 ms)
├── constraints/
│   └── lcd.ucf                # Spartan-3E Starter Kit pins, 50 MHz clock constraint
├── sim/
│   └── tb_memory_game.v       # self-checking testbench with an HD44780 LCD model
├── docs/
│   ├── report.pdf             # design notes: FSMD diagram, card maps, LCD addressing
│   ├── fsmd_part1.png         # FSMD state diagram (from the design notes)
│   ├── fsmd_part2.png
│   ├── board_maps.png         # card numbering and the four layouts
│   ├── lcd_cursor_wrap.png    # DDRAM addresses and cross-row cursor paths
│   ├── demo.gif               # 9.5 s clip from the board demo
│   └── demo_clip.mp4
├── Makefile                   # make lint / make sim
└── LICENSE                    # MIT
```
