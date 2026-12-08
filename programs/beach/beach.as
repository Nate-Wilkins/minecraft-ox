// >>>>>>>>>>>>>>>> Beach <<<<<<<<<<<<<<<<
// 
// Author:      Nate-Wilkins
// Description: A top-down view of a beach. Waves roll in from the ocean and wash up the sand.
//
// Features
// - Ocean :: Wave Lines (Roll in and Bunch up at the Shore) | Sun Glints
// - Shore :: Foam Line (Washes up and back) | Wet Sand
// - Beach :: Sand Specks (Random each Run) | Umbrella | Towel
//
// // // // // // // // // // // // // //
//
// >>>>>>>>>>>>>>>> Data <<<<<<<<<<<<<<<<
// 
// __Screen__
// W x H                         :: (32 x 32) = 1024
// r15                           :: I/O Base Address (240)
// Layout (y, Bottom to Top)     :: Sand 0 - 12 | Shore 13 - 19 | Ocean 17 - 31
//
// __Time__
// r14                           :: Frame Counter (T)
// r10                           :: 15 (Mask of the Wiggle)
// r11                           :: 32 (Width of the Screen)
//
// __Waves__
// Lines                         :: 4 Lines, Step = (T + 8 * Line) & 31
// Height                        :: Mem[128 + Step] => y of the Line (29 at the Top, 17 at the Shore)
//                                  The Steps get shorter near the Shore, so the Lines bunch up
// Shape                         :: Dashes of 3 Pixels with a Gap of 1, y + Wiggle[(x + T + 2 * Line) & 15] of the Dash
//
// __Shore__
// Surge                         :: Surge[T & 7] => How far the Water runs up the Sand (0 - 3)
// Foam                          :: y = 16 - Surge + Wiggle[(x + T + 8) & 15], in Pairs of 2 Pixels
// Wet Sand                      :: A Dot every 3 Pixels, 2 Rows below the Foam
//
// __Memory__
// Mem[8 - 23]                   :: Wiggle (0 - 2)
// Mem[24 - 31]                  :: Surge (3, 3, 2, 1, 0, 0, 0, 1)
// Mem[40 - 46]                  :: Umbrella Bitmap (7 x 7, in 8 Columns)
// Mem[48 - 54]                  :: Towel Bitmap (6 x 7, in 8 Columns)
// Mem[56 - 87]                  :: Sand Specks => 16 x (x, y), y = 1 - 11
// Mem[88 - 93]                  :: Sun Glints => 3 x (x, y), y = 20 - 27, New every 4 Frames
// Mem[128 - 159]                :: Wave Heights
//
// __Registers__
// r1, r2, r3, r4, r5, r6, r7, r8 :: Temporary (Bitmaps use r1, r2, r3, r5, r6, r7)
// r9                            :: Delay
//
// // // // // // // // // // // // // //
//
// >>>>>>>>>>>>>>>> Execution <<<<<<<<<<<<<<<<
//
// 1. Setup
//    - Write the Wiggle, the Surge, the Bitmaps and the Wave Heights to RAM
//    - Scatter 16 Sand Specks and 3 Sun Glints at random
// 2. Frame Loop
// 3. Clear Screen Buffer
// 4. Draw Sand Specks, Umbrella and Towel
// 5. Draw the 4 Wave Lines
// 6. Draw the Foam Line and the Wet Sand (They follow the Surge)
// 7. Draw the Sun Glints (New Positions every 4 Frames)
// 8. Flush Screen Buffer, Wait, Goto (Frame Loop)
// - [Wave Cycle]
//   1. A Wave Line takes 32 Frames from the Top to the Shore, then starts again at the Top
//   2. A new Wave reaches the Shore every 8 Frames (T & 7 == 7), the Water runs up the Sand
//      the Frame after (Surge 3) and slides back in the next 4 Frames
//
// Example:
//     T = 0:   Lines at Steps 0, 8, 16, 24 => y = 29, 24, 20, 18
//     T = 7:   Line 0 at Step 7 => y = 25, Line 3 at Step 31 => y = 17 (reaches the Shore)
//     T = 8:   Surge[0] = 3 => the Foam Line is at y = 13
//
// // // // // // // // // // // // // //

// >>>>>>>>>>>>>>>> Setup <<<<<<<<<<<<<<<<
//
// >>>>> Environment
//
LDI r15 240        // I/O base (screen at 240+)
LDI r14 0          // frame counter
LDI r10 15
LDI r11 32
STR r0 r0 -7       // clear character buffer (249)
LDI r1 "B"
STR r15 r1 7       // write character (247)
LDI r1 "E"
STR r15 r1 7
LDI r1 "A"
STR r15 r1 7
LDI r1 "C"
STR r15 r1 7
LDI r1 "H"
STR r15 r1 7
STR r0 r0 -8       // flush character buffer (248)

