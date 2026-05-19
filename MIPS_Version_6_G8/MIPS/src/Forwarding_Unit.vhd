-- ============================================================================
-- Forwarding Unit (Data Hazard Resolution)
-- ============================================================================
-- Description:
--   Detects data hazards and generates forwarding control signals
--   Forwards data from EX/MEM or MEM/WB stages to EX stage ALU inputs
--   Resolves RAW (Read-After-Write) hazards without pipeline stalls
--   ForwardA/B encoding: 00=no forward, 01=from MEM/WB, 10=from EX/MEM
-- ============================================================================

library ieee;
use ieee.std_logic_1164.all;

entity Forwarding_Unit is
    port(
        -- Source registers from ID/EX (instruction in EX stage)
        ID_EX_Rs        : in std_logic_vector(4 downto 0);  -- ALU operand A source
        ID_EX_Rt        : in std_logic_vector(4 downto 0);  -- ALU operand B source
        
        -- Destination register from EX/MEM (instruction in MEM stage)
        EX_MEM_Rd       : in std_logic_vector(4 downto 0);  -- Write destination
        EX_MEM_RegWrite : in std_logic;                      -- Will it write?
        
        -- Destination register from MEM/WB (instruction in WB stage)
        MEM_WB_Rd       : in std_logic_vector(4 downto 0);  -- Write destination
        MEM_WB_RegWrite : in std_logic;                      -- Will it write?
        
        -- Forwarding control outputs (2-bit mux selects)
        ForwardA        : out std_logic_vector(1 downto 0);  -- 00=ID/EX, 01=WB, 10=MEM
        ForwardB        : out std_logic_vector(1 downto 0)   -- 00=ID/EX, 01=WB, 10=MEM
    );
end Forwarding_Unit;

architecture Behavioral of Forwarding_Unit is
begin
    
    -- ========================================================================
    -- Forwarding Logic (Combinational)
    -- ========================================================================
    -- Priority: EX/MEM (most recent) > MEM/WB (less recent) > ID/EX (no forward)
    -- Checks for register dependency and ensures destination is not $0
    -- ========================================================================
    process(ID_EX_Rs, ID_EX_Rt, EX_MEM_Rd, EX_MEM_RegWrite, 
            MEM_WB_Rd, MEM_WB_RegWrite)
    begin
        
        -- ====================================================================
        -- ForwardA Logic (for ALU operand A)
        -- ====================================================================
        
        -- EX hazard: instruction in MEM writes to register needed in EX
        if (EX_MEM_RegWrite = '1' and EX_MEM_Rd /= "00000" 
            and EX_MEM_Rd = ID_EX_Rs) then
            ForwardA <= "10";  -- Forward from EX/MEM (most recent)
        
        -- MEM hazard: instruction in WB writes to register needed in EX
        -- Only forward if no EX hazard (EX/MEM has priority)
        elsif (MEM_WB_RegWrite = '1' and MEM_WB_Rd /= "00000"
               and MEM_WB_Rd = ID_EX_Rs) then
            ForwardA <= "01";  -- Forward from MEM/WB
        
        -- No hazard: use register value from ID/EX
        else
            ForwardA <= "00";  -- No forwarding needed
        end if;
        
        -- ====================================================================
        -- ForwardB Logic (for ALU operand B)
        -- ====================================================================
        
        -- EX hazard: instruction in MEM writes to register needed in EX
        if (EX_MEM_RegWrite = '1' and EX_MEM_Rd /= "00000" 
            and EX_MEM_Rd = ID_EX_Rt) then
            ForwardB <= "10";  -- Forward from EX/MEM (most recent)
        
        -- MEM hazard: instruction in WB writes to register needed in EX
        -- Only forward if no EX hazard (EX/MEM has priority)
        elsif (MEM_WB_RegWrite = '1' and MEM_WB_Rd /= "00000"
               and MEM_WB_Rd = ID_EX_Rt) then
            ForwardB <= "01";  -- Forward from MEM/WB
        
        -- No hazard: use register value from ID/EX
        else
            ForwardB <= "00";  -- No forwarding needed
        end if;
        
    end process;
    
end Behavioral;
