// >>>>>>>>>>>>>>>> Forest <<<<<<<<<<<<<<<<
// 
// Author:      Nate-Wilkins
// Description: A few pine trees swaying in the wind while wind streaks blow past.
//
// Features
// - Ground :: Draw
// - Tree   :: Trunk | Canopy | Sway
// - Wind   :: Gust | Streak
//
// // // // // // // // // // // // // //
//
// >>>>>>>>>>>>>>>> Data <<<<<<<<<<<<<<<<
// 
// __Screen__
// W x H                         :: (32 x 32) = 1024
// r15                           :: I/O Base Address (240)
// r14                           :: Coordinate Mask (0b00011111)
//
// __Wind__
// r8                            :: Gust Phase (0 - 5)
// r9                            :: Lean => 0 1 2 2 1 0 (Follows the Phase)
//
// __Tree__
// r1                            :: Center X
// r6                            :: Canopy Start Y (Trunk End)
// r2                            :: Sway Offset (Half Lean for Trunk Upper and Lower Tier)
// r3                            :: Tier => Half Width
// r4                            :: Tier => Rows Left
//
// __Run__
// r10                           :: Run => Y
// r13, r11                      :: Run => X Start, X End (Exclusive)
//
// __Streaks__
// r12                           :: Streak Count * 2 (Buffer Length)
// r13                           :: Pointer => Streak
// r1, r2                        :: Current Streak => Location (x, y)
//
// __Buffer__
// Mem[2i]                       :: Streak[i] X
// Mem[2i + 1]                   :: Streak[i] Y
//
// __Tree Layout__               :: Half Widths 4 3 2 (Lower Tier) 3 2 1 0 (Upper Tier)
//
//                 ....#....     Upper Tier Sways the Full Lean
//                 ...###...
//                 ..#####..
//                 .#######.
//                 ..#####..     Lower Tier Sways Half the Lean
//                 .#######.
//                 #########
//                 ....#....     Trunk Upper Sways Half the Lean
//                 ....#....
//                 ....#....     Trunk Base Never Moves
//                 ....#....
//
// // // // // // // // // // // // // //
//
// >>>>>>>>>>>>>>>> Execution <<<<<<<<<<<<<<<<
//
// 1. Setup
//    - Assign Initial Data
//    - Assign Random Location to every Streak
// 2. Frame Loop
// 3. Clear Screen Buffer
// 4. Advance Gust Phase => Lean
// 5. Draw Ground
// 6. Draw Trees (Trunk Base, Trunk Upper, Lower Tier, Upper Tier)
// 7. For each Streak
//    1. Move Right (1 + Lean) (Wraps)
//    2. Save Streak
//    3. Draw Head and Tail Pixel
// 8. Flush Screen Buffer
// 9. Goto (Frame Loop)
// - [Gust]
//   1. Phase 0 - 5 => Lean 0 1 2 2 1 0
//   2. Trunk Upper and Lower Tier Offset = Lean >> 1
//   3. Upper Tier Offset = Lean
//
// // // // // // // // // // // // // //

// >>>>>>>>>>>>>>>> Setup <<<<<<<<<<<<<<<<
//
// >>>>> Environment
//
LDI r15 240        // I/O base (screen at 240+)
LDI r14 31         // mask for 5-bit coordinates
LDI r12 12         // STREAKS * 2  (12 = 6 streaks, max 240)
LDI r8 0           // gust phase

// >>>>> Streaks
//
// Random X, Y for each Streak (Y = 6 - 21)
LDI r13 0
.init
    LOD r0 r1 -2       // RNG (254)
    AND r1 r14 r1
    STR r13 r1 0       // x
    LOD r0 r2 -2
    LDI r5 15
    AND r2 r5 r2
    ADI r2 6
    STR r13 r2 1       // y
    ADI r13 2
    CMP r13 r12
    BRH LT .init

