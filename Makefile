IVERILOG ?= iverilog
VVP      ?= vvp
RTL      := rtl/lcd_top.v rtl/lcd.v rtl/debounce_explicit.v

.PHONY: all lint sim clean
all: lint sim

# Parse and elaborate the full design (top = lcd_test)
lint:
	$(IVERILOG) -g2005 -Wall -s lcd_test -o sim/lint.vvp $(RTL)

# Self-checking testbench (game core + HD44780 LCD model)
sim:
	$(IVERILOG) -g2005 -Wall -Wno-timescale -o sim/tb.vvp sim/tb_memory_game.v rtl/lcd.v
	$(VVP) -n sim/tb.vvp

clean:
	rm -f sim/*.vvp sim/*.vcd
