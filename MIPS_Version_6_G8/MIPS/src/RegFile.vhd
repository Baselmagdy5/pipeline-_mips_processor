-- ============================================================================
-- Register File (32 × 32-bit registers)
-- 2 asynchronous read ports, 1 synchronous write port
-- Register $0 is hardwired to zero
-- ============================================================================

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity RegisterFile is
    port(
        clk       : in  std_logic;                      -- Clock signal
        regWrite  : in  std_logic;                      -- Write enable
        readReg1  : in  std_logic_vector(4 downto 0);  -- Read address 1 (rs)
        readReg2  : in  std_logic_vector(4 downto 0);  -- Read address 2 (rt)
        writeReg  : in  std_logic_vector(4 downto 0);  -- Write address (rd)
        writeData : in  std_logic_vector(31 downto 0); -- Data to write
        readData1 : out std_logic_vector(31 downto 0); -- Read output 1
        readData2 : out std_logic_vector(31 downto 0)  -- Read output 2
    );
end RegisterFile;

architecture Behavioral of RegisterFile is
    
    -- 32 registers, each 32 bits wide
    type reg_array is array (31 downto 0) of std_logic_vector(31 downto 0);
    signal registers : reg_array := (others => (others => '0'));
    
begin
    
    -- Asynchronous reads (combinational)
    readData1 <= registers(to_integer(unsigned(readReg1)));
    readData2 <= registers(to_integer(unsigned(readReg2)));
    
    -- Synchronous write on falling edge
    process(clk)
    begin
        if falling_edge(clk) then
            -- Write only if enabled and not writing to $0
            if regWrite = '1' and writeReg /= "00000" then
                registers(to_integer(unsigned(writeReg))) <= writeData;
            end if;
        end if;
    end process;
    
end Behavioral;
