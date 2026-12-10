----------------------------------------------------------------------------------
-- Company: 
-- Engineer: 
-- 
-- Create Date: 12/04/2025 02:21:53 PM
-- Design Name: 
-- Module Name: binary_cache - Behavioral
-- Project Name: 
-- Target Devices: 
-- Tool Versions: 
-- Description: 
-- 
-- Dependencies: 
-- 
-- Revision:
-- Revision 0.01 - File Created
-- Additional Comments:
-- 
----------------------------------------------------------------------------------


library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
library xil_defaultlib;

-- Uncomment the following library declaration if using
-- arithmetic functions with Signed or Unsigned values
use IEEE.NUMERIC_STD.ALL;

-- Uncomment the following library declaration if instantiating
-- any Xilinx leaf cells in this code.
--library UNISIM;
--use UNISIM.VComponents.all;

entity binary_cache is
    generic(
            G_AXI_DATA_WIDTH:   integer	:= 128;
            binary_cache_port2_data_size: integer := 32;
            binary_cache_depth:           integer := 128;
            binary_cache_depth_clogb2:    integer := 7
            --PORT1_ADDR_WIDTH  : integer := binary_cache_depth_clogb2 - 2 -- for 128/32 = 4
            --int_size:                     integer := 32
    );
    port(
        clk: in std_logic;
        rst: in std_logic;
        --port1
        addr1 : in  std_logic_vector((binary_cache_depth_clogb2 - 2) -1 downto 0);
        wr_en1: in  std_logic;
        rd_en1: in  std_logic;
        din1  : in  std_logic_vector(G_AXI_DATA_WIDTH-1 downto 0);
        dout1 : out std_logic_vector(G_AXI_DATA_WIDTH-1 downto 0);
        
        --port2
        addr2 : in  std_logic_vector(binary_cache_depth_clogb2-1 downto 0);
        wr_en2: in  std_logic;
        rd_en2: in  std_logic;
        din2  : in  std_logic_vector(binary_cache_port2_data_size-1 downto 0);
        dout2 : out std_logic_vector(binary_cache_port2_data_size-1 downto 0)
    );
end binary_cache;

--architecture Behavioral of binary_cache is

--type memory is array(0 to binary_cache_depth-1) of std_logic_vector(32-1 downto 0);
--signal mem: memory := (others => (others => '0'));

--constant PORT1_WORD_RATIO  : integer := G_AXI_DATA_WIDTH / 32;  -- = 4
--constant PORT1_DEPTH       : integer := binary_cache_depth / PORT1_WORD_RATIO; -- = 32
--constant PORT1_ADDR_WIDTH  : integer := binary_cache_depth_clogb2 - 2; -- for 128/32 = 4

--begin
--    write_process:process(clk)
--    begin
--        if rising_edge (clk) then
--            if rst ='1' then
--                mem <= (others => (others => '0'));
--            else
--                if    wr_en1 = '1' and wr_en2='0' then
--                    mem(to_integer(unsigned(addr1))*4 + 0) <= din1(31 downto 0)    after 5 ps;
--                    mem(to_integer(unsigned(addr1))*4 + 1) <= din1(63 downto 32)   after 5 ps;
--                    mem(to_integer(unsigned(addr1))*4 + 2) <= din1(95 downto 64)   after 5 ps;
--                    mem(to_integer(unsigned(addr1))*4 + 3) <= din1(127 downto 96)  after 5 ps;
--                elsif wr_en1 = '0' and wr_en2='1' then
--                    mem(to_integer(unsigned(addr2))) <= din2  after 5ps;
--                end if;   
--            end if;
--        end if;  
--    end process;
    
--    read_process:process(clk)
--    begin
--        if rising_edge (clk) then
--            if rst ='1' then
--                dout1 <= (others => '0');
--                dout2 <= (others => '0');
--            else
--                if    rd_en1 = '1' then
--                    dout1(31 downto 0)    <= mem(to_integer(unsigned(addr1))*4 + 0) after 5 ps;
--                    dout1(63 downto 32)   <= mem(to_integer(unsigned(addr1))*4 + 1) after 5 ps;
--                    dout1(95 downto 64)   <= mem(to_integer(unsigned(addr1))*4 + 2) after 5 ps;
--                    dout1(127 downto 96)  <= mem(to_integer(unsigned(addr1))*4 + 3) after 5 ps;
--                --else
--                    --dout1 <= (others => '0');--keep the previous data! Whats the point to make it zero?
--                end if;   
                
--                if    rd_en2 = '1' then
--                    dout2 <= mem(to_integer(unsigned(addr2)))  after 5ps;
--                --else
--                    --dout2 <= (others => '0');--keep the previous data! Whats the point to make it zero?
--                end if;   
--            end if;
--        end if;  
--    end process;
    
