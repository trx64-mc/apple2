-- T384 S7: what a machine without a card in slot 4 does, written to a file: every change of the two sound samples with the count of samples, and the
-- machine's trace signature every 100,000 enables. run_mb.sh compares the file with that of the core before the card existed. asm/mboff.s reads
-- $C400-$C4FF and $C0C0 (the floating bus), writes to them, clicks the speaker and has its interrupts enabled.
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use std.textio.all;
use work.a2_tb_pkg.all;

entity tb_a2_mboff is
  generic (DIR : string := "."; N : integer := 1000000);        -- enables to run
end entity;

architecture sim of tb_a2_mboff is
  signal clk, pclk, uclk, mck : std_logic;
  signal rst : std_logic := '1';
  signal app : app_t := APP_IDLE;
  signal ain : app_in_t;
  signal ce_cnt, sig : std_logic_vector(31 downto 0);
  signal al, ar : std_logic_vector(23 downto 0);
begin
  h : entity work.a2_harness
    generic map (AUX_DDR => 1, COLD_CLKS => 20000)
    port map (sys_clk => clk, cpu_clk => pclk, ui_clk => uclk, mclk => mck, sys_rst => rst,
              dma_req_tgl => app.dma_tgl, dma_addr => app.dma_addr, dma_we => app.dma_we, dma_wdata => app.dma_wdata, dma_rom => app.dma_rom,
              dma_done_tgl => ain.dma_done, dma_rdata => ain.dma_rdata,
              cw_we => app.cw_we, cw_re => app.cw_re, cw_addr => app.cw_addr, cw_wdata => app.cw_wdata, cw_rdata => ain.cw_rdata, cw_ack => ain.cw_ack,
              audio_l => al, audio_r => ar, dbg_ce_cnt => ce_cnt, dbg_sig => sig);
  process
  begin
    wait for 300 ns;
    load_hex(DIR & "/mboff.hex", 0, 16384, pclk, app, ain);
    load_hex(DIR & "/chr.hex", 1, 8192, pclk, app, ain);
    cw_wr(pclk, app, ain, 16#0D4#, 0);
    cw_wr(pclk, app, ain, 16#0A3#, 2);                          -- the card Off, its sound on mono
    rst <= '0';
    wait;
  end process;
  process
    file f : text open write_mode is "mboff.txt";
    variable l : line;
    variable last : std_logic_vector(47 downto 0) := (others => 'X');
    variable next_sig : integer := 100000;
    variable changes : integer := 0;
  begin
    loop
      wait until rising_edge(clk);
      if (al & ar) /= last then
        last := al & ar; changes := changes + 1;
        write(l, string'("a ") & integer'image(now / 1 ns) & " " & to_hstring(al) & " " & to_hstring(ar)); writeline(f, l);
      end if;
      if unsigned(ce_cnt) = next_sig then
        write(l, string'("s ") & integer'image(next_sig) & " " & to_hstring(sig)); writeline(f, l);
        next_sig := next_sig + 100000;
        exit when next_sig > N;
      end if;
    end loop;
    report "PASS tb_a2_mboff: " & integer'image(changes) & " sample changes, signature " & to_hstring(sig);
    std.env.stop;
  end process;
end architecture;
