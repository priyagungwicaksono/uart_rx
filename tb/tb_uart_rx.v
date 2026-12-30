// Self-checking testbench UART Receiver
// Nama : Priyagung Wicaksono | NIM : 101032400059 | Kelas : TK4805
`timescale 1ns/1ps

module tb_uart_rx;
    localparam CPB    = 434;
    localparam BIT_NS = CPB * 20;     // clock 50 MHz

    reg        clk = 1'b0, rst_n = 1'b0, rx = 1'b1;
    wire [7:0] rx_data;
    wire       rx_valid, frame_err;

    integer errors = 0, checks = 0, before, i;
    integer n_valid = 0, n_ferr = 0;
    reg [7:0] last_data;

    uart_rx #(.CLKS_PER_BIT(CPB)) dut (
        .clk(clk), .rst_n(rst_n), .rx(rx),
        .rx_data(rx_data), .rx_valid(rx_valid), .frame_err(frame_err));

    always #10 clk = ~clk;

    always @(negedge clk) begin
        if (rx_valid)  begin n_valid = n_valid + 1; last_data = rx_data; end
        if (frame_err) n_ferr = n_ferr + 1;
    end

    task check(input cond, input [8*40-1:0] name);
        begin
            checks = checks + 1;
            if (cond !== 1'b1) begin
                errors = errors + 1;
                $display("[FAIL] %0s (t=%0t)", name, $time);
            end
        end
    endtask

    task report(input [8*40-1:0] name);
        $display("[%0s] %0s", (errors == before) ? "PASS" : "FAIL", name);
    endtask

    task send(input [7:0] data, input integer bit_ns, input stop_bit);
        integer k;
        begin
            rx = 1'b0; #(bit_ns);
            for (k = 0; k < 8; k = k + 1) begin rx = data[k]; #(bit_ns); end
            rx = stop_bit; #(bit_ns);
        end
    endtask

    // Kirim satu byte valid, lalu periksa hasilnya
    task expect_byte(input [7:0] data, input integer bit_ns);
        integer v, f;
        begin
            v = n_valid; f = n_ferr;
            send(data, bit_ns, 1'b1);
            check(n_valid == v + 1,   "rx_valid tepat satu kali");
            check(last_data === data, "data diterima benar");
            check(n_ferr == f,        "tanpa frame error");
        end
    endtask

    initial begin
        $dumpfile("uart_rx.vcd");
        $dumpvars(0, tb_uart_rx);
        $display("==============================================");
        $display(" TB UART Receiver");
        $display(" Priyagung Wicaksono - 101032400059 - TK4805");
        $display("==============================================");

        before = errors;
        repeat (5) @(negedge clk);
        check(rx_valid == 0 && frame_err == 0 && rx_data == 0, "output saat reset");
        rst_n = 1;
        #(BIT_NS * 2);
        check(n_valid == 0 && n_ferr == 0, "idle tanpa output");
        report("Reset dan idle");

        before = errors;
        expect_byte(8'h55, BIT_NS);
        expect_byte(8'hA3, BIT_NS);
        report("Byte 0x55 dan 0xA3");

        before = errors;
        expect_byte(8'h00, BIT_NS);
        expect_byte(8'hFF, BIT_NS);
        report("Edge: byte 0x00 dan 0xFF");

        before = errors;
        for (i = 0; i < 256; i = i + 1) expect_byte(i, BIT_NS);
        report("Semua 256 nilai, back-to-back");

        before = errors;
        expect_byte(8'h5A, BIT_NS * 97 / 100);
        expect_byte(8'hC6, BIT_NS * 103 / 100);
        #(BIT_NS);
        report("Toleransi baud -3 dan +3 persen");

        before = errors;
        i = n_valid + n_ferr;
        rx = 0; #(BIT_NS / 4); rx = 1; #(BIT_NS * 12);
        check(n_valid + n_ferr == i, "glitch diabaikan");
        expect_byte(8'h3C, BIT_NS);
        report("Edge: glitch pada start bit");

        before = errors;
        i = n_valid;
        send(8'h81, BIT_NS, 1'b0);
        rx = 1; #(BIT_NS * 2);
        check(n_ferr == 1,  "frame_err satu kali");
        check(n_valid == i, "rx_valid tidak muncul");
        check(rx_data === 8'h3C, "rx_data tidak berubah");
        expect_byte(8'h7E, BIT_NS);
        report("Edge: stop bit salah, lalu pulih");

        before = errors;
        i = n_ferr;
        rx = 0; #(BIT_NS * 30);
        check(n_ferr == i + 1, "break hanya satu frame_err");
        rx = 1; #(BIT_NS * 2);
        expect_byte(8'h42, BIT_NS);
        report("Edge: jalur ditahan LOW (break)");

        before = errors;
        i = n_valid;
        rx = 0; #(BIT_NS * 4);
        rst_n = 0; rx = 1; #(100);
        check(rx_valid == 0 && rx_data == 0, "reset di tengah frame");
        rst_n = 1; #(BIT_NS * 12);
        check(n_valid == i, "frame terpotong dibuang");
        expect_byte(8'h99, BIT_NS);
        report("Reset di tengah penerimaan");

        $display("----------------------------------------------");
        $display(" Total pengecekan: %0d, gagal: %0d", checks, errors);
        if (errors == 0) $display(" HASIL AKHIR: ALL TESTS PASS");
        else             $display(" HASIL AKHIR: FAIL");
        $display(" Priyagung Wicaksono - 101032400059");
        $display("----------------------------------------------");
        $finish;
    end
endmodule
