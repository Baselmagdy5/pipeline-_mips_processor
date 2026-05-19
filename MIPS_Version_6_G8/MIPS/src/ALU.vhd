-- ============================================================================
-- Arithmetic Logic Unit (ALU)
-- Performs arithmetic and logical operations based on 4-bit control signal
-- Operations: AND, OR, ADD, SUB, SLT (Set Less Than)
-- ============================================================================

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity ALU is
    port(
        Operand1    : in  std_logic_vector(31 downto 0);  -- First operand
        Operand2    : in  std_logic_vector(31 downto 0);  -- Second operand
        Alu_control : in  std_logic_vector(3 downto 0);   -- Operation select
        Result      : out std_logic_vector(31 downto 0);  -- ALU result
        Z_Flag      : out std_logic                       -- Zero flag (for branches)
    );
end ALU;

architecture ALU_Arch of ALU is
begin
    
    process(Operand1, Operand2, Alu_control)
        variable tmp : std_logic_vector(31 downto 0);
    begin
        
        -- Default result
        tmp := (others => '0');

        case Alu_control is
            
            when "0000" =>  -- AND
                tmp := Operand1 and Operand2;
            
            when "0001" =>  -- OR
                tmp := Operand1 or Operand2;
            
            when "0010" =>  -- ADD (signed arithmetic)
                tmp := std_logic_vector(signed(Operand1) + signed(Operand2));
            
            when "0110" =>  -- SUB (used for BEQ/BNE comparison)
                tmp := std_logic_vector(signed(Operand1) - signed(Operand2));
            
            when "0111" =>  -- SLT (Set Less Than)
                if signed(Operand1) < signed(Operand2) then
                    tmp := x"00000001";
                else
                    tmp := x"00000000";
                end if;
            
            when others =>  -- Unsupported operation
                tmp := (others => '0');
        
        end case;

        -- Output result
        Result <= tmp;

        -- Zero flag for branch equality detection
        if tmp = x"00000000" then
            Z_Flag <= '1';
        else
            Z_Flag <= '0';
        end if;
        
    end process;
    
end ALU_Arch;
