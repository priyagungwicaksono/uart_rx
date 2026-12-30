# UART Receiver (RTL sampai GDSII)

Tugas Mandiri Aplikasi Sistem Digital - subsistem UART Command Interface
Priyagung Wicaksono - 101032400059 - TK4805

## Isi
- `src/uart_rx.v` : modul RTL (Verilog-2001), 8N1, 115200 baud pada 50 MHz
- `tb/tb_uart_rx.v` : self-checking testbench
- `quartus/` : proyek Quartus (Cyclone IV E) dan constraint timing
- `openlane/config.json` : konfigurasi LibreLane (sky130, clock 20 ns)
- `gds/` : hasil layout
- `laporan/` : laporan PDF

## Port
| Port | Arah | Lebar | Fungsi |
|---|---|---|---|
| clk | in | 1 | clock 50 MHz |
| rst_n | in | 1 | reset asinkron, aktif LOW |
| rx | in | 1 | jalur serial |
| rx_data | out | 8 | byte diterima |
| rx_valid | out | 1 | pulsa data valid |
| frame_err | out | 1 | pulsa stop bit salah |
