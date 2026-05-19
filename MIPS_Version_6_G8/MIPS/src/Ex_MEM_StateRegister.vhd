-- ============================================================================
-- EX/MEM Pipeline Register
-- ============================================================================
-- Description:
--   Latches control signals and data between EX and MEM stages
--   No branch signals (branch resolved early in ID stage)
--   Carries ALU result, write data, and control signals to memory stage
-- ============================================================================

library ieee;
use ieee.std_logic_1164.all;

entity EX_MEM is
    port(
        clk        : in  std_logic;  -- Clock signal
        rst        : in  std_logic;  -- Async reset
        enable     : in  std_logic;  -- 0=stall, 1=update
        
        -- MEM stage control signals
        mem_read_in    : in  std_logic;  -- Memory read enable (LW)
        mem_write_in   : in  std_logic;  -- Memory write enable (SW)
        
        -- WB stage control signals
        mem_to_reg_in  : in  std_logic;  -- Memory to register select
        reg_write_in   : in  std_logic;  -- Register write enable
        
        -- Data signals from EX stage
        alu_result_in  : in  std_logic_vector(31 downto 0);  -- ALU result (address/data)
        write_data_in  : in  std_logic_vector(31 downto 0);  -- Data to write (SW)
        write_reg_in   : in  std_logic_vector(4 downto 0);   -- Destination register
        
        -- Outputs to MEM stage
        mem_read_out    : out std_logic;
        mem_write_out   : out std_logic;
        mem_to_reg_out  : out std_logic;
        reg_write_out   : out std_logic;
        alu_result_out  : out std_logic_vector(31 downto 0);
        write_data_out  : out std_logic_vector(31 downto 0);
        write_reg_out   : out std_logic_vector(4 downto 0)
    );
end EX_MEM;

architecture Behavioral of EX_MEM is
    
    -- Internal pipeline registers
    signal mem_read_s    : std_logic := '0';
    signal mem_write_s   : std_logic := '0';
    signal mem_to_reg_s  : std_logic := '0';
    signal reg_write_s   : std_logic := '0';
    signal alu_result_s  : std_logic_vector(31 downto 0) := (others => '0');
    signal write_data_s  : std_logic_vector(31 downto 0) := (others => '0');
    signal write_reg_s   : std_logic_vector(4 downto 0) := (others => '0');
    
begin
    
    -- ========================================================================
    -- Pipeline Register Update Process
    -- ========================================================================
    process(clk, rst)
    begin
        if rst = '1' then
            -- Reset: Insert NOP bubble (clear all control signals)
            mem_read_s    <= '0';
            mem_write_s   <= '0';
            mem_to_reg_s  <= '0';
            reg_write_s   <= '0';  -- No register write = NOP
            alu_result_s  <= (others => '0');
            write_data_s  <= (others => '0');
            write_reg_s   <= (others => '0');
            
        elsif rising_edge(clk) then
            if enable = '1' then
                -- Latch all inputs from EX stage
                mem_read_s    <= mem_read_in;
                mem_write_s   <= mem_write_in;
                mem_to_reg_s  <= mem_to_reg_in;
                reg_write_s   <= reg_write_in;
                alu_result_s  <= alu_result_in;    -- Memory address or ALU result
                write_data_s  <= write_data_in;    -- Store data (forwarded rt value)
                write_reg_s   <= write_reg_in;     -- Destination register
            end if;
            -- If enable='0': hold current values (stall)
        end if;
    end process;
    
    -- Output pipeline register values to MEM stage
    mem_read_out    <= mem_read_s;
    mem_write_out   <= mem_write_s;
    mem_to_reg_out  <= mem_to_reg_s;
    reg_write_out   <= reg_write_s;
    alu_result_out  <= alu_result_s;
    write_data_out  <= write_data_s;
    write_reg_out   <= write_reg_s;
    
end Behavioral;
