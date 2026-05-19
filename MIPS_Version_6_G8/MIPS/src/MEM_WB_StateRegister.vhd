-- ============================================================================
-- MEM/WB Pipeline Register
-- ============================================================================
-- Description:
--   Latches control signals and data between MEM and WB stages
--   Holds memory read data, ALU result, and destination register
--   Final pipeline stage before register file writeback
-- ============================================================================

library ieee;
use ieee.std_logic_1164.all;

entity MEM_WB is
    port(
        clk        : in  std_logic;  -- Clock signal
        rst        : in  std_logic;  -- Async reset
        enable     : in  std_logic;  -- 0=stall, 1=update
        
        -- WB stage control signals
        reg_write_in   : in  std_logic;  -- Register write enable
        mem_to_reg_in  : in  std_logic;  -- 0=ALU result, 1=memory data
        
        -- Data signals from MEM stage
        read_data_in   : in  std_logic_vector(31 downto 0);  -- Memory read data (LW)
        alu_result_in  : in  std_logic_vector(31 downto 0);  -- ALU result
        write_reg_in   : in  std_logic_vector(4 downto 0);   -- Destination register
        
        -- Outputs to WB stage
        reg_write_out  : out std_logic;
        mem_to_reg_out : out std_logic;
        read_data_out  : out std_logic_vector(31 downto 0);
        alu_result_out : out std_logic_vector(31 downto 0);
        write_reg_out  : out std_logic_vector(4 downto 0)
    );
end MEM_WB;

architecture Behavioral of MEM_WB is
    
    -- Internal pipeline registers
    signal reg_write_s   : std_logic := '0';
    signal mem_to_reg_s  : std_logic := '0';
    signal read_data_s   : std_logic_vector(31 downto 0) := (others => '0');
    signal alu_result_s  : std_logic_vector(31 downto 0) := (others => '0');
    signal write_reg_s   : std_logic_vector(4 downto 0) := (others => '0');
    
begin
    
    -- ========================================================================
    -- Pipeline Register Update Process
    -- ========================================================================
    process(clk, rst)
    begin
        if rst = '1' then
            -- Reset: Insert NOP bubble (clear all control signals)
            reg_write_s   <= '0';  -- No register write = NOP
            mem_to_reg_s  <= '0';
            read_data_s   <= (others => '0');
            alu_result_s  <= (others => '0');
            write_reg_s   <= (others => '0');
            
        elsif rising_edge(clk) then
            if enable = '1' then
                -- Latch all inputs from MEM stage
                reg_write_s   <= reg_write_in;
                mem_to_reg_s  <= mem_to_reg_in;
                read_data_s   <= read_data_in;
                alu_result_s  <= alu_result_in;
                write_reg_s   <= write_reg_in;
            end if;
            -- If enable='0': hold current values (stall)
        end if;
    end process;
    
    -- Output pipeline register values to WB stage and forwarding unit
    reg_write_out  <= reg_write_s;
    mem_to_reg_out <= mem_to_reg_s;
    read_data_out  <= read_data_s;
    alu_result_out <= alu_result_s;
    write_reg_out  <= write_reg_s;
    
end Behavioral;
