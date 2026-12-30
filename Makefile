ID = Priyagung Wicaksono - 101032400059 - TK4805

sim:
	iverilog -g2001 -Wall -o sim.vvp src/uart_rx.v tb/tb_uart_rx.v
	vvp sim.vvp

wave: sim
	gtkwave uart_rx.vcd

gds:
	@echo "== $(ID) =="
	librelane openlane/config.json
	@echo "== $(ID) =="

view-gds:
	@echo "== $(ID) =="
	librelane --last-run --flow openinklayout openlane/config.json
.PHONY: sim wave gds view-gds