// >>>>>>>>>>>>>>>> Game <<<<<<<<<<<<<<<<
//
.frame
    // >>>>> Clear
    //
    STR r15 r0 6       // clear screen buffer (246)

    // >>>>> Gust
    //
    INC r8
    LDI r5 6
    CMP r8 r5
    BRH LT .skip_phase_wrap
        LDI r8 0           // wrap phase 5 -> 0
    .skip_phase_wrap
    MOV r8 r9          // lean = phase
    LDI r5 3
    CMP r8 r5
    BRH LT .skip_lean_fold
        LDI r5 5
        SUB r5 r8 r9       // lean = 5 - phase (3 -> 2, 4 -> 1, 5 -> 0)
    .skip_lean_fold

    // >>>>> Ground
    //
    LDI r10 0
    LDI r13 0
    LDI r11 32
    CAL .draw_run
    LDI r10 1
    LDI r13 0
    LDI r11 32
    CAL .draw_run

    // >>>>> Trees
    //
    LDI r1 6           // left tree (medium)
    LDI r6 5
    CAL .draw_tree
    LDI r1 16          // middle tree (tall)
    LDI r6 7
    CAL .draw_tree
    LDI r1 26          // right tree (short)
    LDI r6 4
    CAL .draw_tree

    // >>>>> Streaks
    //
    LDI r13 0
    .streak
        LOD r13 r1 0       // r1 = x
        LOD r13 r2 1       // r2 = y

        ADD r1 r9 r1       // blow right faster at the peak of a gust
        INC r1             // always at least one pixel
        AND r1 r14 r1      // wrap 32 -> 0
        STR r13 r1 0       // save x

        STR r15 r1 0       // pixel X (240)
        STR r15 r2 1       // pixel Y (241)
        STR r15 r0 2       // write head pixel (242)

        DEC r1             // tail one pixel behind (X uses the bottom 5 bits, so it wraps)
        STR r15 r1 0       // pixel X
        STR r15 r0 2       // write tail pixel

        ADI r13 2
        CMP r13 r12
        BRH LT .streak

    // >>>>> Flush
    //
    STR r15 r0 5       // flush screen buffer (245)
    JMP .frame

// >>>>>>>>>>>>>>>> Graphics <<<<<<<<<<<<<<<<
//
// Draw a horizontal run of pixels
// r13 = X Start, r11 = X End (Exclusive), r10 = Y
.draw_run
    STR r15 r13 0      // pixel X (240)
    STR r15 r10 1      // pixel Y (241)
    STR r15 r0 2       // write pixel (242)
    INC r13
    CMP r13 r11
    BRH LT .draw_run
    RET

// Draw one tree
// r1 = Center X, r6 = Canopy Start Y, r9 = Lean
.draw_tree
    RSH r9 r2          // r2 = half lean (Trunk Upper and Lower Tier)

    // Trunk Base :: y = 2 -> 3, Rooted in the Ground
    STR r15 r1 0       // pixel X
    LDI r10 2
    .trunk_base
        STR r15 r10 1      // pixel Y
        STR r15 r0 2       // write pixel
        INC r10
        LDI r5 4
        CMP r10 r5
        BRH LT .trunk_base

    // Trunk Upper :: y = 4 -> r6 (Exclusive), Sways Half the Lean
    ADD r1 r2 r5
    STR r15 r5 0       // pixel X
    .trunk_upper
        CMP r10 r6
        BRH GE .trunk_done
        STR r15 r10 1      // pixel Y
        STR r15 r0 2       // write pixel
        INC r10
        JMP .trunk_upper
    .trunk_done

    // Lower Tier :: Half Widths 4 3 2, Sways Half the Lean (r2 is still set)
    LDI r3 4
    LDI r4 3
    CAL .draw_tier

    // Upper Tier :: Half Widths 3 2 1 0, Sways the Full Lean
    MOV r9 r2
    LDI r3 3
    LDI r4 4
    CAL .draw_tier
    RET

// Draw rows of a canopy tier, each one narrower than the last
// r1 = Center X, r2 = Sway Offset, r3 = Half Width, r4 = Rows, r10 = Y
.draw_tier
    ADD r1 r2 r5       // swayed center
    SUB r5 r3 r13      // x start
    ADD r5 r3 r11
    INC r11            // x end (exclusive)
    CAL .draw_run
    INC r10            // next row up
    DEC r3             // narrower
    DEC r4
    BRH NE .draw_tier
    RET