// >>>>>>>>>>>>>>>> Maze <<<<<<<<<<<<<<<<
// 
// Author:      Nate-Wilkins
// Description: Draws a maze using Eller's Algorithm.
//
// Features
// - Maze :: Row | Merge | Vertical | Last Row
// - Sets :: Assign | Merge | Carry Down
//
// // // // // // // // // // // // // //
//
// >>>>>>>>>>>>>>>> Data <<<<<<<<<<<<<<<<
// 
// __Screen__
// W x H                         :: (32 x 32) = 1024
// r15                           :: I/O Base Address (240)
//
// __Maze__
// Size                          :: (31 x 31) => Walls and Cells are 1 Pixel
// Cells                         :: Odd (x, y) => 1 - 29 => (15 x 15) = 225
// Walls                         :: Even x or y between two Cells
// Lit Pixel                     :: Passage (In the Maze)
// Dark Pixel                    :: Wall    (Not in the Maze)
//
// __Row__
// r14                           :: Row => Y (1, 3, ... 29)
// r13                           :: Next Set Id (1 - 255, 0 means No Set)
// r12                           :: Pointer => Cell (2 per Cell, 0 - 28)
// r11                           :: Last Row Flag (1 on the Top Row)
//
// __Buffer__
// Mem[2i]                       :: Cell[i] Set Id
// Mem[2i + 1]                   :: Cell[i] Vertical Flag (Connected to the Next Row)
//
// __Cell__
// r1, r2                        :: Current Cell, Next Cell => Set Id
// r3, r4                        :: Temporary
// r5, r6, r7, r8                :: Temporary (Subroutines)
//
// // // // // // // // // // // // // //
//
// >>>>>>>>>>>>>>>> Execution <<<<<<<<<<<<<<<<
//
// 1. Setup
//    - Assign Initial Data
//    - Zero the Buffer
// 2. Row Loop
// 3. Assign a new Set to every Cell without one
//    and Draw every Cell of the Row
// 4. Horizontal :: For each pair of Neighbors in different Sets
//    1. Random (Always on the Last Row) => Carve the Wall between them
//    2. Merge their Sets
// 5. If Last Row                         => Done
// 6. Vertical :: For each Cell
//    1. Random => Carve the Wall above it
//    2. Else If it is the only Cell of its Set without a Connection
//       => Carve the Wall above it (Every Set needs one)
// 7. Cells without a Connection lose their Set (New Set on the next Row)
// 8. Flush Screen Buffer
// 9. Goto (Row Loop)
// - [Merge]
//   1. Replace every Cell of the Second Set with the First Set
// - [Covered]
//   1. A Set is Covered if a Cell later in the Row has the same Set
//   2. Or if an earlier Cell of the Set already has a Connection
//
// Example:
//     Row:           |  Cell 0 |  Cell 1 |  Cell 2 |  Cell 3 |
//     Sets:          |       1 |       2 |       3 |       4 |
//     Horizontal:    Cell 0 - Cell 1 merged, Cell 2 - Cell 3 merged
//     Sets:          |       1 |       1 |       3 |       3 |
//     Vertical:      Cell 1 and Cell 2 connected up, Cells 0 and 3 are not
//     Next Row Sets: |       0 |       1 |       3 |       0 | >> 0 gets a New Set <<
//
// // // // // // // // // // // // // //

// >>>>>>>>>>>>>>>> Setup <<<<<<<<<<<<<<<<
//
// >>>>> Environment
//
LDI r15 240        // I/O base (screen at 240+)
LDI r13 1          // next set id
LDI r14 1          // first row
STR r15 r0 6       // clear screen buffer (246)

// >>>>> Buffer
//
// Zero every Set and Vertical Flag
LDI r12 0
.init
    STR r12 r0 0       // set
    STR r12 r0 1       // vertical flag
    ADI r12 2
    LDI r3 30
    CMP r12 r3
    BRH LT .init

