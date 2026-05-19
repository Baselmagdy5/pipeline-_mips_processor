-- ============================================================================
-- Instruction Memory (ROM)
-- Read-only memory storing program instructions
-- Address is word-aligned (uses bits [11:2] for 256-word capacity)
-- ============================================================================

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity InstructionMemory is
    port(
        address     : in  std_logic_vector(31 downto 0);  -- Byte address from PC
        instruction : out std_logic_vector(31 downto 0)   -- 32-bit instruction output
    );
end InstructionMemory;

architecture Behavioral of InstructionMemory is
    
    -- Memory array: 256 words × 32 bits
    type memory_array is array (0 to 255) of std_logic_vector(31 downto 0);
    
	-- ============================================================================
	-- Instruction Memory Initialization
	-- Test program: BEQ branches back to label (creates loop)
	-- ============================================================================
	
	signal mem : memory_array := (
    -- =========================================================================
    -- 1. BASIC INSTRUCTIONS & ALU-ALU FORWARDING (EX to EX)
    -- =========================================================================
    0  => x"20080064",  -- addi $t0, $zero, 100     ; $t0 = 100 (0x64)
    1  => x"21090032",  -- addi $t1, $t0, 50        ; $t1 = 150 (0x96) -> Test ForwardA (EX/MEM)
    
    -- =========================================================================
    -- 2. MEM-ALU FORWARDING & MEMORY OPERATIONS
    -- =========================================================================
    2  => x"AD280000",  -- sw   $t0, 0($t1)         ; M[150] = 100 -> Test ForwardB (EX/MEM)
    3  => x"8D2B0000",  -- lw   $t3, 0($t1)         ; $t3 = 100
    
    -- =========================================================================
    -- 3. LOAD-USE STALL & ALU-ALU FORWARDING
    -- =========================================================================
    4  => x"016B5820",  -- add  $t3, $t3, $t3       ; $t3 = 200 (0xC8) 
                        -- *** CRITICAL: Should Stall 1 cycle here for LW hazard ***
                        -- Then ForwardA (MEM/WB) and ForwardB (MEM/WB)
    
    -- =========================================================================
    -- 4. CONTROL HAZARD: EARLY BRANCH (BNE - TAKEN)
    -- =========================================================================
    5  => x"15090001",  -- bne  $t0, $t1, 1         ; 100 != 150 (TAKEN)
    6  => x"2108FFCE",  -- addi $t0, $t0, -50       ; *** FLUSHED ***
    
    -- Label Address 7
    7  => x"2129FFCE",  -- addi $t1, $t1, -50       ; $t1 = 100 (First time), then 50
    8  => x"00000000",  -- nop                      ; Delay for testing
    9  => x"00000000",  -- nop
    
    -- =========================================================================
    -- 5. CONTROL HAZARD: EARLY BRANCH (BEQ - LOOP BACK)
    -- =========================================================================
    10 => x"1109FFFC",  -- beq  $t0, $t1, -4        ; Loop back if $t0 == $t1
                        -- First time: 100 == 100 (TAKEN)
                        -- Second time: 100 != 50 (NOT TAKEN)
    11 => x"216B000A",  -- addi $t3, $t3, 10        ; FLUSHED first time, executed second time
                        -- $t3 = 200 + 10 = 210
    
    -- =========================================================================
    -- 6. CONTROL HAZARD: JUMP (EARLY RESOLUTION)
    -- =========================================================================
    12 => x"0800000F",  -- j 15                     ; Jump to Next (Address 15)
    13 => x"21080014",  -- addi $t0, $t0, 20        ; *** FLUSHED ***
    14 => x"01095020",  -- add  $t2, $t0, $t1       ; *** SKIPPED ***
    
    -- Next Address 15
    15 => x"216B0064",  -- addi $t3, $t3, 100       ; Final: $t3 = 210 + 100 = 310 (0x136)
    16 => x"00000000",  -- nop
    
    others => (others => '0')
);
begin
    
    -- Read instruction at word address (ignore lower 2 bits)
    -- address[11:2] gives word index (0-255)
    instruction <= mem(to_integer(unsigned(address(11 downto 2))));
    
end Behavioral;


