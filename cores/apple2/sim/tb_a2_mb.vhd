-- T384: the Mockingboard in slot 4 on the whole core (asm/mb.s runs on the machine's CPU). S1 detection, S2 timers and registers, S3 1000 interrupts,
-- S4 the AY-3-8913 behind the 6522, S5 the sides and the pitch, mono, S6 the sum of everything at full volume, S9 Ctrl-Reset, S10 Freeze, the timers while
-- the slot 7 card holds the CPU, and that the card comes and goes only with a cold reset. S7 (card Off = the core without it) is tb_a2_mboff.vhd.
-- The timer rows (cycle 0 = the write of the high counter; IFR read at 9 + 14 x; counter read 13 and 23 cycles after the pass that saw the flag):
--   T1 = N reads FFFF with its flag at cycle N + 2 and N again at N + 3; T2 goes on FFFE, FFFD ...
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.a2_tb_pkg.all;

entity tb_a2_mb is
  generic (DIR : string := ".");
end entity;

architecture sim of tb_a2_mb is
  signal clk, pclk, uclk, mck : std_logic;
  signal rst : std_logic := '1';
  signal halt, creset, restore : std_logic := '0';
  signal app : app_t := APP_IDLE;
  signal ain : app_in_t;
  signal ce_cnt : std_logic_vector(31 downto 0);
  signal al, ar : std_logic_vector(23 downto 0);
  constant RES : integer := 16#310#;
  constant SPK : integer := 341 * 4096;          -- the speaker at rest: plus or minus this (one more below: the low pass rounds down)
  type ints is array (natural range <>) of integer;
begin
  h : entity work.a2_harness
    generic map (AUX_DDR => 1, COLD_CLKS => 20000)
    port map (sys_clk => clk, cpu_clk => pclk, ui_clk => uclk, mclk => mck, sys_rst => rst, halt_req => halt, reset_req => creset, restore => restore,
              dma_req_tgl => app.dma_tgl, dma_addr => app.dma_addr, dma_we => app.dma_we, dma_wdata => app.dma_wdata, dma_rom => app.dma_rom,
              dma_done_tgl => ain.dma_done, dma_rdata => ain.dma_rdata,
              cw_we => app.cw_we, cw_re => app.cw_re, cw_addr => app.cw_addr, cw_wdata => app.cw_wdata, cw_rdata => ain.cw_rdata, cw_ack => ain.cw_ack,
              audio_l => al, audio_r => ar, dbg_ce_cnt => ce_cnt);

  process
    variable bad : integer := 0;
    variable v, w, c0, c1 : integer;
    variable lmin, lmax, rmin, rmax, ldif : integer;
    variable f0, f1 : real;

    procedure chk (ok : in boolean; s : in string) is
    begin
      if ok then report "ok   " & s; else report "BAD  " & s; bad := bad + 1; end if;
    end procedure;
    procedure rd (a : in integer; d : out integer) is begin win_rd(app, ain, '0', a, d); end procedure;
    procedure start (n : in integer) is begin win_wr(app, ain, '0', 16#2F0#, n); end procedure;
    procedure done (n : in integer; ms : in integer) is
      variable q : integer;
    begin
      for k in 1 to ms * 10 loop
        wait for 100 us;
        rd(16#2F0#, q);
        exit when q = 0;
      end loop;
      if q /= 0 then
        report "FAIL tb_a2_mb: command " & integer'image(n) & " does not end";
        std.env.stop;
      end if;
    end procedure;
    procedure cmd (n : in integer; ms : in integer := 20) is begin start(n); done(n, ms); end procedure;
    procedure expect (what : in string; at : in integer; e : in ints) is
      variable q : integer; variable ok : boolean := true;
      variable got : string(1 to 3 * e'length);
      variable x : std_logic_vector(7 downto 0);
    begin
      for i in 0 to e'length - 1 loop
        rd(at + i, q);
        x := std_logic_vector(to_unsigned(q, 8));
        got(3 * i + 1 to 3 * i + 3) := to_hstring(x) & " ";
        if q /= e(e'low + i) then ok := false; end if;
      end loop;
      chk(ok, what & ": " & got);
    end procedure;
    procedure count (n : out integer) is
      variable a, b, a2 : integer;
    begin
      loop
        rd(16#2F3#, a); rd(16#2F2#, b); rd(16#2F3#, a2);
        exit when a = a2;
      end loop;
      n := a * 256 + b;
    end procedure;
    procedure levels (t : in time) is            -- the extremes of both sides, the largest difference between them
      variable l, r : integer; variable e : time;
    begin
      lmin := integer'high; rmin := integer'high; lmax := integer'low; rmax := integer'low; ldif := 0;
      e := now + t;
      while now < e loop
        wait until rising_edge(mck);
        l := to_integer(signed(al)); r := to_integer(signed(ar));
        if l < lmin then lmin := l; end if; if l > lmax then lmax := l; end if;
        if r < rmin then rmin := r; end if; if r > rmax then rmax := r; end if;
        if abs (l - r) > ldif then ldif := abs (l - r); end if;
      end loop;
    end procedure;
    procedure pitch (right : in boolean; f : out real) is
      variable mid, hy, x, n : integer := 0; variable up : boolean := true; variable t0, t1, e : time := 0 ns;
    begin
      levels(4 ms);
      if right then mid := (rmin + rmax) / 2; hy := (rmax - rmin) / 8; else mid := (lmin + lmax) / 2; hy := (lmax - lmin) / 8; end if;
      e := now + 20 ms;
      while now < e loop
        wait until rising_edge(mck);
        if right then x := to_integer(signed(ar)); else x := to_integer(signed(al)); end if;
        if up and x < mid - hy then up := false;
        elsif not up and x > mid + hy then
          up := true; n := n + 1;
          if n = 1 then t0 := now; end if;
          t1 := now;
        end if;
      end loop;
      if n < 2 or hy < 1000 then f := 0.0; else f := real(n - 1) * 1.0e9 / real((t1 - t0) / 1 ns); end if;
    end procedure;
    function near (a, b, tol : real) return boolean is begin return abs (a - b) <= tol * b; end function;
    procedure rows (via : in string; at : in integer) is
    begin
      expect("S2 " & via & " T1 N=0103", at, (16#12#, 16#F7#, 16#00#));
      expect("S2 " & via & " T1 N=0104", at + 3, (16#13#, 16#EB#, 16#00#));
      expect("S2 " & via & " T1 N=0100", at + 6, (16#12#, 16#F1#, 16#00#));
      expect("S2 " & via & " T1 N=00F5", at + 9, (16#11#, 16#E9#, 16#00#));
      expect("S2 " & via & " T2 N=0104", at + 12, (16#13#, 16#E5#, 16#FF#));
      expect("S2 " & via & " T2 N=0103", at + 15, (16#12#, 16#F2#, 16#FF#));
      expect("S2 " & via & " T2 N=00F5", at + 18, (16#11#, 16#F2#, 16#FF#));
    end procedure;
    constant F_CARD : real := 14318181.8 / 14.0 * 65.0 * 14.0 / 912.0;       -- 1.0205 MHz: a line is 65 cycles in 912 enables
    type nops_t is array (0 to 3) of integer;
    constant NOPS : nops_t := (5, 6, 6, 7);
    constant AYR : ints(0 to 15) := (16#FF#, 16#0F#, 16#FF#, 16#0F#, 16#FF#, 16#0F#, 16#1F#, 16#3F#, 16#1F#, 16#1F#, 16#1F#, 16#FF#, 16#FF#, 16#0F#, 16#0E#, 16#0F#);
  begin
    wait for 300 ns;
    load_hex(DIR & "/mb.hex", 0, 16384, pclk, app, ain);
    load_hex(DIR & "/chr.hex", 1, 8192, pclk, app, ain);
    cw_wr(pclk, app, ain, 16#0D4#, 0);
    cw_wr(pclk, app, ain, 16#0A3#, 1);
    cw_rd(pclk, app, ain, 16#0A3#, v);
    chk(v = 1, "SND reads back " & integer'image(v));
    rst <= '0';
    wait for 2 ms;

    cmd(1);
    expect("S1 T1, T2 of VIA 1 and VIA 2 count 8 between two reads", RES, (8, 8, 8, 8));

    cmd(2, 60);
    rows("VIA 1", RES);
    rows("VIA 2", RES + 21);
    expect("S2 T1 N=0007 read every 7 cycles", RES + 42, (4, 6, 255, 1, 3, 5, 7, 0));
    expect("S2 T1 N=0000 read every 7 cycles", RES + 50, (255, 0, 255, 0, 255, 0, 255, 0));
    expect("S2 IER after C0", RES + 58, (0 => 16#C0#));
    for i in 0 to 3 loop
      rd(RES + 59 + i, v); win_rd(app, ain, '1', 16#3F00# + i, w);
      chk((v - w) mod 256 = NOPS(i), "S2 T1 N=" & integer'image(7 + i) & ": the interrupt is taken after " & integer'image((v - w) mod 256) & " NOPs, expected " & integer'image(NOPS(i)));
    end loop;
    expect("S2 STA/STX after CLI: N=6 the interrupt sees 2, N=7 sees 1", RES + 63, (2, 1));
    expect("S2 latch 0 free running: interrupts until the third one disables them; the flag is back after a clear", RES + 65, (3, 16#40#));
    expect("S2 IER after 7F", RES + 67, (0 => 16#80#));

    cmd(3, 90);
    rd(RES, v); rd(RES + 1, w);
    c0 := 65536 - (w * 256 + v) + 65536;
    chk(c0 >= 66006 + 45 and c0 <= 66006 + 62, "S3 the 1000th interrupt reads the time " & integer'image(c0) & " (1000 periods of 66 end at 66006)");
    rd(RES + 2, v); rd(RES + 3, w);
    chk(w * 256 + v = 1000, "S3 interrupts counted " & integer'image(w * 256 + v));

    cmd(4, 60);
    for c in 0 to 1 loop
      expect("S4 AY " & integer'image(c + 1) & " registers 0-15 after FF", RES + c * 19, AYR);
      expect("S4 AY " & integer'image(c + 1) & " address 12: read FF; R2 keeps 55; after /RESET", RES + c * 19 + 16, (16#FF#, 16#55#, 0));
    end loop;

    -- S5
    cmd(5);
    wait for 60 ms;
    pitch(false, f0);
    chk(near(f0, F_CARD / 1024.0, 0.005), "S5 left  tone (period 64)  " & to_string(f0, 1) & " Hz, expected " & to_string(F_CARD / 1024.0, 1));
    levels(4 ms);
    v := lmax - lmin;
    chk(rmax = rmin and v > 1200000, "S5 left  tone: left swing " & integer'image(v) & ", right swing " & integer'image(rmax - rmin));
    cw_wr(pclk, app, ain, 16#0A3#, 3);
    wait for 1 ms;
    levels(4 ms);
    chk(ldif = 0 and near(real(lmax - lmin), real(v) / 2.0, 0.05), "S5 mono: the sides differ by " & integer'image(ldif) & ", swing " & integer'image(lmax - lmin));
    cw_wr(pclk, app, ain, 16#0A3#, 1);
    cmd(6);
    wait for 60 ms;
    pitch(true, f0);
    chk(near(f0, F_CARD / 1600.0, 0.005), "S5 right tone (period 100) " & to_string(f0, 1) & " Hz, expected " & to_string(F_CARD / 1600.0, 1));
    levels(4 ms);
    chk(lmax - lmin < 100000 and rmax - rmin > 1200000, "S5 right tone: left swing (the high pass settles) " & integer'image(lmax - lmin) & ", right swing " & integer'image(rmax - rmin));

    -- S6
    cmd(8);
    wait for 100 ms;
    cmd(13);                                              -- the speaker goes to 1
    start(7); levels(4 ms); done(7, 5);
    chk(lmax > 5300000 and lmax <= 5570576 and rmax > 5300000 and rmax <= 5570576 and lmin >= -SPK - 10 and rmin >= -SPK - 10,
        "S6 six voices and the speaker up: peaks " & integer'image(lmax) & " / " & integer'image(rmax) & " of 8388607");
    wait for 100 ms;
    cmd(13);
    start(8); levels(4 ms); done(8, 5);
    chk(lmin < -5200000 and lmin >= -5570576 and rmin < -5200000 and rmin >= -5570576 and lmax <= SPK + 50000 and rmax <= SPK + 50000,
        "S6 six voices and the speaker down: peaks " & integer'image(lmin) & " / " & integer'image(rmin));

    -- the timers run on while the slot 7 card holds the CPU
    cw_wr(pclk, app, ain, 16#18A#, 255); cw_wr(pclk, app, ain, 16#18B#, 255);
    cw_wr(pclk, app, ain, 16#188#, 1);
    start(12);
    wait for 3 ms;
    cw_rd(pclk, app, ain, 16#180#, v);
    c0 := to_integer(unsigned(ce_cnt));
    cw_wr(pclk, app, ain, 16#186#, 0);
    cw_wr(pclk, app, ain, 16#187#, 1);
    done(12, 5);
    rd(RES, v); rd(RES + 1, w);
    c1 := 65535 - (w * 256 + v);
    chk(c1 > 2900 and c1 < 3300, "S3 T2 counted " & integer'image(c1) & " cycles over a block command that held the CPU for about 3 ms");
    cw_wr(pclk, app, ain, 16#188#, 0);

    -- S10 and S9: a tone and a player's interrupt
    cmd(5);
    cmd(9);
    wait for 60 ms;
    count(c0); wait for 20 ms; count(c1);
    chk(c1 - c0 >= 19 and c1 - c0 <= 21, "S10 interrupts in 20 ms before Freeze: " & integer'image(c1 - c0));
    halt <= '1';
    wait for 200 us;
    c0 := to_integer(unsigned(ce_cnt));
    levels(8 ms);
    chk(lmin = 0 and lmax = 0 and rmin = 0 and rmax = 0 and to_integer(unsigned(ce_cnt)) = c0, "S10 held: sound " & integer'image(lmin) & ".." & integer'image(lmax) & " / " & integer'image(rmin) & ".." & integer'image(rmax));
    halt <= '0';
    wait for 1 ms;
    pitch(false, f1);
    chk(near(f1, F_CARD / 1024.0, 0.005), "S10 after Freeze: the tone " & to_string(f1, 1) & " Hz");
    count(c0); wait for 20 ms; count(c1);
    chk(c1 - c0 >= 19 and c1 - c0 <= 21, "S10 interrupts in 20 ms after Freeze: " & integer'image(c1 - c0));

    cmd(10);
    restore <= '1'; wait for 1 us; restore <= '0';
    wait for 4 ms;
    rd(16#2F4#, v);
    chk(v = 1, "S9 Ctrl-Reset: the program came through its warm start " & integer'image(v) & " time");
    count(c0);
    levels(4 ms);
    count(c1);
    chk(lmin = lmax and rmin = rmax and ldif = 0 and abs lmin <= SPK + 1, "S9 silent: " & integer'image(lmin) & ".." & integer'image(lmax));
    chk(c0 = c1, "S9 no interrupt after it");
    cmd(11);
    expect("S9 T1 latch kept, ACR, PCR, IFR, IER, DDRA, DDRB cleared, ports read FF", RES, (16#34#, 16#02#, 0, 0, 0, 16#80#, 0, 0, 16#FF#, 16#FF#));

    -- the card goes with a cold reset, not before
    cw_wr(pclk, app, ain, 16#0A3#, 0);
    wait for 1 ms;
    restore <= '1'; wait for 1 us; restore <= '0';
    wait for 4 ms;
    cmd(1);
    expect("S7 switched Off, after a Ctrl-Reset only: the card is still there", RES, (8, 8, 8, 8));
    creset <= '1'; wait for 100 ns; creset <= '0';
    wait for 4 ms;
    cmd(1);
    v := 0;
    for i in 0 to 3 loop rd(RES + i, w); if w = 8 then v := v + 1; end if; end loop;
    chk(v = 0, "S7 after the cold reset: " & integer'image(v) & " of 4 timers found");
    cw_wr(pclk, app, ain, 16#0A3#, 1);
    wait for 1 ms;
    cmd(1);
    v := 0;
    for i in 0 to 3 loop rd(RES + i, w); if w = 8 then v := v + 1; end if; end loop;
    chk(v = 0, "S8 switched On while running: " & integer'image(v) & " of 4 timers found before the cold reset");
    creset <= '1'; wait for 100 ns; creset <= '0';
    wait for 4 ms;
    cmd(1);
    expect("S8 after the cold reset the card is there", RES, (8, 8, 8, 8));

    if bad = 0 then report "PASS tb_a2_mb"; else report "FAIL tb_a2_mb " & integer'image(bad) & " differences"; end if;
    std.env.stop;
  end process;
end architecture;