--end Behavioral;
architecture Behavioral of binary_cache is

    constant WORD_WIDTH : integer :=
        binary_cache_port2_data_size;

    constant PORT1_WORD_RATIO : integer :=
        G_AXI_DATA_WIDTH / WORD_WIDTH;

    constant PORT1_DEPTH : integer :=
        binary_cache_depth / PORT1_WORD_RATIO;

    constant PORT1_ADDR_WIDTH : integer :=
        binary_cache_depth_clogb2 - 2;

    -- Output data from individual BRAM banks
    type bank_data_array is array (0 to 3)
        of std_logic_vector(WORD_WIDTH-1 downto 0);

    signal bank_dout1 : bank_data_array;
    signal bank_dout2 : bank_data_array;

    -- Row addresses
    signal row_addr1 : integer range 0 to PORT1_DEPTH-1;
    signal row_addr2 : integer range 0 to PORT1_DEPTH-1;

    -- Bank selection for Port 2
    signal bank_sel : integer range 0 to 3;
    signal bank_sel_reg : integer range 0 to 3 := 0;

    -- Write arbitration
    signal write1 : std_logic;
    signal write2 : std_logic;

    -- Read enables
    signal read1 : std_logic;
    signal read2 : std_logic;

    -- Validity of registered outputs
    signal valid_dout1 : std_logic_vector(3 downto 0)
                         := (others => '0');

    signal valid_dout2 : std_logic_vector(3 downto 0)
                         := (others => '0');

begin

    -- The original interface assumes a 4:1 port ratio.
    assert PORT1_WORD_RATIO = 4
        report "Binary cache requires a 4:1 port ratio"
        severity failure;

    assert binary_cache_depth = 2**binary_cache_depth_clogb2
        report "Binary cache depth must match address width"
        severity failure;


    -- ==========================================
    -- Address decoding
    -- ==========================================

    row_addr1 <= to_integer(unsigned(addr1));

    row_addr2 <= to_integer(unsigned(
        addr2(binary_cache_depth_clogb2-1 downto 2)));

    bank_sel <= to_integer(unsigned(addr2(1 downto 0)));


    -- ==========================================
    -- Write arbitration
    -- ==========================================

    -- Preserve original behavior:
    -- If both write enables are high, neither writes.

    write1 <= wr_en1 and not wr_en2 and not rst;
    write2 <= wr_en2 and not wr_en1 and not rst;

    read1 <= rd_en1 and not rst;
    read2 <= rd_en2 and not rst;


    -- ==========================================
    -- Four independent dual-port BRAM banks
    -- ==========================================

    GEN_BANKS : for b in 0 to 3 generate

        type memory_type is array (0 to PORT1_DEPTH-1)
            of std_logic_vector(WORD_WIDTH-1 downto 0);

        shared variable mem : memory_type :=
            (others => (others => '0'));

        attribute ram_style : string;
        attribute ram_style of mem : variable is "block";

        -- One validity bit per memory location
        signal valid_mem : std_logic_vector(
            PORT1_DEPTH-1 downto 0) := (others => '0');

        signal bank_write2 : std_logic;
        signal bank_read2  : std_logic;

    begin

        bank_write2 <= write2 when bank_sel = b else '0';
        bank_read2  <= read2  when bank_sel = b else '0';


        -- ======================================
        -- BRAM Port 1: AXI read/write
        -- ======================================

        process(clk)
        begin
            if rising_edge(clk) then

                -- Read-first behavior
                if read1 = '1' then
                    bank_dout1(b) <= mem(row_addr1);
                end if;

                if write1 = '1' then
                    mem(row_addr1) :=
                        din1((b+1)*WORD_WIDTH-1
                             downto b*WORD_WIDTH);
                end if;

            end if;
        end process;


        -- ======================================
        -- BRAM Port 2: HDC core read/write
        -- ======================================

        process(clk)
        begin
            if rising_edge(clk) then

                -- Read-first behavior
                if bank_read2 = '1' then
                    bank_dout2(b) <= mem(row_addr2);
                end if;

                if bank_write2 = '1' then
                    mem(row_addr2) := din2;
                end if;

            end if;
        end process;


        -- ======================================
        -- Memory validity and reset
        -- ======================================

        process(clk)
        begin
            if rising_edge(clk) then

                if rst = '1' then

                    valid_mem <= (others => '0');

                    valid_dout1(b) <= '0';
                    valid_dout2(b) <= '0';

                else

                    -- Capture validity of the read data
                    if read1 = '1' then
                        valid_dout1(b) <= valid_mem(row_addr1);
                    end if;

                    if bank_read2 = '1' then
                        valid_dout2(b) <= valid_mem(row_addr2);
                    end if;

                    -- Mark written locations as valid
                    if write1 = '1' then
                        valid_mem(row_addr1) <= '1';

                    elsif bank_write2 = '1' then
                        valid_mem(row_addr2) <= '1';

                    end if;

                end if;
            end if;
        end process;


        -- ======================================
        -- Port 1 output
        -- ======================================

        dout1((b+1)*WORD_WIDTH-1 downto b*WORD_WIDTH)
            <= bank_dout1(b)
            when valid_dout1(b) = '1'
            else (others => '0');

    end generate GEN_BANKS;


    -- ==========================================
    -- Register Port 2 bank selection
    -- ==========================================

    process(clk)
    begin
        if rising_edge(clk) then
            if rst = '1' then
                bank_sel_reg <= 0;

            elsif read2 = '1' then
                bank_sel_reg <= bank_sel;

            end if;
        end if;
    end process;


    -- ==========================================
    -- Port 2 output multiplexer
    -- ==========================================

    dout2 <= bank_dout2(bank_sel_reg)
             when valid_dout2(bank_sel_reg) = '1'
             else (others => '0');

end Behavioral;