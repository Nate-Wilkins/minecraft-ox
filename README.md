# Minecraft OX

> My personal journey through Mattbatwings YouTube Series on building a computer in Minecraft.

## Showcase

- [Minecraft OX Album](https://medal.tv/albums/1AxVCGhs67H44qOi66r)

## Instructions

Each instruction is made up of 16bits (2bytes).
With a specific purpose for every 4bits.

- opcode   :: type of operation to perform
- operands :: arguments to pass to operation

```
======================================
| [          Instruction           ] |
|            [      Operands       ] |
| [ Opcode ] [ R1 ]  [ R2 ]   [ W  ] |
|  0000       0000    0000     0000  |
======================================
```

## Instruction Codes

```
==================================================================================================================================================
| [ Mnemonic ] | [ Description ] | [ Opcode ] | [         Operands         ] | [ Flags ] | [                    Pseudocode                     ] |
|------------------------------------------------------------------------------------------------------------------------------------------------|
|  NOP         |  No Operation   |  0000      |                              |  No       |                                                       | 
|  HLT         |  Halt           |  0001      |                              |  No       |                                                       |
|  ADD         |  Addition       |  0010      |  REG A  |  REG B  |  REG C   |  Yes      | A  +  B            -> C                               |
|  SUB         |  Subtraction    |  0011      |  REG A  |  REG B  |  REG C   |  Yes      | A  -  B            -> C                               |
|  NOR         |  Bitwise NOR    |  0100      |  REG A  |  REG B  |  REG C   |  Yes      | !(A |  B)          -> C                               |
|  AND         |  Bitwise AND    |  0101      |  REG A  |  REG B  |  REG C   |  Yes      | A &  B             -> C                               |
|  XOR         |  Bitwise XOR    |  0110      |  REG A  |  REG B  |  REG C   |  Yes      | A ^  B             -> C                               |
|  RSH         |  Right Shift    |  0111      |  REG A  |  REG B  |  REG C   |  No       | A >> 1             -> C                               |
|  LDI         |  Load Immediate |  1000      |  REG A  |     Immediate      |  No       | Immediate          -> A                               |
|  ADI         |  Add Immediate  |  1001      |  REG A  |     Immediate      |  Yes      | A + Immediate      -> A                               |
|  JMP         |  Jump           |  1010      |           Address            |  No       | Address            -> PC                              |
|  BRH         |  Branch         |  1011      |  Cond   |      Address       |  No       | If Cond: Address   -> PC                              |
|  CAL         |  Call           |  1100      |           Address            |  No       | Address            -> PC (Push PC+1 to Call Stack)    |
|  RET         |  Return         |  1101      |                              |  No       | Top of Call Stack  -> PC (Pop Call Stack)             |
|  LOD         |  Memory Load    |  1110      |  REG A  |  REG B  |  Offset  |  No       | Mem[A + Offset]    -> B                               |
|  STR         |  Memory Store   |  1111      |  REG A  |  REG B  |  Offset  |  No       | B                  -> Mem[A + Offset]                 |
==================================================================================================================================================
```

## Pseudo Instructions

```
======================================================================================
| [ Mnemonic ] | [ Description ] | [ Notation ] | [ Resolution ] | [  Pseudocode  ]  |
|------------------------------------------------------------------------------------|
|  CMP         |  Compare        |  CMP A B     |  SUB A B R0    | A - B (set flags) |
|  INC         |  Increment      |  INC A       |  ADI A 1       | A + 1  -> A       |
|  DEC         |  Decrement      |  DEC A       |  ADI A -1      | A - 1  -> A       |
|  MOV         |  Move           |  MOV A C     |  ADD A R0 C    | A      -> C       |
|  LSH         |  Left Shift     |  LSH A C     |  ADD A A C     | A << 1 -> C       |
|  NOT         |  Bitwise NOT    |  NOT A C     |  NOR A R0 C    | !A     -> C       |
|  NEG         |  Negate         |  NEG A C     |  SUB R0 A C    | 0 - A  -> C       |  
======================================================================================
```

## CMP Conditions

```
===========================================================
| [ Mnemonic ] | [ Code ] | [        Description        ] |
|---------------------------------------------------------|
|  EQ          | 00       | Equal (Z==1)                  |
|  NE          | 01       | Not Equal (Z==0)              |
|  GE          | 10       | Greater Than or Equal (C==1)  |
|  LT          | 11       | Less Than (C==0)              |
===========================================================
```

### Examples

__Add Two Numbers__
```
REG1 (0001) = 5
REG2 (0010) = 2
REG3 (0011) = 0
Execute Instruction (0010_0001_0010_0011) (ADD REG1 REG2 REG3)
REG1 (0001) = 5
REG2 (0010) = 2
REG3 (0011) = 7
``` 

__Jump__
```
REG1 (0001) = 5
REG2 (0010) = 2
Execute Instruction (1010_xx_0000000111) (JMP 7) (Jump to Address 7)
```
  
__Branch__
```
REG1 (0001) = 5
REG2 (0010) = 2
Execute Instruction (1011_00_0000000111) (BRH zero 7) (Branch to Address 7)
```

## I/O

```
=================================================================================================================================================================================
| [     Device     ] | [ Memory Address ] | [ Functionality ] | [        Name          ] | [           Holds           ] | [     On Store (Write)    ] | [   On Load (Read)   ] |
|-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------|
|  Screen            |  240               |  Store Only       |  Pixel X                 |  Bottom 5 Bits X Coordinate   |                             |                        |
|                    |  241               |  Store Only       |  Pixel Y                 |  Bottom 5 Bits Y Coordinate   |                             |                        |
|                    |  242               |  Store Only       |  Write Pixel             |  Draw Pixel (X, Y) to Buffer  |                             |                        |
|                    |  243               |  Store Only       |  Clear Pixel             |  Clear Pixel (X, Y) to Buffer |                             |                        |
|                    |  244               |  Load Only        |  Load Pixel              |  Pixel Data (0 || 1)          |  Load Pixel at (X, Y)       |                        |
|                    |  245               |  Store Only       |  Flush Screen Buffer     |  Flush Screen Buffer          |                             |                        |
|                    |  246               |  Store Only       |  Clear Screen Buffer     |                               |  Clear Screen Buffer        |                        |
|  Character Display |  247               |  Store Only       |  Write Character         |  Character                    |  Write Character to Buffer  |                        |
|                    |  248               |  Store Only       |  Flush Character Buffer  |                               |  Flush Character Buffer     |                        |
|                    |  249               |  Store Only       |  Clear Character Buffer  |                               |  Clear Character Buffer     |                        |
|  Number Display    |  250               |  Store Only       |  Show Number             |  Number                       |  Show Number Display	       |                        |
|                    |  251               |  Store Only       |  Clear Number	           |                               |  Clear Number Display       |                        |
|                    |  252               |  Store Only       |  Signed Mode	           |                               |  Signed Number   (-128 128) |                        |	
|                    |  253               |  Store Only       |  Unsigned Mode           |                               |  Unsigned Number (256)      |                        |	
|  RNG               |  254               |  Load Only        |  RNG                     |  Random 8 Bit Number          |  Load Random 8 Bit Number   |                        |
|  Controller        |  255               |  Load Only        |  Controller Input        |  Controller Info              |                             | Load Controller Info   |
=================================================================================================================================================================================
```

## Controller Input

```
=====================================
| [       Name        ] | [  Bit  ] | 
|-----------------------------------|
|  Start                |  7        |
|  Select               |  6        |
|  A button             |  5        |
|  B button             |  4        |
|  Up button pressed    |  3        |
|  Right button pressed |  2        |
|  Down button pressed  |  1        |
|  Left button pressed  |  0        |
=====================================
```

## External Resources

- [Basics of Redstone](https://www.youtube.com/watch?v=BH0j4qQORqE&list=PL5LiOvrbVo8keeEWRZVaHfprU4zQTCsV4)
- [BatPU-2 Project](https://github.com/mattbatwings/BatPU-2)
- [BatPU-2 VM](https://github.com/AdoHTQ/Batpu2-VM)
- [Assembly Language Lookup](https://docs.google.com/spreadsheets/d/1Bj3wHV-JifR2vP4HRYoCWrdXYp3sGMG0Q58Nm56W4aI/edit?gid=0#gid=0)
- [Digital Logic SIM](https://sebastian.itch.io/digital-logic-sim)
- [Minecraft Mod - Worldedit](https://modrinth.com/plugin/worldedit)