// >>>>> Wiggle :: Mem[8 - 23] => Offset of a Wave Line (0 - 2)
//
LDI r2 8
LDI r1 1
STR r2 r1 0
STR r2 r1 1
LDI r1 2
STR r2 r1 2
STR r2 r1 3
STR r2 r1 4
STR r2 r1 5
STR r2 r1 6
LDI r1 1
STR r2 r1 7
LDI r2 16
LDI r1 1
STR r2 r1 0
STR r2 r1 1
STR r2 r0 2
STR r2 r0 3
STR r2 r0 4
STR r2 r0 5
STR r2 r0 6
STR r2 r1 7

// >>>>> Surge :: Mem[24 - 31] => How far the Water runs up the Sand (0 - 3)
//
LDI r2 24
LDI r1 3
STR r2 r1 0
STR r2 r1 1
LDI r1 2
STR r2 r1 2
LDI r1 1
STR r2 r1 3
STR r2 r0 4
STR r2 r0 5
STR r2 r0 6
STR r2 r1 7

// >>>>> Umbrella :: Mem[40 - 46] => 7 x 7, Rows from Bottom to Top
//
LDI r2 40
LDI r1 56
STR r2 r1 0
LDI r1 84
STR r2 r1 1
LDI r1 186
STR r2 r1 2
LDI r1 254
STR r2 r1 3
LDI r1 186
STR r2 r1 4
LDI r1 84
STR r2 r1 5
LDI r1 56
STR r2 r1 6

// >>>>> Towel :: Mem[48 - 54] => 6 x 7, Rows from Bottom to Top
//
LDI r2 48
LDI r1 252
STR r2 r1 0
LDI r1 132
STR r2 r1 1
LDI r1 252
STR r2 r1 2
LDI r1 132
STR r2 r1 3
LDI r1 252
STR r2 r1 4
LDI r1 132
STR r2 r1 5
LDI r1 252
STR r2 r1 6

// >>>>> Wave Heights :: Mem[128 - 159] => y of a Wave Line at each of its 32 Steps (Fast at first, Slow at the Shore)
//
LDI r2 128
LDI r1 29
STR r2 r1 0
LDI r1 28
STR r2 r1 1
STR r2 r1 2
LDI r1 27
STR r2 r1 3
STR r2 r1 4
LDI r1 26
STR r2 r1 5
LDI r1 25
STR r2 r1 6
STR r2 r1 7
LDI r2 136
LDI r1 24
STR r2 r1 0
STR r2 r1 1
LDI r1 23
STR r2 r1 2
STR r2 r1 3
LDI r1 22
STR r2 r1 4
STR r2 r1 5
LDI r1 21
STR r2 r1 6
STR r2 r1 7
LDI r2 144
LDI r1 20
STR r2 r1 0
STR r2 r1 1
STR r2 r1 2
LDI r1 19
STR r2 r1 3
STR r2 r1 4
STR r2 r1 5
LDI r1 18
STR r2 r1 6
STR r2 r1 7
LDI r2 152
LDI r1 18
STR r2 r1 0
STR r2 r1 1
LDI r1 17
STR r2 r1 2
STR r2 r1 3
STR r2 r1 4
STR r2 r1 5
STR r2 r1 6
STR r2 r1 7

// >>>>> Sand Specks :: 16 x (x, y)
//
LDI r1 56
LDI r6 16
.sand_init
    LOD r0 r2 -2       // RNG (254)
    LDI r3 31
    AND r2 r3 r2
    STR r1 r2 0        // x
    LOD r0 r2 -2
    LDI r3 7
    AND r2 r3 r2
    INC r2             // 1 - 8
    LOD r0 r4 -2
    LDI r3 3
    AND r4 r3 r4
    ADD r2 r4 r2       // 1 - 11
    STR r1 r2 1        // y
    ADI r1 2
    DEC r6
    BRH NE .sand_init

// >>>>> Sun Glints
//
CAL .roll_glints

// >>>>>>>>>>>>>>>> Game <<<<<<<<<<<<<<<<
//
.frame
    INC r14                    // T
    STR r15 r0 6               // clear screen buffer (246)
    CAL .draw_sand
    LDI r1 40                  // umbrella
    LDI r2 5
    LDI r3 3
    LDI r5 7
    CAL .draw_bitmap
    LDI r1 48                  // towel
    LDI r2 19
    LDI r3 3
    LDI r5 7
    CAL .draw_bitmap
    CAL .draw_waves
    CAL .draw_shore
    CAL .draw_glints
    STR r15 r0 5               // flush screen buffer (245)

    // >>>>> Wait
    //
    LDI r9 150
    .wait
        DEC r9
        BRH NE .wait
    JMP .frame

// >>>>>>>>>>>>>>>> Ocean <<<<<<<<<<<<<<<<
//
// The 4 wave lines, dashes of 3 pixels with a gap of 1, the dashes of neighbors are 1 pixel apart
.draw_waves
    LDI r8 4                   // lines left
    LDI r7 0                   // 8 * line
    .wave
        ADD r14 r7 r1
        LDI r2 31
        AND r1 r2 r1           // step of the line
        ADI r1 128             // pointer => wave heights
        LOD r1 r6 0            // y of the line
        RSH r7 r4
        RSH r4 r4              // 2 * line
        ADD r4 r14 r4          // T + 2 * line
        LDI r2 1
        AND r8 r2 r5           // first x (0 or 1)
        .dash
            ADD r5 r4 r2
            AND r2 r10 r2      // & 15
            ADI r2 8           // pointer => wiggle
            LOD r2 r3 0
            ADD r6 r3 r3       // y of the dash
            STR r15 r3 1       // pixel Y (241)
            STR r15 r5 0       // pixel X (240)
            STR r15 r0 2       // write pixel (242)
            INC r5
            STR r15 r5 0
            STR r15 r0 2
            INC r5
            STR r15 r5 0
            STR r15 r0 2
            ADI r5 2           // next dash
            CMP r5 r11
            BRH LT .dash
        ADI r7 8
        DEC r8
        BRH NE .wave
    RET

