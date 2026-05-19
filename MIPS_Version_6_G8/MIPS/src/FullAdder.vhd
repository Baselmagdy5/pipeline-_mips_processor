-- ============================================================================
-- Full Adder: 1-bit adder with carry
-- Outputs: Sum = a XOR b XOR cin, Carry = majority(a,b,cin)
-- ============================================================================

library ieee;
use ieee.std_logic_1164.all;

entity FullAdder is
    port(
        a, b, cin : in  std_logic;  -- Operands and carry-in
        s         : out std_logic;  -- Sum output
        cout      : out std_logic   -- Carry-out
    );
end FullAdder;

architecture FullAdder_Arch of FullAdder is
begin
    -- Sum: XOR of all inputs
    s <= (a xor b xor cin);
    
    -- Carry-out: at least 2 inputs are '1'
    cout <= (a and b) or (b and cin) or (cin and a);
    
end FullAdder_Arch;
