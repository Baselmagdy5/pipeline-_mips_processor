-- ============================================================================
-- Shift Left by 2
-- Shifts branch offset and jump address left by 2 bits (multiply by 4)
-- Used for word-aligned address calculation
-- ============================================================================

library ieee;
use ieee.std_logic_1164.all;

-- ===================== Entity =============================
entity shifter_2 is
    port(
        data_from_extender : in  std_logic_vector(31 downto 0);  -- Sign-extended immediate
        data_out_shifted   : out std_logic_vector(31 downto 0)   -- Shifted left by 2
    );
end entity shifter_2;

-- =================== Architecture =========================
architecture main of shifter_2 is
begin
    -- ------------------------------------------------------
    -- Shift Left by 2 (concatenation method)
    -- Take bits [29:0] and append "00" at LSB
    -- Equivalent to multiplying the value by 4
    -- Ensures word-aligned addresses
    -- ------------------------------------------------------
    data_out_shifted <= data_from_extender(29 downto 0) & "00";

end main;
