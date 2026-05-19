-- ============================================================================
-- 32-bit 2-to-1 Multiplexer
-- Selects between two 32-bit inputs (ALUSrc, MemtoReg, etc.)
-- ============================================================================

library ieee;
use ieee.std_logic_1164.all;
use ieee.std_logic_arith.all;
use ieee.std_logic_unsigned.all;

entity mux32 is
    port(
        s      : in  std_logic;                       -- Select signal
        i0, i1 : in  std_logic_vector(31 downto 0);  -- Input options
        q      : out std_logic_vector(31 downto 0)   -- Selected output
    );
end mux32;

architecture main of mux32 is
begin
    
    process(s, i0, i1)
    begin
        
        if s = '0' then
            q <= i0;  -- Select i0 when s='0'
        else
            q <= i1;  -- Select i1 when s='1'
        end if;
        
    end process;
    
end main;