// >>>>>>>>>>>>>>>> Loop <<<<<<<<<<<<<<<<
//
.row
    // >>>>> Assign
    //
    // New Set for every Cell without one, then Draw the Cell
    LDI r12 0
    .assign
        LOD r12 r1 0       // set
        CMP r1 r0
        BRH NE .skip_assign
            STR r12 r13 0      // new set
            INC r13
        .skip_assign
        STR r12 r0 1       // clear vertical flag
        LDI r2 1
        ADD r12 r2 r2      // cell x = pointer + 1
        STR r15 r2 0       // pixel X (240)
        STR r15 r14 1      // pixel Y (241)
        STR r15 r0 2       // write pixel (242)
        ADI r12 2
        LDI r3 30
        CMP r12 r3
        BRH LT .assign

    // >>>>> Last Row?
    //
    LDI r11 0
    LDI r3 29
    CMP r14 r3
    BRH NE .skip_last_row
        LDI r11 1
    .skip_last_row

    // >>>>> Horizontal
    //
    LDI r12 0
    .horizontal
        LOD r12 r1 0       // this cell's set
        LOD r12 r2 2       // next cell's set
        CMP r1 r2
        BRH EQ .skip_horizontal    // already connected
        CMP r11 r0
        BRH NE .carve_horizontal   // last row always merges
        LOD r0 r3 -2       // RNG (254)
        LDI r4 1
        AND r3 r4 r3       // random 0 - 1
        BRH EQ .skip_horizontal
        .carve_horizontal
            LDI r3 2
            ADD r12 r3 r3      // wall x = pointer + 2
            STR r15 r3 0       // pixel X
            STR r15 r14 1      // pixel Y
            STR r15 r0 2       // write pixel
            CAL .merge_sets
        .skip_horizontal
        ADI r12 2
        LDI r3 28
        CMP r12 r3
        BRH LT .horizontal

    // >>>>> Done?
    //
    CMP r11 r0
    BRH NE .done

    // >>>>> Vertical
    //
    LDI r12 0
    .vertical
        LOD r0 r3 -2       // RNG (254)
        LDI r4 1
        AND r3 r4 r3       // random 0 - 1
        BRH NE .carve_vertical
        CAL .set_covered   // r5 = 1 if another Cell keeps this Set connected
        CMP r5 r0
        BRH NE .skip_vertical
        .carve_vertical
            LDI r3 1
            STR r12 r3 1       // vertical flag
            LDI r2 1
            ADD r12 r2 r2      // wall x = pointer + 1
            MOV r14 r3
            INC r3             // wall y = row + 1
            STR r15 r2 0       // pixel X
            STR r15 r3 1       // pixel Y
            STR r15 r0 2       // write pixel
        .skip_vertical
        ADI r12 2
        LDI r3 30
        CMP r12 r3
        BRH LT .vertical

    // >>>>> Next Row
    //
    // Cells without a Connection lose their Set
    LDI r12 0
    .prepare
        LOD r12 r1 1       // vertical flag
        CMP r1 r0
        BRH NE .skip_prepare
            STR r12 r0 0       // clear set
        .skip_prepare
        ADI r12 2
        LDI r3 30
        CMP r12 r3
        BRH LT .prepare
    ADI r14 2

    // >>>>> Flush
    //
    STR r15 r0 5       // flush screen buffer (245)
    JMP .row

.done
    STR r15 r0 5       // flush screen buffer (245)
    HLT

// >>>>>>>>>>>>>>>> Sets <<<<<<<<<<<<<<<<
//
// Replace every Cell of Set r2 with Set r1
// r1 = Keep, r2 = Replace
.merge_sets
    LDI r6 0
    .merge_loop
        LOD r6 r5 0
        CMP r5 r2
        BRH NE .skip_merge
            STR r6 r1 0
        .skip_merge
        ADI r6 2
        LDI r5 30
        CMP r6 r5
        BRH LT .merge_loop
    RET

// Is the Set of the current Cell kept connected by another Cell?
// r12 = Pointer => Cell, r5 = Result (1 Covered, 0 Not)
.set_covered
    LDI r5 0
    LOD r12 r7 0       // this cell's set
    LDI r6 0
    .covered_loop
        CMP r6 r12
        BRH EQ .covered_next       // skip itself
        LOD r6 r8 0
        CMP r8 r7
        BRH NE .covered_next       // different set
        CMP r6 r12
        BRH GE .covered_found      // later cell in the same set
        LOD r6 r8 1                // earlier cell in the same set
        CMP r8 r0
        BRH EQ .covered_next       // it has no connection yet
        .covered_found
            LDI r5 1
            RET
        .covered_next
        ADI r6 2
        LDI r8 30
        CMP r6 r8
        BRH LT .covered_loop
    RET