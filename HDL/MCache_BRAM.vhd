-- BRAM-oriented MCache, same entity and I/O interface as original.
-- Important: see accompanying notes for cross-port read/write collision limitation.
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

library xpm;
use xpm.vcomponents.all;

entity MCache_BRAM is
    generic (
        G_PORT1_DATA_WIDTH       : integer := 128;
        G_PORT1_Depth            : integer := 56;
        G_PORT1_Depth_Clog2      : integer := 6;
        G_Segment_size           : integer := 32;
        G_Segment_NUM            : integer := 32;
        G_NUM_Classes            : integer := 7;
        G_Dimentsion             : integer := 1024;
        G_Segments_ADDR_WIDTH    : integer := 5;
        G_LOG2_accumulator_WIDTH : natural := 10
    );
    port (
        clk               : in  std_logic;
        rst               : in  std_logic;
        port1_in_Data     : in  std_logic_vector(G_PORT1_DATA_WIDTH-1 downto 0);
        port1_Addr        : in  std_logic_vector(G_PORT1_Depth_Clog2-1 downto 0);
        port1_wr_en       : in  std_logic;
        port1_rd_en       : in  std_logic;
        port1_out_Data    : out std_logic_vector(G_NUM_Classes*16-1 downto 0);
        port2_out_Data    : out std_logic_vector(G_NUM_Classes*G_Segment_size-1 downto 0);
        port2_Addr        : in  std_logic_vector(G_Segments_ADDR_WIDTH-1 downto 0);
        port2_wr_en       : in  std_logic;
        port2_rd_en       : in  std_logic;
        port2_UPDATE_Data : in  std_logic_vector(G_Segment_size-1 downto 0);
        port2_UPDATE_Addr : in  std_logic_vector(15 downto 0);
        HamDist_inputs    : in  std_logic_vector(G_NUM_Classes*G_LOG2_accumulator_WIDTH-1 downto 0)
    );
end MCache_BRAM;

--architecture Behavioral of MCache_BRAM is
--    constant C_NUM_WORDS_PER_CLASS : integer := G_Dimentsion/G_PORT1_DATA_WIDTH;
--    constant C_BANKS               : integer := G_PORT1_DATA_WIDTH/G_Segment_size;
--    -- This implementation matches the original optimized bit slicing (128/32).
--    constant C_BANK_SEL_BITS       : integer := 2;
--    constant C_WORD_BITS           : integer := G_Segments_ADDR_WIDTH-C_BANK_SEL_BITS;

--    type bank_output_array_t is array (0 to G_NUM_Classes*C_BANKS-1)
--        of std_logic_vector(G_Segment_size-1 downto 0);
--    signal bank_q : bank_output_array_t := (others => (others => '0'));
--    signal seg_select_q : std_logic_vector(C_BANK_SEL_BITS-1 downto 0) := (others => '0');

--    signal p1_word  : integer range 0 to C_NUM_WORDS_PER_CLASS-1;
--    signal p1_class : integer range 0 to G_NUM_Classes-1;
--    signal p1_valid : std_logic;
--    signal p2_word  : integer range 0 to C_NUM_WORDS_PER_CLASS-1;
--    signal p2_class : integer range 0 to G_NUM_Classes-1;
--    signal p2_valid : std_logic;
--    signal p2_bank  : integer range 0 to C_BANKS-1;
--begin
--    assert G_PORT1_DATA_WIDTH=128 and G_Segment_size=32 and C_BANKS=4
--        report "MCache_BRAM requires 128-bit Port1 and 32-bit segments" severity failure;
--    assert G_Dimentsion=1024 and G_Segments_ADDR_WIDTH=5
--        report "MCache_BRAM supports the supplied 1024-bit, 32-segment configuration" severity failure;
--    assert G_PORT1_Depth=G_NUM_Classes*C_NUM_WORDS_PER_CLASS
--        report "Port1 depth mismatch" severity failure;
--    assert G_PORT1_Depth_Clog2=6
--        report "This bank implementation requires six Port1 address bits" severity failure;
--    assert G_LOG2_accumulator_WIDTH <= 16 and G_LOG2_accumulator_WIDTH > 0
--        report "Invalid accumulator width" severity failure;

