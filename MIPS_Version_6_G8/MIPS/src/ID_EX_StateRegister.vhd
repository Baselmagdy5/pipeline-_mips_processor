-- ============================================================================
-- ID/EX Pipeline Register
-- ============================================================================
-- Description:
--   Latches control signals and data between ID and EX stages
--   No branch signals (branch resolved early in ID stage)
--   Control signals propagate to EX, MEM, and WB stages
-- ============================================================================

library ieee;
use ieee.std_logic_1164.all;

entity ID_EX is
    port(
        clk    : in  std_logic;  -- Clock signal
        rst    : in  std_logic;  -- Async reset
        enable : in  std_logic;  -- 0=stall, 1=update
        
        -- EX stage control signals
        reg_dst_in     : in  std_logic;                      -- Register destination select
        alu_src_in     : in  std_logic;                      -- ALU source select
        alu_op_in      : in  std_logic_vector(1 downto 0);  -- ALU operation
        
        -- MEM stage control signals
        mem_read_in    : in  std_logic;  -- Memory read enable
        mem_write_in   : in  std_logic;  -- Memory write enable
        
        -- WB stage control signals
        mem_to_reg_in  : in  std_logic;  -- Memory to register select
        reg_write_in   : in  std_logic;  -- Register write enable
        
        -- Data signals from ID stage
        read_data1_in  : in  std_logic_vector(31 downto 0);  -- rs register value
        read_data2_in  : in  std_logic_vector(31 downto 0);  -- rt register value
        imm_ext_in     : in  std_logic_vector(31 downto 0);  -- Sign-extended immediate
        
        -- Register addresses for forwarding and destination
        rt_in          : in  std_logic_vector(4 downto 0);  -- rt field [20:16]
        rd_in          : in  std_logic_vector(4 downto 0);  -- rd field [15:11]
        rs_in          : in  std_logic_vector(4 downto 0);  -- rs field [25:21]
        
        -- Outputs to EX stage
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
        rs_out         : out std_logic_vector(4 downto 0)
    );
end ID_EX;

architecture Behavioral of ID_EX is
    
    -- Internal pipeline registers
    signal reg_dst_s     : std_logic := '0';
    signal alu_src_s     : std_logic := '0';
    signal alu_op_s      : std_logic_vector(1 downto 0) := (others => '0');
    signal mem_read_s    : std_logic := '0';
    signal mem_write_s   : std_logic := '0';
    signal mem_to_reg_s  : std_logic := '0';
    signal reg_write_s   : std_logic := '0';
    signal read_data1_s  : std_logic_vector(31 downto 0) := (others => '0');
    signal read_data2_s  : std_logic_vector(31 downto 0) := (others => '0');
    signal imm_ext_s     : std_logic_vector(31 downto 0) := (others => '0');
    signal rt_s          : std_logic_vector(4 downto 0) := (others => '0');
    signal rd_s          : std_logic_vector(4 downto 0) := (others => '0');
    signal rs_s          : std_logic_vector(4 downto 0) := (others => '0');
    
begin
    
    -- ========================================================================
    -- Pipeline Register Update Process
    -- ========================================================================
    process(clk, rst)
    begin
        if rst = '1' then
            -- Reset: Insert NOP bubble (clear all control signals)
            reg_dst_s     <= '0';
            alu_src_s     <= '0';
            alu_op_s      <= (others => '0');
            mem_read_s    <= '0';
            mem_write_s   <= '0';
            mem_to_reg_s  <= '0';
            reg_write_s   <= '0';  -- No register write = NOP
            read_data1_s  <= (others => '0');
            read_data2_s  <= (others => '0');
            imm_ext_s     <= (others => '0');
            rt_s          <= (others => '0');
            rd_s          <= (others => '0');
            rs_s          <= (others => '0');
            
        elsif rising_edge(clk) then
            if enable = '1' then
                -- Latch all inputs from ID stage
                reg_dst_s     <= reg_dst_in;
                alu_src_s     <= alu_src_in;
                alu_op_s      <= alu_op_in;
                mem_read_s    <= mem_read_in;
                mem_write_s   <= mem_write_in;
                mem_to_reg_s  <= mem_to_reg_in;
                reg_write_s   <= reg_write_in;
                read_data1_s  <= read_data1_in;
                read_data2_s  <= read_data2_in;
                imm_ext_s     <= imm_ext_in;
                rt_s          <= rt_in;
                rd_s          <= rd_in;
                rs_s          <= rs_in;
            end if;
            -- If enable='0': hold current values (stall)
        end if;
    end process;
    
    -- Output pipeline register values to EX stage
    reg_dst_out    <= reg_dst_s;
    alu_src_out    <= alu_src_s;
    alu_op_out     <= alu_op_s;
    mem_read_out   <= mem_read_s;
    mem_write_out  <= mem_write_s;
    mem_to_reg_out <= mem_to_reg_s;
    reg_write_out  <= reg_write_s;
    read_data1_out <= read_data1_s;
    read_data2_out <= read_data2_s;
    imm_ext_out    <= imm_ext_s;
    rt_out         <= rt_s;
    rd_out         <= rd_s;
    rs_out         <= rs_s;
    
end Behavioral;
