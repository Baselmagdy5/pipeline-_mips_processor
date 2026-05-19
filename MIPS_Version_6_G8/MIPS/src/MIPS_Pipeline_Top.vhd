-- ============================================================================
-- MIPS 5-Stage Pipelined Processor with Early Branch and Jump Resolution
-- ============================================================================
-- Features:
--   - Data forwarding unit (EX/MEM ? EX, MEM/WB ? EX)
--   - Hazard detection (load-use stalls)
--   - Early branch in ID stage (1-cycle penalty instead of 2)
--   - Early jump in ID stage (1-cycle penalty)
--   - Branch/Jump flush logic (flushes IF/ID on branch/jump taken)
-- Supported Instructions: R-type, I-type, LW, SW, BEQ, BNE, J
--
-- Pipeline Stages:
--   IF  : Instruction Fetch
--   ID  : Instruction Decode + Branch/Jump Resolution
--   EX  : Execute (ALU operations + Forwarding)
--   MEM : Memory Access (Load/Store)
--   WB  : Write Back to Register File
-- ============================================================================

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity MIPS_Pipeline_Top is
    port(
        clk : in std_logic;  -- System clock
        rst : in std_logic   -- Active high reset
    );
end MIPS_Pipeline_Top;

architecture Behavioral of MIPS_Pipeline_Top is

    -- ========================================================================
    -- COMPONENT DECLARATIONS
    -- ========================================================================
    
    -- ============================
    -- Basic Building Blocks
    -- ============================
    component Adder is
        port(A: in std_logic_vector(31 downto 0);
             B: in std_logic_vector(31 downto 0);
             sum: out std_logic_vector(31 downto 0);
             cout:out std_logic);
    end component;

    component mux5 is
        port (s   : in  std_logic;
              i0, i1 : in  std_logic_vector(4 downto 0);
              q   : out   std_logic_vector(4 downto 0));
    end component;

    component mux32 is
        port(s   : in  std_logic;
             i0  : in  std_logic_vector(31 downto 0);
             i1  : in  std_logic_vector(31 downto 0);
             q   : out std_logic_vector(31 downto 0));
    end component;

    component mux32_4to1 is
        port (s    : in  std_logic_vector(1 downto 0);
              i0, i1, i2, i3 : in  std_logic_vector(31 downto 0);
              q    : out std_logic_vector(31 downto 0));
    end component;
	
	component sign_extend is
	    port(imm_16 : in  std_logic_vector(15 downto 0);  
	         imm_32 : out std_logic_vector(31 downto 0)   
	    );
	end component;
	
	component shifter_2 is
    port(
        data_from_extender : in  std_logic_vector(31 downto 0);
        data_out_shifted   : out std_logic_vector(31 downto 0)
    );
	end component;

    -- ============================
    -- Execution Units
    -- ============================
    component ALU is
        port(Operand1 : in std_logic_vector(31 downto 0);
             Operand2 : in std_logic_vector(31 downto 0);
             Alu_control: in std_logic_vector (3 downto 0);
             Result  : out std_logic_vector(31 downto 0);
             Z_Flag    : out std_logic);
    end component;

    component ALUControl is
        port(funct : in std_logic_vector(5 downto 0);
             opcode: in std_logic_vector(1 downto 0);
             alu_control:out std_logic_vector(3 downto 0));
    end component;

    -- ============================
    -- Memory Components
    -- ============================
    component InstructionMemory is
        Port (address     : in  std_logic_vector(31 downto 0);           
              instruction : out std_logic_vector(31 downto 0));
    end component;

    component data_memory IS
        PORT (clk        : IN STD_LOGIC;
              write_en   : IN STD_LOGIC;
              read_en    : IN STD_LOGIC;
              addr       : IN STD_LOGIC_VECTOR(6 DOWNTO 0);
              data_write : IN STD_LOGIC_VECTOR(31 DOWNTO 0);
              data_read  : OUT STD_LOGIC_VECTOR(31 DOWNTO 0));
    END component;

    component program_counter IS
        PORT (clk       : IN STD_LOGIC;
              rst       : IN STD_LOGIC;
              en        : IN STD_LOGIC;
              new_pc_in : IN STD_LOGIC_VECTOR(31 DOWNTO 0);
              pc_out    : OUT STD_LOGIC_VECTOR(31 DOWNTO 0));
    END component;

    component RegisterFile is
        Port (clk       : in  std_logic;
              regWrite  : in  std_logic;
              readReg1  : in  std_logic_vector(4 downto 0);
              readReg2  : in  std_logic_vector(4 downto 0);
              writeReg  : in  std_logic_vector(4 downto 0);
              writeData : in  std_logic_vector(31 downto 0);
              readData1 : out std_logic_vector(31 downto 0);
              readData2 : out std_logic_vector(31 downto 0));
    end component;

    -- ============================
    -- Control Units
    -- ============================
    component MIPS_Control_Unit is
        port (Opcode   : in  std_logic_vector(5 downto 0);
              RegDst   : out std_logic;
              ALUSrc   : out std_logic;
              MemtoReg : out std_logic;
              RegWrite : out std_logic;
              MemRead  : out std_logic;
              MemWrite : out std_logic;
              Branch   : out std_logic;
              BNE      : out std_logic;
              Jump     : out std_logic;
              ALUOp    : out std_logic_vector(1 downto 0));
    end component;

    component Hazard_Unit is
        port (ID_EX_MemRead  : in std_logic;
              ID_EX_Rt       : in std_logic_vector(4 downto 0);
              IF_ID_Rs       : in std_logic_vector(4 downto 0);
              IF_ID_Rt       : in std_logic_vector(4 downto 0);
              IF_ID_MemWrite : in std_logic;
              PCWrite        : out std_logic;
              IF_ID_Write    : out std_logic;
              NOP_Insert     : out std_logic);
    end component;

    component Forwarding_Unit is
        port (ID_EX_Rs        : in std_logic_vector(4 downto 0);
              ID_EX_Rt        : in std_logic_vector(4 downto 0);
              EX_MEM_Rd       : in std_logic_vector(4 downto 0);
              EX_MEM_RegWrite : in std_logic;
              MEM_WB_Rd       : in std_logic_vector(4 downto 0);
              MEM_WB_RegWrite : in std_logic;
              ForwardA        : out std_logic_vector(1 downto 0);
              ForwardB        : out std_logic_vector(1 downto 0));
    end component;

    -- ============================
    -- Pipeline Registers
    -- ============================
    component IF_ID is
        port (clk       : in  std_logic;
              rst       : in  std_logic;
              enable    : in  std_logic;
              flush     : in  std_logic;
              instr_in  : in  std_logic_vector(31 downto 0);
              pc4_in    : in  std_logic_vector(31 downto 0);
              instr_out : out std_logic_vector(31 downto 0);
              pc4_out   : out std_logic_vector(31 downto 0));
    end component;

    component ID_EX is
        port (clk      : in  std_logic;
              rst      : in  std_logic;
              enable   : in  std_logic;
              reg_dst_in     : in  std_logic;
              alu_src_in     : in  std_logic;
              alu_op_in      : in  std_logic_vector(1 downto 0);
              mem_read_in    : in  std_logic;
              mem_write_in   : in  std_logic;
              mem_to_reg_in  : in  std_logic;
              reg_write_in   : in  std_logic;
              read_data1_in  : in  std_logic_vector(31 downto 0);
              read_data2_in  : in  std_logic_vector(31 downto 0);
              imm_ext_in     : in  std_logic_vector(31 downto 0);
              rt_in          : in  std_logic_vector(4 downto 0);
              rd_in          : in  std_logic_vector(4 downto 0);
              rs_in          : in  std_logic_vector(4 downto 0);
              reg_dst_out    : out std_logic;
              alu_src_out    : out std_logic;
              alu_op_out     : out std_logic_vector(1 downto 0);
              mem_read_out   : out std_logic;
              mem_write_out  : out std_logic;
              mem_to_reg_out : out std_logic;
              reg_write_out  : out std_logic;
              read_data1_out : out std_logic_vector(31 downto 0);
              read_data2_out : out std_logic_vector(31 downto 0);
              imm_ext_out    : out std_logic_vector(31 downto 0);
              rt_out         : out std_logic_vector(4 downto 0);
              rd_out         : out std_logic_vector(4 downto 0);
              rs_out         : out std_logic_vector(4 downto 0));
    end component;

    component EX_MEM is
        port (clk          : in  std_logic;
              rst          : in  std_logic;
              enable       : in  std_logic;
              mem_read_in    : in  std_logic;
              mem_write_in   : in  std_logic;
              mem_to_reg_in  : in  std_logic;
              reg_write_in   : in  std_logic;
              alu_result_in  : in  std_logic_vector(31 downto 0);
              write_data_in  : in  std_logic_vector(31 downto 0);
              write_reg_in   : in  std_logic_vector(4 downto 0);
              mem_read_out    : out std_logic;
              mem_write_out   : out std_logic;
              mem_to_reg_out  : out std_logic;
              reg_write_out   : out std_logic;
              alu_result_out  : out std_logic_vector(31 downto 0);
              write_data_out  : out std_logic_vector(31 downto 0);
              write_reg_out   : out std_logic_vector(4 downto 0));
    end component;

    component MEM_WB is
        port (clk            : in  std_logic;
              rst            : in  std_logic;
              enable         : in  std_logic;
              reg_write_in   : in  std_logic;
              mem_to_reg_in  : in  std_logic;
              read_data_in   : in  std_logic_vector(31 downto 0);
              alu_result_in  : in  std_logic_vector(31 downto 0);
              write_reg_in   : in  std_logic_vector(4 downto 0);
              reg_write_out  : out std_logic;
              mem_to_reg_out : out std_logic;
              read_data_out  : out std_logic_vector(31 downto 0);
              alu_result_out : out std_logic_vector(31 downto 0);
              write_reg_out  : out std_logic_vector(4 downto 0));
    end component;

    -- ========================================================================
    -- SIGNAL DECLARATIONS
    -- ========================================================================

    -- ============================
    -- IF Stage Signals
    -- ============================
    signal pc, pc_next, pc_plus4 : std_logic_vector(31 downto 0);
    signal instruction           : std_logic_vector(31 downto 0);

    -- ============================
    -- IF/ID Pipeline Register
    -- ============================
    signal instr_ifid, pc4_ifid : std_logic_vector(31 downto 0);

    -- ============================
    -- ID Stage Signals
    -- ============================
    signal rs_id, rt_id, rd_id : std_logic_vector(4 downto 0);
    signal imm_id              : std_logic_vector(15 downto 0);
    signal imm_ext             : std_logic_vector(31 downto 0);
    signal read_data1, read_data2 : std_logic_vector(31 downto 0);
    signal imm_shifted         : std_logic_vector(31 downto 0);
    
    -- Control signals from main decoder
    signal reg_dst, alu_src, mem_to_reg : std_logic;
    signal reg_write, mem_read, mem_write : std_logic;
    signal branch, bne, jump : std_logic;
    signal alu_op : std_logic_vector(1 downto 0);
    
    -- Early branch resolution in ID
    signal branch_equal      : std_logic;
    signal branch_taken      : std_logic := '0';
    signal branch_target_id  : std_logic_vector(31 downto 0);
    
    -- Early jump resolution in ID
    signal jump_target_id    : std_logic_vector(31 downto 0);
    signal jump_addr_shifted : std_logic_vector(27 downto 0);
    
    -- Control signals after NOP insertion mux
    signal reg_dst_mux, alu_src_mux, mem_to_reg_mux : std_logic;
    signal reg_write_mux, mem_read_mux, mem_write_mux : std_logic;
    signal alu_op_mux : std_logic_vector(1 downto 0);

    -- ============================
    -- ID/EX Pipeline Register
    -- ============================
    signal reg_dst_idex, alu_src_idex : std_logic;
    signal alu_op_idex : std_logic_vector(1 downto 0);
    signal mem_read_idex, mem_write_idex : std_logic;
    signal mem_to_reg_idex, reg_write_idex : std_logic;
    signal read_data1_idex, read_data2_idex : std_logic_vector(31 downto 0);
    signal imm_ext_idex : std_logic_vector(31 downto 0);
    signal rt_idex, rd_idex, rs_idex : std_logic_vector(4 downto 0);

    -- ============================
    -- EX Stage Signals
    -- ============================
    signal alu_result   : std_logic_vector(31 downto 0);
    signal alu_control  : std_logic_vector(3 downto 0);
    signal zero_ex      : std_logic;
    signal ForwardA, ForwardB : std_logic_vector(1 downto 0);
    signal alu_operand1_forwarded : std_logic_vector(31 downto 0);
    signal alu_operand2           : std_logic_vector(31 downto 0);
    signal alu_operand2_final     : std_logic_vector(31 downto 0);
    signal write_reg_ex : std_logic_vector(4 downto 0);

    -- ============================
    -- EX/MEM Pipeline Register
    -- ============================
    signal mem_read_exmem, mem_write_exmem : std_logic;
    signal mem_to_reg_exmem, reg_write_exmem : std_logic;
    signal alu_result_exmem : std_logic_vector(31 downto 0);
    signal write_data_exmem : std_logic_vector(31 downto 0);
    signal write_reg_exmem  : std_logic_vector(4 downto 0);

    -- ============================
    -- MEM Stage Signals
    -- ============================
    signal mem_data_read : std_logic_vector(31 downto 0);

    -- ============================
    -- MEM/WB Pipeline Register
    -- ============================
    signal reg_write_memwb  : std_logic;
    signal mem_to_reg_memwb : std_logic;
    signal read_data_memwb  : std_logic_vector(31 downto 0);
    signal alu_result_memwb : std_logic_vector(31 downto 0);
    signal write_reg_memwb  : std_logic_vector(4 downto 0);

    -- ============================
    -- WB Stage Signals
    -- ============================
    signal write_back_data : std_logic_vector(31 downto 0);

    -- ============================
    -- Hazard Control Signals
    -- ============================
    signal pc_write     : std_logic := '1';   -- PC update enable (0=stall)
    signal enable_ifid  : std_logic := '1';   -- IF/ID register enable
    signal insert_nop   : std_logic := '0';   -- NOP insertion for load-use
    signal flush_ifid   : std_logic := '0';   -- Flush IF/ID on branch/jump
    signal enable_idex  : std_logic := '1';   -- ID/EX register enable
    signal enable_exmem : std_logic := '1';   -- EX/MEM register enable
    signal enable_memwb : std_logic := '1';   -- MEM/WB register enable