--    p1_valid <= '1' when unsigned(port1_Addr) < to_unsigned(G_PORT1_Depth, G_PORT1_Depth_Clog2) else '0';
--    p1_class <= to_integer(unsigned(port1_Addr(5 downto 3))) when p1_valid='1' else 0;
--    p1_word  <= to_integer(unsigned(port1_Addr(2 downto 0)));
--    p2_word  <= to_integer(unsigned(port2_Addr(4 downto 2)));
--    p2_bank  <= to_integer(unsigned(port2_Addr(1 downto 0)));
--    p2_valid <= '1' when unsigned(port2_UPDATE_Addr) < to_unsigned(G_NUM_Classes,16) else '0';
--    p2_class <= to_integer(unsigned(port2_UPDATE_Addr)) when p2_valid='1' else 0;

--    process(clk)
--    begin
--        if rising_edge(clk) then
--            if rst='1' then
--                seg_select_q <= (others=>'0');
--            elsif port2_rd_en='1' then
--                seg_select_q <= port2_Addr(1 downto 0);
--            end if;
--        end if;
--    end process;

--    class_gen : for cls in 0 to G_NUM_Classes-1 generate
--        bank_gen : for bank in 0 to C_BANKS-1 generate
--            type ram_t is array (0 to C_NUM_WORDS_PER_CLASS-1)
--                of std_logic_vector(G_Segment_size-1 downto 0);
--            signal ram : ram_t := (others => (others=>'0'));
--            attribute ram_style : string;
--            attribute ram_style of ram : signal is "block";
--            signal we_a, we_b : std_logic;
--        begin
--            -- Writes to distinct addresses are permitted in the same bank.
--            -- When the same segment is written twice, Port2 has priority.
--            we_b <= '1' when rst='0' and port2_wr_en='1' and
--                       p2_valid='1' and p2_class=cls and p2_bank=bank else '0';
--            we_a <= '1' when rst='0' and port1_wr_en='1' and
--                       p1_valid='1' and p1_class=cls and
--                       not (we_b='1' and p1_word=p2_word) else '0';

--            -- RAM port A: refill write. Port1 read output is not externally used.
--            process(clk)
--            begin
--                if rising_edge(clk) then
--                    if we_a='1' then
--                        ram(p1_word) <= port1_in_Data((bank+1)*G_Segment_size-1 downto bank*G_Segment_size);
--                    end if;
--                end if;
--            end process;

--            -- RAM port B: old-data synchronous read and selected-segment write.
--            -- Output reset affects only the output register, not RAM contents.
--            process(clk)
--            begin
--                if rising_edge(clk) then
--                    if rst='1' then
--                        bank_q(cls*C_BANKS+bank) <= (others=>'0');
--                    else
--                        if port2_rd_en='1' then
--                            bank_q(cls*C_BANKS+bank) <= ram(p2_word);
--                        end if;
--                        if we_b='1' then
--                            ram(p2_word) <= port2_UPDATE_Data;
--                        end if;
--                    end if;
--                end if;
--            end process;
--        end generate;

--        port2_out_Data((cls+1)*G_Segment_size-1 downto cls*G_Segment_size) <=
--            bank_q(cls*C_BANKS + to_integer(unsigned(seg_select_q)));

--        port1_out_Data((cls+1)*16-1 downto cls*16) <=
--            (15 downto G_LOG2_accumulator_WIDTH => '0') &
--            HamDist_inputs((cls+1)*G_LOG2_accumulator_WIDTH-1 downto cls*G_LOG2_accumulator_WIDTH);
--    end generate;
--end Behavioral;


architecture Behavioral of MCache_BRAM is

    constant C_NUM_WORDS_PER_CLASS : integer :=
        G_Dimentsion / G_PORT1_DATA_WIDTH;

    -- Two 64-bit banks per class
    constant C_BANKS : integer := 2;

    constant C_BANK_WIDTH : integer :=
        2 * G_Segment_size;

    constant C_ADDR_WIDTH : integer :=
        G_Segments_ADDR_WIDTH - 2;

    constant C_NUM_BYTES : integer :=
        C_BANK_WIDTH / 8;

    constant C_MEMORY_SIZE : integer :=
        C_NUM_WORDS_PER_CLASS * C_BANK_WIDTH;


    type bank_output_array_t is array
        (0 to G_NUM_Classes*C_BANKS-1)
        of std_logic_vector(C_BANK_WIDTH-1 downto 0);

    signal bank_q : bank_output_array_t;

    signal seg_select_q : std_logic_vector(1 downto 0)
        := (others => '0');


    -- Port 1 decoded address
    signal p1_word : std_logic_vector(
        C_ADDR_WIDTH-1 downto 0);

    signal p1_class : integer range 0 to G_NUM_Classes-1;
    signal p1_valid : std_logic;


    -- Port 2 decoded address
    signal p2_word : std_logic_vector(
        C_ADDR_WIDTH-1 downto 0);

    signal p2_class : integer range 0 to G_NUM_Classes-1;
    signal p2_valid : std_logic;

    signal p2_bank : integer range 0 to C_BANKS-1;
    signal p2_half : integer range 0 to 1;


    -- Intermediate signal for VHDL port mapping
    signal ram_read_en : std_logic;


