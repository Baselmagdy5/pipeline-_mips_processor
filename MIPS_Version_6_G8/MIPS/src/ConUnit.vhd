-- ============================================================================
-- MIPS Control Unit (Main Decoder)
-- ============================================================================
-- Description:
--   Decodes 6-bit opcode field from instruction[31:26] and generates all
--   control signals required by the datapath. Works in the ID stage of the
--   5-stage pipeline.

-- Control Signals Summary:
--   RegDst   : Write register select (0=rt for I-type, 1=rd for R-type)
--   ALUSrc   : ALU operand B select (0=register, 1=sign-extended immediate)
--   MemtoReg : Register write data select (0=ALU result, 1=memory read data)
--   RegWrite : Enable writing to register file (1=write, 0=no write)
--   MemRead  : Enable reading from data memory (1=read for LW)
--   MemWrite : Enable writing to data memory (1=write for SW)
--   Branch   : Enable BEQ branch (branch taken when comparison equal)
--   BNE      : Enable BNE branch (branch taken when comparison not equal)
--   Jump     : Enable unconditional jump (1=take jump)
--   ALUOp    : ALU operation type (00=ADD, 01=SUB, 10=R-type/use funct)
-- ============================================================================

library ieee;
use ieee.std_logic_1164.all;

entity MIPS_Control_Unit is
    port(
        -- Input: 6-bit opcode from instruction[31:26]
        Opcode   : in  std_logic_vector(5 downto 0);
        
        -- EX stage control signals
        RegDst   : out std_logic;  -- 0: write to rt (I-type), 1: write to rd (R-type)
        ALUSrc   : out std_logic;  -- 0: ALU operand B from register, 1: from immediate
        ALUOp    : out std_logic_vector(1 downto 0);  -- 00: ADD, 01: SUB, 10: R-type
        
        -- MEM stage control signals
        MemRead  : out std_logic;  -- 1: read from data memory (LW)
        MemWrite : out std_logic;  -- 1: write to data memory (SW)
        Branch   : out std_logic;  -- 1: enable BEQ (branch if zero flag set)
        BNE      : out std_logic;  -- 1: enable BNE (branch if zero flag clear)
        Jump     : out std_logic;  -- 1: unconditional jump
        
        -- WB stage control signals
        MemtoReg : out std_logic;  -- 0: write ALU result, 1: write memory data
        RegWrite : out std_logic   -- 1: enable register file write
    );
end entity MIPS_Control_Unit;

architecture Behavioral of MIPS_Control_Unit is
begin
    
    process(Opcode)
    begin
        
        case Opcode is
            
            -- ================================================================
            -- R-Type Instructions (opcode = 000000)
            -- ================================================================
            -- Format: rd = rs op rt (funct determines operation)
            -- Examples: add, sub, and, or, slt
            -- ================================================================
            when "000000" =>
                RegDst   <= '1';  -- Write to rd
                ALUSrc   <= '0';  -- Use register
                MemtoReg <= '0';  -- Write ALU result
                RegWrite <= '1';
                MemRead  <= '0';
                MemWrite <= '0';
                Branch   <= '0';
                BNE      <= '0';
                Jump     <= '0';
                ALUOp    <= "10"; -- Use funct field

            -- ================================================================
            -- LW: Load Word (opcode = 100011)
            -- ================================================================
            -- Format: rt = Memory[rs + offset]
            -- Example: lw $t0, 100($s0)
            -- ================================================================
            when "100011" =>
                RegDst   <= '0';  -- Write to rt
                ALUSrc   <= '1';  -- Use immediate offset
                MemtoReg <= '1';  -- Write memory data
                RegWrite <= '1';
                MemRead  <= '1';
                MemWrite <= '0';
                Branch   <= '0';
                BNE      <= '0';
                Jump     <= '0';
                ALUOp    <= "00"; -- ADD for address

            -- ================================================================
            -- SW: Store Word (opcode = 101011)
            -- ================================================================
            -- Format: Memory[rs + offset] = rt
            -- Example: sw $t0, 100($s0)
            -- ================================================================
            when "101011" =>
                RegDst   <= '0';
                ALUSrc   <= '1';  -- Use immediate offset
                MemtoReg <= '0';
                RegWrite <= '0';  -- No register write
                MemRead  <= '0';
                MemWrite <= '1';
                Branch   <= '0';
                BNE      <= '0';
                Jump     <= '0';
                ALUOp    <= "00"; -- ADD for address

            -- ================================================================
            -- BEQ: Branch if Equal (opcode = 000100)
            -- ================================================================
            -- Branch if rs == rt (resolved in ID stage, 1-cycle penalty)
            -- Target: PC = PC+4 + (sign_extend(offset) << 2)
            -- ================================================================
            when "000100" =>
                RegDst   <= '0';
                ALUSrc   <= '0';  -- Compare registers
                MemtoReg <= '0';
                RegWrite <= '0';
                MemRead  <= '0';
                MemWrite <= '0';
                Branch   <= '1';
                BNE      <= '0';
                Jump     <= '0';
                ALUOp    <= "01"; -- SUB for comparison

            -- ================================================================
            -- BNE: Branch if Not Equal (opcode = 000101)
            -- ================================================================
            -- Branch if rs != rt (resolved in ID stage, 1-cycle penalty)
            -- Target: PC = PC+4 + (sign_extend(offset) << 2)
            -- ================================================================
            when "000101" =>
                RegDst   <= '0';
                ALUSrc   <= '0';  -- Compare registers
                MemtoReg <= '0';
                RegWrite <= '0';
                MemRead  <= '0';
                MemWrite <= '0';
                Branch   <= '0';
                BNE      <= '1';
                Jump     <= '0';
                ALUOp    <= "01"; -- SUB for comparison

            -- ================================================================
            -- ADDI: Add Immediate (opcode = 001000)
            -- ================================================================
            -- Format: rt = rs + sign_extend(immediate)
            -- Example: addi $t0, $s0, 100
            -- ================================================================
            when "001000" =>
                RegDst   <= '0';  -- Write to rt
                ALUSrc   <= '1';  -- Use immediate
                MemtoReg <= '0';  -- Write ALU result
                RegWrite <= '1';
                MemRead  <= '0';
                MemWrite <= '0';
                Branch   <= '0';
                BNE      <= '0';
                Jump     <= '0';
                ALUOp    <= "00"; -- ADD

            -- ================================================================
            -- J: Jump (opcode = 000010)
            -- ================================================================
            -- PC = {PC+4[31:28], address[25:0], 2'b00}
            -- Resolved in ID stage, 1-cycle penalty
            -- ================================================================
            when "000010" =>
                RegDst   <= '0';
                ALUSrc   <= '0';
                MemtoReg <= '0';
                RegWrite <= '0';
                MemRead  <= '0';
                MemWrite <= '0';
                Branch   <= '0';
                BNE      <= '0';
                Jump     <= '1';
                ALUOp    <= "00";

            -- ================================================================
            -- Default Case: Invalid/Unimplemented Opcode
            -- ================================================================
            -- Treat as NOP to prevent undefined behavior
            -- ================================================================
            when others =>
                RegDst   <= '0';
                ALUSrc   <= '0';
                MemtoReg <= '0';
                RegWrite <= '0';
                MemRead  <= '0';
                MemWrite <= '0';
                Branch   <= '0';
                BNE      <= '0';
                Jump     <= '0';
                ALUOp    <= "00";

        end case;
    end process;
    
end architecture Behavioral;
