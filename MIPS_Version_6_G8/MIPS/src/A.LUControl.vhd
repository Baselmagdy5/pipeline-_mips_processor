-- ============================================================================
-- ALU Control Unit
-- Generates 4-bit ALU control signal from ALUOp and function field
-- ALU Control Codes: 0000=AND, 0001=OR, 0010=ADD, 0110=SUB, 0111=SLT
-- ============================================================================

library ieee;
use ieee.std_logic_1164.all;

entity ALUControl is
    port(
        funct       : in  std_logic_vector(5 downto 0);  -- Function field (R-type)
        opcode      : in  std_logic_vector(1 downto 0);  -- ALUOp from main control
        alu_control : out std_logic_vector(3 downto 0)   -- ALU operation select
    );
end ALUControl;

architecture ALUControl_Arch of ALUControl is
begin
    
    process(opcode, funct)
    begin
        
        -- ALUOp = 00: I-type (LW/SW) - ADD for address calculation
        if (opcode = "00") then
            alu_control <= "0010";  -- ADD
        
        -- ALUOp = 01: Branch (BEQ/BNE) - SUB for comparison
        elsif (opcode = "01") then
            alu_control <= "0110";  -- SUB
        
        -- ALUOp = 10: R-type - Decode funct field
        elsif (opcode = "10") then
            case funct is
                when "100000" => alu_control <= "0010";  -- ADD
                when "100010" => alu_control <= "0110";  -- SUB
                when "100100" => alu_control <= "0000";  -- AND
                when "100101" => alu_control <= "0001";  -- OR
                when "101010" => alu_control <= "0111";  -- SLT
                when others   => alu_control <= "0010";  -- Default: ADD
            end case;
        
        else
            alu_control <= "0010";  -- Default: ADD
        
        end if;
    
    end process;
    
end ALUControl_Arch;
