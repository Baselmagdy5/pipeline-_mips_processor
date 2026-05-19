-- ============================================================================
-- 32-bit Ripple-Carry Adder
-- Adds two 32-bit operands using cascaded full adders
-- ============================================================================

library ieee;
use ieee.std_logic_1164.all;

entity Adder is
    port(
        A    : in  std_logic_vector(31 downto 0);  -- First operand
        B    : in  std_logic_vector(31 downto 0);  -- Second operand
        sum  : out std_logic_vector(31 downto 0);  -- Result
        cout : out std_logic                       -- Final carry-out
    );
end Adder;

architecture Adder_Arch of Adder is
    
    -- Full adder component declaration
    component FullAdder is
        port(
            a, b, cin : in  std_logic;
            s, cout   : out std_logic
        );
    end component;
    
    -- Internal carry chain between adder stages
    signal carry : std_logic_vector(31 downto 0);
    
begin
    
    -- Bit 0: LSB with carry-in = '0'
    FA0 : FullAdder
        port map(
            a    => A(0),
            b    => B(0),
            cin  => '0',
            s    => sum(0),
            cout => carry(0)
        );
    
    -- Bits 1-31: Ripple carry chain
    GEN : for i in 1 to 31 generate
        FA : FullAdder
            port map(
                a    => A(i),
                b    => B(i),
                cin  => carry(i-1),  -- Carry from previous stage
                s    => sum(i),
                cout => carry(i)
            );
    end generate;
    
    -- MSB carry-out
    cout <= carry(31);
    
end Adder_Arch;
