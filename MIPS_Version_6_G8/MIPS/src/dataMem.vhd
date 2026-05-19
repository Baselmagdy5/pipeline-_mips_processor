-- ============================================================================
-- Data Memory (RAM)
-- ============================================================================
-- Description:
--   128-word × 32-bit RAM for load/store instructions
--   Synchronous write on rising edge, asynchronous read
--   Address is word-aligned (7 bits for 128 words)
-- ============================================================================

LIBRARY ieee;
USE ieee.std_logic_1164.ALL;
USE ieee.numeric_std.ALL;

ENTITY data_memory IS
    PORT(
        clk        : IN  STD_LOGIC;                     -- Clock signal
        write_en   : IN  STD_LOGIC;                     -- Write enable (SW)
        read_en    : IN  STD_LOGIC;                     -- Read enable (LW)
        addr       : IN  STD_LOGIC_VECTOR(6 DOWNTO 0); -- Word address (128 locations)
        data_write : IN  STD_LOGIC_VECTOR(31 DOWNTO 0); -- Data to write
        data_read  : OUT STD_LOGIC_VECTOR(31 DOWNTO 0)  -- Data read output
    );
END ENTITY data_memory;

ARCHITECTURE rtl OF data_memory IS

    -- Memory array: 128 words × 32 bits
    TYPE ram_type IS ARRAY (0 TO 127) OF STD_LOGIC_VECTOR(31 DOWNTO 0);
    
    -- Initialize all memory locations to zero
    SIGNAL memory : ram_type := (OTHERS => (OTHERS => '0'));
    
    -- Integer conversion of address for array indexing
    SIGNAL int_addr : INTEGER;

BEGIN

    -- Convert 7-bit address to integer for memory access
    int_addr <= to_integer(unsigned(addr));

    -- ========================================================================
    -- Synchronous Write Process
    -- ========================================================================
    -- Writes occur on rising clock edge when write_en = '1' (SW instruction)
    -- ========================================================================
    write_process : PROCESS(clk)
    BEGIN
        IF rising_edge(clk) THEN
            IF write_en = '1' THEN
                memory(int_addr) <= data_write;
            END IF;
        END IF;
    END PROCESS write_process;

    -- ========================================================================
    -- Asynchronous Read
    -- ========================================================================
    -- Data available combinationally when read_en = '1' (LW instruction)
    -- Outputs high-Z when not reading
    -- ========================================================================
    data_read <= memory(int_addr) WHEN read_en = '1' ELSE
                 (OTHERS => 'Z');

END ARCHITECTURE rtl;
