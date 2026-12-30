-- SPDX-License-Identifier: GPL-3.0-or-later
-- TRX Apple //e core (T384): a Mockingboard "A" class sound card in slot 4: two 6522 (a2_via6522), two AY-3-8913 (a2_ay8913), no speech chip,
-- no ROM. Written for this project (TREX), no upstream code.
--   $C400-$C47F  VIA 1 (A7 = 0), 16 registers, mirrored; its AY is the left channel      $C480-$C4FF  VIA 2 (A7 = 1); its AY is the right channel
--   port A = the AY's data bus, PB0 = BC1, PB1 = BDIR, PB2 = the AY's /RESET; a pin nobody drives reads 1
--   {BDIR,BC1}: 00 inactive, 01 read, 10 write, 11 latch the address. An access starts when the pair leaves 00: one strobe, one clock wide, so a
--   long write does not hold the envelope in its reset. An address with a high nibble other than 0 selects no register.
-- Clock: the card counts the machine's 1 MHz cycles itself (`fall`: the enable after PHI0 fell, the one in which apple2.vhd ends a bus cycle). It is
-- not CPU_STEP: that one stops while the hard disk card holds the CPU, the timers of a real card do not. A register access needs CPU_STEP.
-- rst = the machine's reset or the card is Off: registers, interrupts and sound are cleared; the timers count on.
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity a2_mb is
  port (
    clk    : in  std_logic;                       -- sys_clk
    ce     : in  std_logic;                       -- the 14M enable
    phi0   : in  std_logic;                       -- PHASE_ZERO
    step   : in  std_logic;                       -- CPU_STEP: the CPU's bus cycle ends
    rst    : in  std_logic;
    sel    : in  std_logic;                       -- $C400-$C4FF
    addr   : in  unsigned(7 downto 0);
    we     : in  std_logic;
    d_in   : in  unsigned(7 downto 0);
    d_out  : out unsigned(7 downto 0);
    irq_n  : out std_logic;
    snd_l  : out unsigned(9 downto 0);            -- the sum of the three voices, 0..765
    snd_r  : out unsigned(9 downto 0)
  );
end entity;

architecture rtl of a2_mb is
  type byte2 is array (0 to 1) of std_logic_vector(7 downto 0);
  type sum2 is array (0 to 1) of unsigned(9 downto 0);
  signal phi0_d     : std_logic := '0';
  signal rise, fall : std_logic;
  signal cs, irq, wen, ren : std_logic_vector(1 downto 0);
  signal q          : byte2;
  signal s          : sum2 := (others => (others => '0'));
begin
  process (clk)
  begin
    if rising_edge(clk) then
      if ce = '1' then phi0_d <= phi0; end if;
    end if;
  end process;
  fall <= ce and phi0_d and not phi0;
  rise <= ce and phi0 and not phi0_d;

  cs(0) <= sel and not addr(7);
  cs(1) <= sel and addr(7);
  d_out <= unsigned(q(1)) when addr(7) = '1' else unsigned(q(0));
  irq_n <= not (irq(0) or irq(1));
  snd_l <= s(0);
  snd_r <= s(1);

  chip : for i in 0 to 1 generate
    signal pao, pat, pbo, pbt, pa, pb, ay_q : std_logic_vector(7 downto 0);
    signal va, vb, vc : std_logic_vector(7 downto 0);
    signal ay_rst     : std_logic;
    signal fn         : std_logic_vector(1 downto 0);
    signal fn_q       : std_logic_vector(1 downto 0) := "00";
    signal valid, rd, st_adr, st_wr : std_logic := '0';
  begin
    wen(i) <= cs(i) and step and we;
    ren(i) <= cs(i) and step and not we;
    via : entity work.a2_via6522
      port map (clock => clk, rising => rise, falling => fall, reset => rst,
                addr => std_logic_vector(addr(3 downto 0)), wen => wen(i), ren => ren(i), data_in => std_logic_vector(d_in), data_out => q(i),
                phi2_ref => open, port_a_o => pao, port_a_t => pat, port_a_i => pa, port_b_o => pbo, port_b_t => pbt, port_b_i => pb,
                ca1_i => '1', ca2_o => open, ca2_i => '1', ca2_t => open, cb1_o => open, cb1_i => '1', cb1_t => open,
                cb2_o => open, cb2_i => '1', cb2_t => open, irq => irq(i));
    -- the pins: the VIA's output bits; on the others the AY while it answers a read, else the pull-ups
    pa <= (pao and pat) or (ay_q and not pat) when rd = '1' else pao or not pat;
    pb <= pbo or not pbt;
    fn <= pb(1 downto 0);
    ay_rst <= rst or not pb(2);

    process (clk)
    begin
      if rising_edge(clk) then
        st_adr <= '0';
        st_wr <= '0';
        if ay_rst = '1' then
          fn_q <= "00"; valid <= '0'; rd <= '0';
        else
          fn_q <= fn;
          if fn /= "01" then rd <= '0'; end if;
          if fn_q = "00" then
            case fn is
              when "11" =>
                if pa(7 downto 4) = "0000" then valid <= '1'; st_adr <= '1'; else valid <= '0'; end if;
              when "10" => st_wr <= valid;
              when "01" => rd <= valid;
              when others => null;
            end case;
          end if;
        end if;
        s(i) <= resize(unsigned(va), 10) + resize(unsigned(vb), 10) + resize(unsigned(vc), 10);
      end if;
    end process;

    ay : entity work.a2_ay8913
      port map (CLK => clk, ENA => fall, RESET_H => ay_rst, I_SEL_L => '1', I_DA => pa, O_DA => ay_q, I_REG => '0',
                busctrl_addr => st_adr, busctrl_we => st_wr, ctrl_aymode => '1',
                port_a_i => x"FF", port_a_o => open, port_b_i => x"FF", port_b_o => open,
                O_AUDIO_A => va, O_AUDIO_B => vb, O_AUDIO_C => vc);
  end generate;
end architecture;