// Sun glints on the water, new positions every 4 frames
.draw_glints
    LDI r2 3
    AND r14 r2 r2
    BRH NE .glint_draw
    CAL .roll_glints
    .glint_draw
    LDI r1 88
    LDI r6 3
    .glint
        LOD r1 r2 0
        LOD r1 r3 1
        STR r15 r2 0
        STR r15 r3 1
        STR r15 r0 2
        ADI r1 2
        DEC r6
        BRH NE .glint
    RET
.roll_glints
    LDI r1 88
    LDI r6 3
    .roll
        LOD r0 r2 -2           // RNG (254)
        LDI r3 31
        AND r2 r3 r2
        STR r1 r2 0            // x
        LOD r0 r2 -2
        LDI r3 7
        AND r2 r3 r2
        ADI r2 20
        STR r1 r2 1            // y = 20 - 27
        ADI r1 2
        DEC r6
        BRH NE .roll
    RET

// >>>>>>>>>>>>>>>> Shore <<<<<<<<<<<<<<<<
//
// The foam line and the wet sand below it
.draw_shore
    LDI r2 7
    AND r14 r2 r1
    ADI r1 24                  // pointer => surge
    LOD r1 r2 0
    LDI r6 16
    SUB r6 r2 r6               // y of the foam without the wiggle
    MOV r14 r4
    ADI r4 8                   // T + 8
    LDI r5 0                   // x
    .foam_pair
        ADD r5 r4 r2
        AND r2 r10 r2
        ADI r2 8
        LOD r2 r3 0
        ADD r6 r3 r3           // y of the pair
        STR r15 r3 1
        STR r15 r5 0
        STR r15 r0 2
        INC r5
        STR r15 r5 0
        STR r15 r0 2
        INC r5
        CMP r5 r11
        BRH LT .foam_pair
    RET

// >>>>>>>>>>>>>>>> Beach <<<<<<<<<<<<<<<<
//
// The sand specks
.draw_sand
    LDI r1 56
    LDI r6 16
    .sand_speck
        LOD r1 r2 0
        LOD r1 r3 1
        STR r15 r2 0
        STR r15 r3 1
        STR r15 r0 2
        ADI r1 2
        DEC r6
        BRH NE .sand_speck
    RET

// Draw the lit pixels of a bitmap, 8 columns wide
// r1 = Pointer => Bitmap (Rows from Bottom to Top, Bit 7 is the Left most Pixel)
// r2 = X (Left), r3 = Y (Bottom), r5 = Rows
// Clobbers r1, r3, r5 - r7
.draw_bitmap
    .bitmap_row
        LOD r1 r6 0            // row bits
        CMP r6 r0
        BRH EQ .bitmap_next_row
        STR r15 r3 1           // pixel Y (241)
        MOV r2 r7              // x
        ADD r6 r6 r6           // shift left, carry is the pixel
        BRH LT .bitmap_c0
            STR r15 r7 0
            STR r15 r0 2
        .bitmap_c0
        INC r7
        ADD r6 r6 r6           // shift left, carry is the pixel
        BRH LT .bitmap_c1
            STR r15 r7 0
            STR r15 r0 2
        .bitmap_c1
        INC r7
        ADD r6 r6 r6           // shift left, carry is the pixel
        BRH LT .bitmap_c2
            STR r15 r7 0
            STR r15 r0 2
        .bitmap_c2
        INC r7
        ADD r6 r6 r6           // shift left, carry is the pixel
        BRH LT .bitmap_c3
            STR r15 r7 0
            STR r15 r0 2
        .bitmap_c3
        INC r7
        ADD r6 r6 r6           // shift left, carry is the pixel
        BRH LT .bitmap_c4
            STR r15 r7 0
            STR r15 r0 2
        .bitmap_c4
        INC r7
        ADD r6 r6 r6           // shift left, carry is the pixel
        BRH LT .bitmap_c5
            STR r15 r7 0
            STR r15 r0 2
        .bitmap_c5
        INC r7
        ADD r6 r6 r6           // shift left, carry is the pixel
        BRH LT .bitmap_c6
            STR r15 r7 0
            STR r15 r0 2
        .bitmap_c6
        INC r7
        ADD r6 r6 r6           // shift left, carry is the pixel
        BRH LT .bitmap_c7
            STR r15 r7 0
            STR r15 r0 2
        .bitmap_c7
        .bitmap_next_row
        INC r1
        INC r3
        DEC r5
        BRH NE .bitmap_row
    RET