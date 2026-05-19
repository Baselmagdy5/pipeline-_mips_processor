-- ============================================================================
-- Program Counter (PC)
-- ============================================================================
-- Description:
--   32-bit register that holds the address of the current instruction
--   Updates on rising edge when enabled, supports stalling for hazards
--   Reset to address 0x00000000
-- ============================================================================

LIBRARY ieee;
USE ieee.std_logic_1164.ALL;
USE ieee.numeric_std.ALL;

ENTITY program_counter IS
    PORT(
        clk       : IN  STD_LOGIC;                      -- Clock signal
        rst       : IN  STD_LOGIC;                      -- Async reset (active high)
        en        : IN  STD_LOGIC;                      -- Enable (stall when '0')
        new_pc_in : IN  STD_LOGIC_VECTOR(31 DOWNTO 0); -- Next PC value
        pc_out    : OUT STD_LOGIC_VECTOR(31 DOWNTO 0)  -- Current PC value
    );
END ENTITY program_counter;

ARCHITECTURE rtl OF program_counter IS
    
    -- Internal PC register
    SIGNAL pc_reg : STD_LOGIC_VECTOR(31 DOWNTO 0);

BEGIN

    -- ========================================================================
    -- PC Update Process
    -- ========================================================================
    -- Asynchronous reset: PC = 0x00000000
    -- Synchronous update: PC = new_pc_in when enabled
    -- When en='0': PC holds current value (pipeline stall for hazards)
    -- ========================================================================
    pc_update_process : PROCESS(clk, rst)
    BEGIN
        IF rst = '1' THEN
            pc_reg <= (OTHERS => '0');  -- Reset to address 0
        ELSIF rising_edge(clk) THEN
            IF en = '1' THEN
                pc_reg <= new_pc_in;    -- Update to next PC
            END IF;
            -- If en='0': hold current PC (stall)
        END IF;
    END PROCESS pc_update_process;

    -- Output current PC value
    pc_out <= pc_reg;

END ARCHITECTURE rtl;
