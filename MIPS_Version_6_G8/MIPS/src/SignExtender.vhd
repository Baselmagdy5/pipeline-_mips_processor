-- =========================================================
-- Sign Extender
-- Converts a 16-bit signed immediate value
-- into a 32-bit signed value using sign extension
-- =========================================================

library ieee;
use ieee.std_logic_1164.all;

-- ===================== Entity ============================
-- imm_16 : 16-bit input immediate value
-- imm_32 : 32-bit output sign-extended value
-- =========================================================
entity sign_extend is
    port(
        imm_16 : in  std_logic_vector(15 downto 0);  -- 16-bit immediate input
        imm_32 : out std_logic_vector(31 downto 0)   -- 32-bit sign-extended output
    );
end entity sign_extend;

-- =================== Architecture ========================
architecture main of sign_extend is
begin
    -- -----------------------------------------------------
    -- Sign Extension Logic
    -- Copy the most significant bit (sign bit) of imm_16
    -- into the upper 16 bits of imm_32
    --
    -- If imm_16(15) = '0' ? positive number ? extend with zeros
    -- If imm_16(15) = '1' ? negative number ? extend with ones
    -- -----------------------------------------------------
    imm_32 <= (31 downto 16 => imm_16(15)) & imm_16;

end main;