begin

    -- ========================================================================
    -- STAGE 1: IF (Instruction Fetch)
    -- ========================================================================
    
    -- Program Counter: holds current instruction address
    PC_Unit : program_counter
        port map (
            clk       => clk,
            rst       => rst,
            en        => pc_write,  -- Disabled on load-use hazard
            new_pc_in => pc_next,
            pc_out    => pc
        );
    
    -- Calculate PC+4 for sequential execution
    PC_Plus4_Adder : Adder
        port map (
            A    => pc,
            B    => x"00000004",
            sum  => pc_plus4,
            cout => open
        );

    -- Fetch instruction from memory
    IMEM : InstructionMemory
        port map (
            address     => pc,
            instruction => instruction
        );

    -- IF/ID Pipeline Register: latches instruction and PC+4
    IFID_Reg : IF_ID
        port map (
            clk       => clk,
            rst       => rst,
            enable    => enable_ifid,  -- Stalled on load-use hazard
            flush     => flush_ifid,   -- Flushed on branch/jump taken
            instr_in  => instruction,
            pc4_in    => pc_plus4,
            instr_out => instr_ifid,
            pc4_out   => pc4_ifid
        );

    -- ========================================================================
    -- STAGE 2: ID (Instruction Decode + Early Branch/Jump Resolution)
    -- ========================================================================
    
    -- Extract instruction fields
    rs_id  <= instr_ifid(25 downto 21);  -- Source register 1
    rt_id  <= instr_ifid(20 downto 16);  -- Source register 2 / destination (I-type)
    rd_id  <= instr_ifid(15 downto 11);  -- Destination register (R-type)
    imm_id <= instr_ifid(15 downto 0);   -- Immediate value

    -- Main Control Unit: generates all control signals
    Control_Unit : MIPS_Control_Unit
        port map (
            Opcode   => instr_ifid(31 downto 26),
            RegDst   => reg_dst,
            ALUSrc   => alu_src,
            MemtoReg => mem_to_reg,
            RegWrite => reg_write,
            MemRead  => mem_read,
            MemWrite => mem_write,
            Branch   => branch,
            BNE      => bne,
            Jump     => jump,
            ALUOp    => alu_op
        );	
		
		

    -- Register File: 32 registers, 2 read ports, 1 write port
    RegFile : RegisterFile
        port map (
            clk       => clk,
            regWrite  => reg_write_memwb,     -- Write from WB stage
            readReg1  => rs_id,
            readReg2  => rt_id,
            writeReg  => write_reg_memwb,     -- Destination from WB
            writeData => write_back_data,     -- Data from WB
            readData1 => read_data1,
            readData2 => read_data2
        );

    -- Sign Extender: 16-bit immediate ? 32-bit signed value
    SignExtender : sign_extend
        port map (
            imm_16 => imm_id,
            imm_32 => imm_ext
        );	   
		
    -- ========================================================================
    -- Early Branch Resolution in ID Stage (1-cycle penalty)
    -- ========================================================================
    
    -- Calculate branch target: PC+4 + (sign_extend(offset) << 2)
	Shifter: shifter_2
    port map (
        data_from_extender => imm_ext,
        data_out_shifted   => imm_shifted
    );

    Branch_Adder : Adder
        port map (
            A    => pc4_ifid,
            B    => imm_shifted,
            sum  => branch_target_id,
            cout => open
        );
    
    -- Compare registers for equality (XOR produces 0 if equal)
    branch_equal <= '1' when (read_data1 xor read_data2) = x"00000000" else '0';
    
    -- Determine if branch should be taken
    branch_taken <= '1' when (branch = '1' AND branch_equal = '1') else  -- BEQ
                    '1' when (bne = '1' AND branch_equal = '0') else      -- BNE
                    '0';

    -- ========================================================================
    -- Jump Resolution in ID Stage (1-cycle penalty)
    -- ========================================================================
    
    -- Create 28-bit jump address (shift left by 2)
    jump_addr_shifted <= instr_ifid(25 downto 0) & "00";
    
    -- Jump target = {PC+4[31:28], instruction[25:0], 2'b00}
    jump_target_id <= pc4_ifid(31 downto 28) & jump_addr_shifted;
    
    -- Flush IF/ID when control hazard occurs
    flush_ifid <= branch_taken OR jump;

    -- ========================================================================
    -- Hazard Detection and Forwarding Units
    -- ========================================================================
    
    -- Hazard Unit: detects load-use hazards, generates stall signals
    Hazard_Unit_inst : Hazard_Unit
        port map (
            ID_EX_MemRead  => mem_read_idex,  -- Is EX doing LW?
            ID_EX_Rt       => rt_idex,        -- LW destination
            IF_ID_Rs       => rs_id,          -- ID stage sources
            IF_ID_Rt       => rt_id,
            IF_ID_MemWrite => mem_write,
            PCWrite        => pc_write,       -- Stall PC
            IF_ID_Write    => enable_ifid,    -- Stall IF/ID
            NOP_Insert     => insert_nop      -- Insert NOP bubble
        );

    -- Forwarding Unit: detects data hazards, generates forwarding controls
    Fwd_Unit : Forwarding_Unit
        port map (
            ID_EX_Rs        => rs_idex,
            ID_EX_Rt        => rt_idex,
            EX_MEM_Rd       => write_reg_exmem,   -- MEM stage destination
            EX_MEM_RegWrite => reg_write_exmem,
            MEM_WB_Rd       => write_reg_memwb,   -- WB stage destination
            MEM_WB_RegWrite => reg_write_memwb,
            ForwardA        => ForwardA,          -- Forward controls
            ForwardB        => ForwardB
        );

    -- ========================================================================
    -- NOP Insertion Mux (for load-use hazards)
    -- ========================================================================
    -- When insert_nop='1', clear all control signals to create NOP bubble
    
    reg_dst_mux    <= '0' when insert_nop = '1' else reg_dst;
    alu_src_mux    <= '0' when insert_nop = '1' else alu_src;
    mem_to_reg_mux <= '0' when insert_nop = '1' else mem_to_reg;
    reg_write_mux  <= '0' when insert_nop = '1' else reg_write;
    mem_read_mux   <= '0' when insert_nop = '1' else mem_read;
    mem_write_mux  <= '0' when insert_nop = '1' else mem_write;
    alu_op_mux     <= "00" when insert_nop = '1' else alu_op;

    -- ID/EX Pipeline Register: latches control signals and data
    IDEX_Reg : ID_EX
        port map (
            clk      => clk,
            rst      => rst,
            enable   => enable_idex,
            -- Control signals (after NOP mux)
            reg_dst_in     => reg_dst_mux,
            alu_src_in     => alu_src_mux,
            alu_op_in      => alu_op_mux,
            mem_read_in    => mem_read_mux,
            mem_write_in   => mem_write_mux,
            mem_to_reg_in  => mem_to_reg_mux,
            reg_write_in   => reg_write_mux,
            -- Data signals
            read_data1_in  => read_data1,
            read_data2_in  => read_data2,
            imm_ext_in     => imm_ext,
            rt_in          => rt_id,
            rd_in          => rd_id,
            rs_in          => rs_id,
            -- Outputs
            reg_dst_out    => reg_dst_idex,
            alu_src_out    => alu_src_idex,
            alu_op_out     => alu_op_idex,
            mem_read_out   => mem_read_idex,
            mem_write_out  => mem_write_idex,
            mem_to_reg_out => mem_to_reg_idex,
            reg_write_out  => reg_write_idex,
            read_data1_out => read_data1_idex,
            read_data2_out => read_data2_idex,
            imm_ext_out    => imm_ext_idex,
            rt_out         => rt_idex,
            rd_out         => rd_idex,
            rs_out         => rs_idex
        );

    -- ========================================================================
    -- STAGE 3: EX (Execute)
    -- ========================================================================

    -- Forwarding Mux for ALU Operand A
    -- 00=from ID/EX, 01=from WB, 10=from MEM
    ForwardA_Mux : mux32_4to1
        port map (
            s  => ForwardA,
            i0 => read_data1_idex,    -- No forwarding
            i1 => write_back_data,    -- Forward from WB
            i2 => alu_result_exmem,   -- Forward from MEM
            i3 => (others => '0'),    -- Unused
            q  => alu_operand1_forwarded
        );

    -- Forwarding Mux for ALU Operand B (before ALUSrc mux)
    ForwardB_Mux : mux32_4to1
        port map (
            s  => ForwardB,
            i0 => read_data2_idex,    -- No forwarding
            i1 => write_back_data,    -- Forward from WB
            i2 => alu_result_exmem,   -- Forward from MEM
            i3 => (others => '0'),    -- Unused
            q  => alu_operand2
        );

    -- ALUSrc Mux: select register or immediate for operand B
    ALUSrc_Mux : mux32
        port map (
            s   => alu_src_idex,
            i0  => alu_operand2,      -- Register (after forwarding)
            i1  => imm_ext_idex,      -- Immediate
            q   => alu_operand2_final
        );

    -- ALU Control: generates 4-bit ALU control from ALUOp and funct
    ALU_Ctrl : ALUControl
        port map (
            opcode      => alu_op_idex,
            funct       => imm_ext_idex(5 downto 0),
            alu_control => alu_control
        );

    -- ALU: performs arithmetic/logic operations
    ALU_Unit : ALU
        port map (
            Operand1    => alu_operand1_forwarded,
            Operand2    => alu_operand2_final,
            Alu_control => alu_control,
            Result      => alu_result,
            Z_Flag      => zero_ex
        );

    -- RegDst Mux: select destination register (rt or rd)
    RegDst_Mux : mux5
        port map (
            s   => reg_dst_idex,
            i0  => rt_idex,  -- I-type destination
            i1  => rd_idex,  -- R-type destination
            q   => write_reg_ex
        );

    -- EX/MEM Pipeline Register: latches ALU result and control signals
    EXMEM_Reg : EX_MEM
        port map (
            clk              => clk,
            rst              => rst,
            enable           => enable_exmem,
            -- Control signals
            mem_read_in      => mem_read_idex,
            mem_write_in     => mem_write_idex,
            mem_to_reg_in    => mem_to_reg_idex,
            reg_write_in     => reg_write_idex,
            -- Data signals
            alu_result_in    => alu_result,
            write_data_in    => alu_operand2,  -- Store data (forwarded)
            write_reg_in     => write_reg_ex,
            -- Outputs
            mem_read_out     => mem_read_exmem,
            mem_write_out    => mem_write_exmem,
            mem_to_reg_out   => mem_to_reg_exmem,
            reg_write_out    => reg_write_exmem,
            alu_result_out   => alu_result_exmem,
            write_data_out   => write_data_exmem,
            write_reg_out    => write_reg_exmem
        );

    -- ========================================================================
    -- STAGE 4: MEM (Memory Access)
    -- ========================================================================
    
    -- Data Memory: 128 words for LW/SW instructions
    DataMem : data_memory
        port map (
            clk        => clk,
            write_en   => mem_write_exmem,
            read_en    => mem_read_exmem,
            addr       => alu_result_exmem(6 downto 0),  -- Word address
            data_write => write_data_exmem,
            data_read  => mem_data_read
        );

    -- MEM/WB Pipeline Register: latches memory data and ALU result
    MEMWB_Reg : MEM_WB
        port map (
            clk            => clk,
            rst            => rst,
            enable         => enable_memwb,
            -- Control signals
            reg_write_in   => reg_write_exmem,
            mem_to_reg_in  => mem_to_reg_exmem,
            -- Data signals
            read_data_in   => mem_data_read,
            alu_result_in  => alu_result_exmem,
            write_reg_in   => write_reg_exmem,
            -- Outputs
            reg_write_out  => reg_write_memwb,
            mem_to_reg_out => mem_to_reg_memwb,
            read_data_out  => read_data_memwb,
            alu_result_out => alu_result_memwb,
            write_reg_out  => write_reg_memwb
        );

    -- ========================================================================
    -- STAGE 5: WB (Write Back)
    -- ========================================================================
    
    -- MemtoReg Mux: select ALU result or memory data for writeback
    WriteBack_Mux : mux32
        port map (
            s   => mem_to_reg_memwb,
            i0  => alu_result_memwb,  -- ALU result (R-type, I-type)
            i1  => read_data_memwb,   -- Memory data (LW)
            q   => write_back_data
        );

    -- ========================================================================
    -- PC Control Logic
    -- ========================================================================
    -- Priority: 1) Stall  2) Jump  3) Branch taken  4) Sequential (PC+4)
    -- Jump penalty: 1 cycle (resolved in ID)
    -- Branch penalty: 1 cycle (resolved in ID)
    -- ========================================================================
    
    pc_next <= pc when pc_write = '0' else                    -- Stall for load-use
               jump_target_id when jump = '1' else            -- Jump (unconditional)
               branch_target_id when branch_taken = '1' else  -- Branch (conditional)
               pc_plus4;                                       -- Sequential

end Behavioral;
