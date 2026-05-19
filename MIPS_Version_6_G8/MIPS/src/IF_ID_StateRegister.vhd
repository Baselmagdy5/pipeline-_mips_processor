-- ============================================================================
-- IF/ID Pipeline Register
-- ============================================================================
-- Description:
--   Latches instruction and PC+4 between IF and ID stages
--   Supports flush (branch/jump) and stall (load-use hazard)
--   Flush inserts NOP (0x00000000) for control hazards
-- ============================================================================

library ieee;
use ieee.std_logic_1164.all;

entity IF_ID is
    port(
        clk       : in  std_logic;                      -- Clock signal
        rst       : in  std_logic;                      -- Async reset
        enable    : in  std_logic;                      -- 0=stall, 1=update
        flush     : in  std_logic;                      -- 1=flush (branch/jump taken)
        instr_in  : in  std_logic_vector(31 downto 0); -- Instruction from IF
        pc4_in    : in  std_logic_vector(31 downto 0); -- PC+4 from IF
        instr_out : out std_logic_vector(31 downto 0); -- Instruction to ID
        pc4_out   : out std_logic_vector(31 downto 0)  -- PC+4 to ID
    );
end IF_ID;

architecture Behavioral of IF_ID is
    
    -- Internal pipeline registers
    signal instr_s : std_logic_vector(31 downto 0) := (others => '0');
    signal pc4_s   : std_logic_vector(31 downto 0) := (others => '0');
    
begin
    
    -- ========================================================================
    -- Pipeline Register Update Process
    -- ========================================================================
    -- Priority: 1) Reset  2) Flush (branch/jump)  3) Update  4) Hold (stall)
    -- ========================================================================
    process(clk, rst)
    begin
        if rst = '1' then
            -- Reset: Clear all pipeline data
            instr_s <= (others => '0');
            pc4_s   <= (others => '0');
            
        elsif rising_edge(clk) then
            if flush = '1' then
                -- Flush: Insert NOP bubble (branch/jump taken, 1-cycle penalty)
                instr_s <= (others => '0');  -- NOP = 0x00000000
                pc4_s   <= (others => '0');
                
            elsif enable = '1' then
                -- Normal operation: Latch new values from IF stage
                instr_s <= instr_in;
                pc4_s   <= pc4_in;
                
            end if;
            -- If enable='0' and flush='0': hold current values (stall)
        end if;
    end process;
    
    -- Output pipeline register values to ID stage
    instr_out <= instr_s;
    pc4_out   <= pc4_s;
    
end Behavioral;
