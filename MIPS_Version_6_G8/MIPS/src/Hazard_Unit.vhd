-- ============================================================================
-- Hazard Detection Unit
-- ============================================================================
-- Description:
--   Detects load-use data hazards that cannot be resolved by forwarding
--   Inserts 1-cycle stall (NOP bubble) when LW result is needed immediately
--   Example: LW $t0, 0($s0)  followed by  ADD $t1, $t0, $t2  (stall needed)
-- ============================================================================

library ieee;
use ieee.std_logic_1164.all;

entity Hazard_Unit is
    port(
        -- From ID/EX pipeline register (instruction in EX stage)
        ID_EX_MemRead  : in std_logic;                      -- Is EX stage doing LW?
        ID_EX_Rt       : in std_logic_vector(4 downto 0);  -- LW destination register
        
        -- From IF/ID pipeline register (instruction in ID stage)
        IF_ID_Rs       : in std_logic_vector(4 downto 0);  -- Source register 1
        IF_ID_Rt       : in std_logic_vector(4 downto 0);  -- Source register 2
        IF_ID_MemWrite : in std_logic;                      -- Is ID stage doing SW?
        
        -- Stall control outputs
        PCWrite        : out std_logic;  -- 0=stall PC, 1=update PC
        IF_ID_Write    : out std_logic;  -- 0=stall IF/ID, 1=update IF/ID
        NOP_Insert     : out std_logic   -- 1=insert NOP in ID/EX
    );
end Hazard_Unit;

architecture Behavioral of Hazard_Unit is
begin
    
    -- ========================================================================
    -- Load-Use Hazard Detection Logic
    -- ========================================================================
    -- Hazard occurs when:
    --   1. Instruction in EX is a load (ID_EX_MemRead='1')
    --   2. Instruction in ID uses the load result (register dependency)
    --   3. The dependent register is not $0 (hardwired zero)
    --
    -- Solution: Stall pipeline for 1 cycle
    --   - Freeze PC (PCWrite='0')
    --   - Freeze IF/ID register (IF_ID_Write='0')
    --   - Insert NOP into ID/EX (NOP_Insert='1')
    -- ========================================================================
    process(ID_EX_MemRead, ID_EX_Rt, IF_ID_Rs, IF_ID_Rt, IF_ID_MemWrite)
    begin
        
        -- Detect load-use hazard
        if (ID_EX_MemRead = '1') and  -- EX stage is doing LW
           ((ID_EX_Rt = IF_ID_Rs) or (ID_EX_Rt = IF_ID_Rt)) and  -- Register match
           (IF_ID_Rs /= "00000" or IF_ID_Rt /= "00000") then     -- Not register $0
            
            -- Stall pipeline for 1 cycle
            PCWrite     <= '0';  -- Freeze PC (re-fetch same instruction)
            IF_ID_Write <= '0';  -- Freeze IF/ID (keep same instruction in ID)
            NOP_Insert  <= '1';  -- Insert NOP bubble into EX stage
            
        else
            -- No hazard: normal operation
            PCWrite     <= '1';  -- Update PC normally
            IF_ID_Write <= '1';  -- Update IF/ID normally
            NOP_Insert  <= '0';  -- No NOP insertion
            
        end if;
        
    end process;
    
end Behavioral;