-----------------------------------------------
--- Test Flow 1 before and after forwarding ---
--------------------------------------------------------------------
---- Simple Test: addi ? addi ? add (uses both results)
--------------------------------------------------------------------
--0  => x"20080005",  -- addi $t0, $zero, 5
--1  => x"20090008",  -- addi $t1, $zero, 8
--2  => x"01095020",  -- add  $t2, $t0, $t1      ; $t2 = $t0 + $t1 = 13
--
--------------------------------------------------------------------
---- Test 1: addi then sw (RAW hazard)
--------------------------------------------------------------------
--3  => x"20080064",  -- addi $t0, $zero, 100
--4  => x"AC080000",  -- sw   $t0, 0($zero)      ; Uses $t0 from addi
--
--------------------------------------------------------------------
---- Test 2: lw then add (load-use hazard)
--------------------------------------------------------------------
--5  => x"8C0A0000",  -- lw   $t2, 0($zero)      ; Load value 100	  
--6  => x"01495820",  -- add  $t3, $t2, $t1      ; Uses $t2 from lw  t3 = 100+8 = 108	=> 6C
--
--------------------------------------------------------------------
---- Test 3: add then sw (EX-EX hazard)
--------------------------------------------------------------------
--7  => x"01685820",  -- add  $t3, $t3, $t0      ; $t3 = $t3 + $t0 = t3 = 108 + 100 = 208 => D0
--8  => x"AD6B0004",  -- sw   $t3, 4($t3)      ; M[$t3 + 4] = $t3
--9  => x"8D680004",  -- lw   $t0, 4($t3)      ; $t0 = M[$t3 + 4]	  t0 = 208 => D0
--10  => x"21080004",  -- addi $t0, $t0, 4      ; $t0 = $t0 + 4	   t0 = 208 + 4 = 212 => D4


---------------------------------------------
-- Test Flow 2 before and after forwarding --
--------------------------------------------------------------------
---- Test 4: SUB instruction with RAW hazard
--------------------------------------------------------------------
--0  => x"200800C8",  -- addi $t0, $zero, 200    ; $t0 = 200 = 0xC8
--1  => x"20090028",  -- addi $t1, $zero, 40     ; $t1 = 40  = 0x28
--2  => x"01095022",  -- sub  $t2, $t0, $t1      ; $t2 = 200 - 40 = 160 = 0xA0 (RAW hazard)
--3  => x"01495024",  -- and  $t2, $t2, $t1      ; $t2 = 160 & 40 = 0xA0 & 0x28 = 0x20 = 32 (RAW hazard)
--
--------------------------------------------------------------------
---- Test 5: ADDI with negative immediate (sign extension)
--------------------------------------------------------------------
--4  => x"200A012C",  -- addi $t2, $zero, 300    ; $t2 = 300 = 0x12C
--5  => x"214AFFEC",  -- addi $t2, $t2, -20      ; $t2 = 300 - 20 = 280 = 0x118 (RAW hazard)
--6  => x"214AFF9C",  -- addi $t2, $t2, -100     ; $t2 = 280 - 100 = 180 = 0xB4 (RAW hazard)
--
--------------------------------------------------------------------
---- Test 6: AND/OR instructions with hazards
--------------------------------------------------------------------
--7  => x"200B00AA",  -- addi $t3, $zero, 170    ; $t3 = 0xAA (10101010)
--8  => x"200C0055",  -- addi $t4, $zero, 85     ; $t4 = 0x55 (01010101)
--9  => x"016C6824",  -- and  $t5, $t3, $t4      ; $t5 = 0xAA & 0x55 = 0x00 (RAW hazard)
--10 => x"016C6825",  -- or   $t5, $t3, $t4      ; $t5 = 0xAA | 0x55 = 0xFF = 255 (RAW hazard)
--	


----------------------------------------------
-- Test Flow 4 before and after forwarding ---
------------------------------------------------------------------
---- Test 7: Multiple hazards in sequence
------------------------------------------------------------------
--0 => x"200E0190",  -- addi $t6, $zero, 400    ; $t6 = 400 = 0x190
--1 => x"20090028",  -- addi $t1, $zero, 40     ; $t1 = 40  = 0x28
--2 => x"01C95022",  -- sub  $t2, $t6, $t1      ; $t2 = 400 - 40 = 360 = 0x168 (RAW on $t6)
--3 => x"014A6825",  -- or   $t5, $t2, $t2      ; $t5 = 360 | 360 = 360 = 0x168 (RAW on $t2, double use)
--4 => x"01AA7024",  -- and  $t6, $t5, $t2      ; $t6 = 360 & 360 = 360 = 0x168 (RAW on $t5, $t2)
--
--------------------------------------------------------------------
---- Test 8: Load-use hazard with memory operations
--------------------------------------------------------------------
--5 => x"200F01F4",  -- addi $t7, $zero, 500    ; $t7 = 500 = 0x1F4
--6 => x"ACEF0000",  -- sw   $t7, 0($zero)      ; M[0] = 500 (RAW on $t7)
--7 => x"8C080000",  -- lw   $t0, 0($zero)      ; $t0 = M[0] = 500 (load-use stall required)
--8 => x"01095020",  -- add  $t2, $t0, $t1      ; $t2 = 500 + 40 = 540 = 0x21C (RAW hazard on $t0)	 