begin

    -- =============================================
    -- Configuration checks
    -- =============================================

    assert G_PORT1_DATA_WIDTH = 128 and
           G_Segment_size = 32
        report "MCache requires 128-bit AXI and 32-bit segments"
        severity failure;

    assert G_Dimentsion = 1024 and
           G_Segments_ADDR_WIDTH = 5
        report "MCache requires D=1024 and 32 segments"
        severity failure;

    assert G_PORT1_Depth =
           G_NUM_Classes*C_NUM_WORDS_PER_CLASS
        report "Port1 depth mismatch"
        severity failure;

    assert G_PORT1_Depth_Clog2 = 6
        report "Port1 address width must be six bits"
        severity failure;

    assert G_LOG2_accumulator_WIDTH <= 16 and
           G_LOG2_accumulator_WIDTH > 0
        report "Invalid accumulator width"
        severity failure;


    -- =============================================
    -- BRAM read enable
    -- =============================================

    -- Use an intermediate signal instead of an
    -- expression directly inside the XPM port map.
    ram_read_en <= port2_rd_en or rst;


    -- =============================================
    -- Port 1 address decoding
    -- =============================================

    p1_valid <= '1' when
        to_integer(unsigned(port1_Addr)) < G_PORT1_Depth
        else '0';

    p1_class <=
        to_integer(unsigned(port1_Addr(5 downto 3)))
        when p1_valid = '1' else 0;

    p1_word <= port1_Addr(2 downto 0);


    -- =============================================
    -- Port 2 address decoding
    -- =============================================

    p2_word <= port2_Addr(4 downto 2);

    -- Segments 0 and 1 -> Bank 0
    -- Segments 2 and 3 -> Bank 1
    p2_bank <=
        to_integer(unsigned(port2_Addr(1 downto 1)));

    -- Select lower or upper 32 bits
    p2_half <=
        to_integer(unsigned(port2_Addr(0 downto 0)));

    p2_valid <= '1' when
        to_integer(unsigned(port2_UPDATE_Addr)) <
        G_NUM_Classes else '0';

    p2_class <=
        to_integer(unsigned(port2_UPDATE_Addr))
        when p2_valid = '1' else 0;


    -- =============================================
    -- Register segment selection
    -- =============================================

    process(clk)
    begin
        if rising_edge(clk) then

            if rst = '1' then
                seg_select_q <= (others => '0');

            elsif port2_rd_en = '1' then
                seg_select_q <= port2_Addr(1 downto 0);

            end if;

        end if;
    end process;


    -- =============================================
    -- Generate class memories
    -- =============================================

    class_gen : for cls in 0 to G_NUM_Classes-1 generate

        bank_gen : for bank in 0 to C_BANKS-1 generate

            signal refill_wr : std_logic;
            signal update_wr : std_logic;

            signal wr_addr : std_logic_vector(
                C_ADDR_WIDTH-1 downto 0);

            signal wr_data : std_logic_vector(
                C_BANK_WIDTH-1 downto 0);

            signal wr_bytes : std_logic_vector(
                C_NUM_BYTES-1 downto 0);

            signal wr_enable : std_logic;

        begin

            -- =====================================
            -- Write request decoding
            -- =====================================

            refill_wr <= '1' when
                rst = '0' and
                port1_wr_en = '1' and
                p1_valid = '1' and
                p1_class = cls
                else '0';

            update_wr <= '1' when
                rst = '0' and
                port2_wr_en = '1' and
                p2_valid = '1' and
                p2_class = cls and
                p2_bank = bank
                else '0';

            wr_enable <= refill_wr or update_wr;


            -- =====================================
            -- Write arbitration and byte enables
            -- =====================================

            process(
                refill_wr,
                update_wr,
                p1_word,
                p2_word,
                p2_half,
                port1_in_Data,
                port2_UPDATE_Data
            )

                variable v_data : std_logic_vector(
                    C_BANK_WIDTH-1 downto 0);

                variable v_bytes : std_logic_vector(
                    C_NUM_BYTES-1 downto 0);

                variable v_addr : std_logic_vector(
                    C_ADDR_WIDTH-1 downto 0);

            begin

                -- Default assignments
                v_data  := (others => '0');
                v_bytes := (others => '0');
                v_addr  := (others => '0');


                -- Port 1 writes all 64 bits
                if refill_wr = '1' then

                    v_addr := p1_word;

                    v_data :=
                        port1_in_Data(
                            (bank+1)*C_BANK_WIDTH-1
                            downto bank*C_BANK_WIDTH);

                    v_bytes := (others => '1');

                end if;


                -- Port 2 writes one 32-bit segment
                if update_wr = '1' then

                    -- Different row:
                    -- Port 2 has priority.
                    --
                    -- Same row:
                    -- Merge the two write operations.

                    if refill_wr = '0' or
                       p1_word /= p2_word then

                        v_data  := (others => '0');
                        v_bytes := (others => '0');

                    end if;

                    v_addr := p2_word;


                    -- Lower 32-bit segment
                    if p2_half = 0 then

                        v_data(31 downto 0) :=
                            port2_UPDATE_Data;

                        v_bytes(3 downto 0) :=
                            (others => '1');


                    -- Upper 32-bit segment
                    else

                        v_data(63 downto 32) :=
                            port2_UPDATE_Data;

                        v_bytes(7 downto 4) :=
                            (others => '1');

                    end if;

                end if;


                -- BRAM write signals
                wr_addr  <= v_addr;
                wr_data  <= v_data;
                wr_bytes <= v_bytes;

            end process;


            -- =====================================
            -- Detect unsupported write collisions
            -- =====================================

            -- synthesis translate_off

            process(clk)
            begin
                if rising_edge(clk) then

                    assert not (
                        refill_wr = '1' and
                        update_wr = '1' and
                        p1_word /= p2_word
                    )
                    report
                        "MCache: simultaneous writes to " &
                        "different rows of the same bank"
                    severity failure;

                end if;
            end process;

            -- synthesis translate_on


            -- =====================================
            -- 64-bit Simple Dual-Port BRAM
            -- =====================================

            ram_inst : xpm_memory_sdpram
                generic map (

                    ADDR_WIDTH_A        => C_ADDR_WIDTH,
                    ADDR_WIDTH_B        => C_ADDR_WIDTH,

                    BYTE_WRITE_WIDTH_A  => 8,

                    CLOCKING_MODE       => "common_clock",

                    ECC_MODE            => "no_ecc",

                    MEMORY_INIT_FILE    => "none",
                    MEMORY_INIT_PARAM   => "0",

                    MEMORY_OPTIMIZATION => "true",
                    MEMORY_PRIMITIVE    => "block",
                    MEMORY_SIZE         => C_MEMORY_SIZE,

                    READ_DATA_WIDTH_B   => C_BANK_WIDTH,
                    READ_LATENCY_B      => 1,
                    READ_RESET_VALUE_B  => "0",

                    RST_MODE_B          => "SYNC",

                    USE_MEM_INIT        => 1,
                    WRITE_DATA_WIDTH_A  => C_BANK_WIDTH,

                    WRITE_MODE_B        => "read_first"

                )
                port map (

                    clka           => clk,
                    clkb           => clk,

                    -- Write port
                    ena            => wr_enable,
                    addra          => wr_addr,
                    dina           => wr_data,
                    wea            => wr_bytes,

                    -- Read port: corrected connection
                    enb            => ram_read_en,
                    addrb          => p2_word,

                    doutb          =>
                        bank_q(cls*C_BANKS+bank),

                    rstb           => rst,
                    regceb         => '1',

                    sleep          => '0',

                    injectsbiterra => '0',
                    injectdbiterra => '0',

                    sbiterrb       => open,
                    dbiterrb       => open

                );

        end generate bank_gen;


        -- =========================================
        -- Port 2: select one 32-bit segment
        -- =========================================

        with seg_select_q select

            port2_out_Data(
                (cls+1)*G_Segment_size-1
                downto cls*G_Segment_size
            ) <=

                bank_q(cls*C_BANKS)(31 downto 0)
                    when "00",

                bank_q(cls*C_BANKS)(63 downto 32)
                    when "01",

                bank_q(cls*C_BANKS+1)(31 downto 0)
                    when "10",

                bank_q(cls*C_BANKS+1)(63 downto 32)
                    when others;


        -- =========================================
        -- Port 1: Hamming distance output
        -- =========================================

        port1_out_Data(
            (cls+1)*16-1 downto cls*16
        ) <=
            std_logic_vector(
                resize(
                    unsigned(
                        HamDist_inputs(
                            (cls+1)*G_LOG2_accumulator_WIDTH-1
                            downto cls*G_LOG2_accumulator_WIDTH
                        )
                    ),
                    16
                )
            );

    end generate class_gen;

end Behavioral;
