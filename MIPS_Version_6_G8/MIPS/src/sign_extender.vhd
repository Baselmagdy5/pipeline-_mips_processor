library ieee;
use ieee.std_logic_1164.all;
use ieee.std_logic_arith.all;
use ieee.std_logic_unsigned.all;

entity sign_extend is
    port (
        imm_16 : in  std_logic_vector(15 downto 0); 
    
        imm_32 : out std_logic_vector(31 downto 0) 
    );
end sign_extend;

architecture main of sign_extend is
    begin
        imm_32(15 downto 0) <= imm_16;
        imm_32(31 downto 16) <= (others => imm_16(15));
    end main;