----------------------------------------------
-- Test Flow 3 after forwarding ---
------------------------------------------------------------------
------------------------------------------------------------------
---- Test 9: BEQ (branch on equal) - Branch taken ----------------
------------------------------------------------------------------
--        0  => x"20080064",  -- addi $t0, $zero, 100    ; $t0 = 100 = 0x64
--        1  => x"20090064",  -- addi $t1, $zero, 100    ; $t1 = 100 = 0x64 
--		  2 => x"00000000",  
--		  3 => x"00000000",
--        4  => x"11090002",  -- beq  $t0, $t1, 2        ; if($t0==$t1) PC+=(2+1)*4, branch taken, skip next 2
--        5  => x"200A00AA",  -- addi $t2, $zero, 170    ; SKIPPED (0xAA)
--        6  => x"200A00BB",  -- addi $t2, $zero, 187    ; SKIPPED (0xBB)
--        7  => x"200A00CC",  -- addi $t2, $zero, 204    ; EXECUTED, $t2 = 204 = 0xCC
--
----------------------------------------------------------------------
---- Test 10: BNE (branch on not equal) - Branch taken----------------
----------------------------------------------------------------------
--		  8  => x"200B0032",  -- addi $t3, $zero, 50     ; $t3 = 50 = 0x32 
--		  9 => x"00000000",
--		  10 => x"00000000",
--        11  => x"15690002",  -- bne  $t3, $t1, 2        ; Branch taken ($t3=50, $t1=100)
--        12  => x"200C0111",  -- addi $t4, $zero, 273    ; SKIPPED (0x111)
--        13  => x"200C0222",  -- addi $t4, $zero, 546    ; SKIPPED (0x222)
--        14 => x"200C0333",  -- addi $t4, $zero, 819    ; EXECUTED, $t4 = 819 = 0x333
--
--------------------------------------------------------------------
---- Test 11: J (unconditional jump) -------------------------------
--------------------------------------------------------------------
--        15 => x"200D00FF",  -- addi $t5, $zero, 255    ; $t5 = 255 = 0xFF
--        16 => x"08000012",  -- j    18                ; Jump to instruction 18 (addr=18*4)
--        17 => x"200D0BAD",  -- addi $t5, $zero, 2989   ; SKIPPED (0xBAD)
--        18 => x"200D0444",  -- addi $t5, $zero, 1092   ; EXECUTED, $t5 = 1092 = 0x444



----------------------------------------------
-- Test Flow 5 after forwarding ---
------------------------------------------------------------------
------------------------------------------------------------------
---- Test 11: BEQ (branch on equal) - Branch NOT taken ----------
------------------------------------------------------------------
--        0 => x"200D0050",  -- addi $t5, $zero, 80     ; $t5 = 80 = 0x50
--        1 => x"200E0060",  -- addi $t6, $zero, 96     ; $t6 = 96 = 0x60 (different values)
--        2 => x"00000000",  -- nop
--        3 => x"00000000",  -- nop
--        4 => x"11AE0002",  -- beq  $t5, $t6, 2        ; Branch NOT taken ($t5?$t6: 80?96)
--        5 => x"200F00DD",  -- addi $t7, $zero, 221    ; EXECUTED, $t7 = 221 = 0xDD
--        6 => x"200F00EE",  -- addi $t7, $zero, 238    ; EXECUTED, $t7 = 238 = 0xEE
--        7 => x"200F00FF",  -- addi $t7, $zero, 255    ; EXECUTED, $t7 = 255 = 0xFF
--
------------------------------------------------------------------
---- Test 12: BNE (branch on not equal) - Branch NOT taken ------
------------------------------------------------------------------
--        8 => x"20100055",  -- addi $s0, $zero, 85     ; $s0 = 85 = 0x55
--        9 => x"20110055",  -- addi $s1, $zero, 85     ; $s1 = 85 = 0x55 (equal values)
--        10 => x"00000000",  -- nop
--        11 => x"00000000",  -- nop
--        12 => x"16110002",  -- bne  $s0, $s1, 2        ; Branch NOT taken ($s0==$s1: 85==85)
--        13 => x"20120AAA",  -- addi $s2, $zero, 2730   ; EXECUTED, $s2 = 2730 = 0xAAA
--        14 => x"20120BBB",  -- addi $s2, $zero, 3003   ; EXECUTED, $s2 = 3003 = 0xBBB
--        15 => x"20120CCC",  -- addi $s2, $zero, 3276   ; EXECUTED, $s2 = 3276 = 0xCCC
  