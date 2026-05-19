-- ============================================================================
-- 32-bit 4-to-1 Multiplexer
-- ============================================================================
-- Description:
--   Selects one of four 32-bit inputs based on 2-bit select signal
--   Used for forwarding muxes in EX stage (selects ALU operand source)
--   Select encoding: 00=i0 (ID/EX), 01=i1 (MEM/WB), 10=i2 (EX/MEM), 11=i3
-- ============================================================================

library ieee;
use ieee.std_logic_1164.all;
use ieee.std_logic_arith.all;
use ieee.std_logic_unsigned.all;

entity mux32_4to1 is
    port(
        s              : in  std_logic_vector(1 downto 0);  -- 2-bit select signal
        i0, i1, i2, i3 : in  std_logic_vector(31 downto 0); -- Four input options
        q              : out std_logic_vector(31 downto 0)  -- Selected output
    );
end mux32_4to1;

architecture dataflow of mux32_4to1 is
begin
    
    -- Combinational selection using concurrent assignment
    with s select
        q <= i0 when "00",              -- From ID/EX (no forwarding)
             i1 when "01",              -- From MEM/WB forwarding path
             i2 when "10",              -- From EX/MEM forwarding path
             i3 when "11",              -- Reserved (unused in current design)
             (others => '0') when others;  -- Default: output zeros
             
end dataflow;
