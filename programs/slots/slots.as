// >>>>>>>>>>>>>>>> Slots <<<<<<<<<<<<<<<<
// 
// Author:      Nate-Wilkins
// Description: A slot machine. Three reels spin and stop one after the other.
//
// Features
// - Reels   :: 3 Columns | Spin | Stop
// - Symbols :: Star | Triangle | Square | Circle
// - Score   :: 3 in a Row => Number Display
//
// // // // // // // // // // // // // //
//
// >>>>>>>>>>>>>>>> Data <<<<<<<<<<<<<<<<
// 
// __Screen__
// W x H                         :: (32 x 32) = 1024
// r15                           :: I/O Base Address (240)
//
// __Reels__
// Frame                         :: A Bar (9 Pixels) above and below each Reel at x = 1, 11, 21 and y = 10, 20
// Symbol                        :: 7 x 7 Pixels between the Bars at y = 12 - 18
// r13, r12, r11                 :: Reel 1, 2, 3 => Symbol (0 - 3)
// r10                           :: Spin Frame Counter
// r14                           :: Score (0 - 255)
//
// __Symbols__
// 0 :: Star      => 3 in a Row scores 20
// 1 :: Triangle  => 3 in a Row scores 10
// 2 :: Square    => 3 in a Row scores 10
// 3 :: Circle    => 3 in a Row scores 10
//
// __Memory__
// Mem[0 - 2]                    :: Spin Frames of Reel 1, 2, 3 (Stops when the Counter is past it)
// Mem[4 - 7]                    :: Score for 3 in a Row of Symbol 0 - 3 (20, 10, 10, 10)
// Mem[8 + Symbol * 8 + Row]     :: Symbol Bitmap, Rows from Bottom to Top (7 Rows of 7 Bits)
//
// __Draw__
// r1                            :: Symbol (Draw Symbol), Temporary
// r2                            :: Frame X (Left Edge)
// r3, r4, r5, r6, r7, r8, r9    :: Temporary (Pointer, Y, Bits, X, Columns, Rows, Mask)
//
// __Controller__
// Spin :: Up (W) 8 | A Button (J) 32
//
// // // // // // // // // // // // // //
//
// >>>>>>>>>>>>>>>> Execution <<<<<<<<<<<<<<<<
//
// 1. Setup
//    - Assign Initial Data
//    - Write the Score Table and the Symbol Bitmaps to RAM
//    - Draw the 3 Frames (Bars) and the first Symbols
// 2. Game Loop
// 3. Wait for the Spin Button to be Released, then Pressed
// 4. Spin
//    1. Random Start Symbol and Random Stop Frame for every Reel
//    2. Each Frame, every Reel that has not Stopped shows its Next Symbol
//    3. Reel 1 Stops first, then Reel 2, then Reel 3
// 5. Check the Reels
//    1. 3 of the same Symbol          => Add the Score of that Symbol
//    2. Score 20 (3 Stars)            => "JACKPOT"
//    3. Score 10                      => "WIN"
//    4. No Match                      => "NO WIN"
// 6. Goto (Game Loop)
// - [Draw Symbol]
//   1. Every Pixel of the 7 x 7 Area is written or cleared
//      so the old Symbol never needs to be erased
// - [Random Stop]
//   1. A Reel runs for a Base Number of Frames plus 0 - 3
//   2. Base is 6, 10 and 14 so the Reels stop left to right
//
// Example:
//     Reels:      | Star | Star | Star |
//     Result:     3 in a Row => Score + 20 => "JACKPOT"
//     Reels:      | Circle | Circle | Circle |
//     Result:     3 in a Row => Score + 10 => "WIN"
//     Reels:      | Square | Square | Star |
//     Result:     No Match => "NO WIN"
//
// // // // // // // // // // // // // //

// >>>>>>>>>>>>>>>> Setup <<<<<<<<<<<<<<<<
//
// >>>>> Environment
//
LDI r15 240        // I/O base (screen at 240+)
STR r0 r0 -3       // unsigned number mode (253)
LDI r14 0
STR r0 r14 -6      // show number (250)

// >>>>> Score Table
//
LDI r1 20
STR r0 r1 4        // Star
LDI r1 10
STR r0 r1 5        // Triangle
STR r0 r1 6        // Square
STR r0 r1 7        // Circle

// >>>>> Symbols :: 7 Rows from Bottom to Top
//
LDI r2 8           // Star
LDI r1 99          // ##...##
STR r2 r1 0
LDI r1 54          // .##.##.
STR r2 r1 1
LDI r1 28          // ..###..
STR r2 r1 2
LDI r1 62          // .#####.
STR r2 r1 3
LDI r1 127         // #######
STR r2 r1 4
LDI r1 28          // ..###..
STR r2 r1 5
LDI r1 8           // ...#...
STR r2 r1 6
LDI r2 16          // Triangle
LDI r1 127         // #######
STR r2 r1 0
STR r2 r1 1
LDI r1 62          // .#####.
STR r2 r1 2
STR r2 r1 3
LDI r1 28          // ..###..
STR r2 r1 4
STR r2 r1 5
LDI r1 8           // ...#...
STR r2 r1 6
LDI r2 24          // Square
LDI r1 127         // #######
STR r2 r1 0
STR r2 r1 1
STR r2 r1 2
STR r2 r1 3
STR r2 r1 4
STR r2 r1 5
STR r2 r1 6
LDI r2 32          // Circle
LDI r1 28          // ..###..
STR r2 r1 0
STR r2 r1 6
LDI r1 34          // .#...#.
STR r2 r1 1
STR r2 r1 5
LDI r1 65          // #.....#
STR r2 r1 2
STR r2 r1 3
STR r2 r1 4

// >>>>> Reels
//
LDI r2 1
CAL .draw_frame
LDI r2 11
CAL .draw_frame
LDI r2 21
CAL .draw_frame
LDI r13 0          // Star
LDI r12 1          // Triangle
LDI r11 3          // Circle
CAL .show_reels
CAL .say_press

// >>>>>>>>>>>>>>>> Game <<<<<<<<<<<<<<<<
//
.loop
    // >>>>> Wait for the Button
    //
    .wait_release
        LOD r0 r1 -1           // controller (255)
        LDI r2 40
        AND r1 r2 r1
        BRH NE .wait_release
    .wait_press
        LOD r0 r1 -1
        LDI r2 40
        AND r1 r2 r1
        BRH EQ .wait_press

    CAL .spin
    CAL .result
    JMP .loop

// >>>>>>>>>>>>>>>> Spin <<<<<<<<<<<<<<<<
//
.spin
    STR r0 r0 -7           // clear character buffer (249)
    STR r0 r0 -8           // flush character buffer (248)

    // >>>>> Random Start Symbols
    //
    LDI r3 3
    LOD r0 r1 -2           // RNG (254)
    AND r1 r3 r13
    LOD r0 r1 -2
    AND r1 r3 r12
    LOD r0 r1 -2
    AND r1 r3 r11

    // >>>>> Random Stop Frames :: 6 - 9, 10 - 13, 14 - 17
    //
    LOD r0 r1 -2
    AND r1 r3 r1
    ADI r1 6
    STR r0 r1 0
    LOD r0 r1 -2
    AND r1 r3 r1
    ADI r1 10
    STR r0 r1 1
    LOD r0 r1 -2
    AND r1 r3 r1
    ADI r1 14
    STR r0 r1 2

    LDI r10 0
    .spin_frame
        INC r10

        // >>>>> Reel 1
        //
        LOD r0 r1 0
        CMP r1 r10
        BRH LT .skip_reel_1        // already stopped
            INC r13
            LDI r3 3
            AND r13 r3 r13         // next symbol (wraps 3 -> 0)
            MOV r13 r1
            LDI r2 1
            CAL .draw_symbol
        .skip_reel_1

        // >>>>> Reel 2
        //
        LOD r0 r1 1
        CMP r1 r10
        BRH LT .skip_reel_2
            INC r12
            LDI r3 3
            AND r12 r3 r12
            MOV r12 r1
            LDI r2 11
            CAL .draw_symbol
        .skip_reel_2

        // >>>>> Reel 3
        //
        LOD r0 r1 2
        CMP r1 r10
        BRH LT .skip_reel_3
            INC r11
            LDI r3 3
            AND r11 r3 r11
            MOV r11 r1
            LDI r2 21
            CAL .draw_symbol
        .skip_reel_3

        STR r15 r0 5           // flush screen buffer (245)

        // >>>>> Delay :: slows the Spin
        //
        LDI r1 100
        .spin_wait
            DEC r1
            BRH NE .spin_wait

        LOD r0 r1 2
        CMP r10 r1
        BRH LT .spin_frame     // until the last Reel has stopped
    RET

// >>>>>>>>>>>>>>>> Result <<<<<<<<<<<<<<<<
//
.result
    CMP r13 r12
    BRH NE .no_win
    CMP r12 r11
    BRH NE .no_win
    LOD r13 r1 4               // score of the Symbol (Mem[4 + Symbol])
    ADD r14 r1 r14
    STR r0 r14 -6              // show number (250)
    LDI r2 20
    CMP r1 r2
    BRH EQ .say_jackpot
    JMP .say_win
    .no_win
    JMP .say_no_win

// >>>>>>>>>>>>>>>> Text <<<<<<<<<<<<<<<<
//
.say_press
    STR r0 r0 -7               // clear character buffer (249)
    LDI r1 "P"
    STR r15 r1 7               // write character (247)
    LDI r1 "R"
    STR r15 r1 7
    LDI r1 "E"
    STR r15 r1 7
    LDI r1 "S"
    STR r15 r1 7
    STR r15 r1 7
    LDI r1 " "
    STR r15 r1 7
    LDI r1 "W"
    STR r15 r1 7
    STR r0 r0 -8               // flush character buffer (248)
    RET
.say_jackpot
    STR r0 r0 -7
    LDI r1 "J"
    STR r15 r1 7
    LDI r1 "A"
    STR r15 r1 7
    LDI r1 "C"
    STR r15 r1 7
    LDI r1 "K"
    STR r15 r1 7
    LDI r1 "P"
    STR r15 r1 7
    LDI r1 "O"
    STR r15 r1 7
    LDI r1 "T"
    STR r15 r1 7
    STR r0 r0 -8
    RET
.say_win
    STR r0 r0 -7
    LDI r1 "W"
    STR r15 r1 7
    LDI r1 "I"
    STR r15 r1 7
    LDI r1 "N"
    STR r15 r1 7
    STR r0 r0 -8
    RET
.say_no_win
    STR r0 r0 -7
    LDI r1 "N"
    STR r15 r1 7
    LDI r1 "O"
    STR r15 r1 7
    LDI r1 " "
    STR r15 r1 7
    LDI r1 "W"
    STR r15 r1 7
    LDI r1 "I"
    STR r15 r1 7
    LDI r1 "N"
    STR r15 r1 7
    STR r0 r0 -8
    RET

// >>>>>>>>>>>>>>>> Graphics <<<<<<<<<<<<<<<<
//
// Draw the 3 symbols of the reels and flush
.show_reels
    MOV r13 r1
    LDI r2 1
    CAL .draw_symbol
    MOV r12 r1
    LDI r2 11
    CAL .draw_symbol
    MOV r11 r1
    LDI r2 21
    CAL .draw_symbol
    STR r15 r0 5               // flush screen buffer (245)
    RET

// Draw a 7 x 7 symbol between the bars at x = r2 + 1 to r2 + 7, y = 12 - 18
// r1 = Symbol (0 - 3), r2 = Frame X
// Clobbers r1, r3 - r9
.draw_symbol
    MOV r1 r3
    ADD r3 r3 r3
    ADD r3 r3 r3
    ADD r3 r3 r3
    ADI r3 8                   // pointer => bitmap of the symbol
    LDI r4 12                  // y of the bottom row
    LDI r8 7                   // rows left
    LDI r9 1                   // bit mask
    .symbol_row
        LOD r3 r5 0            // row bits
        STR r15 r4 1           // pixel Y (241)
        MOV r2 r6
        ADI r6 7               // x of the right most pixel
        LDI r7 7               // columns left
        .symbol_pixel
            STR r15 r6 0           // pixel X (240)
            AND r5 r9 r1
            BRH EQ .symbol_clear
                STR r15 r0 2           // write pixel (242)
                JMP .symbol_next
            .symbol_clear
                STR r15 r0 3           // clear pixel (243)
            .symbol_next
            RSH r5 r5
            DEC r6
            DEC r7
            BRH NE .symbol_pixel
        INC r3
        INC r4
        DEC r8
        BRH NE .symbol_row
    RET

// Draw the bars above and below a reel
// r2 = Frame X (Left Edge)
.draw_frame
    MOV r2 r8
    MOV r8 r1
    LDI r2 10
    LDI r3 9
    CAL .run                   // bottom bar
    MOV r8 r1
    LDI r2 20
    LDI r3 9
    CAL .run                   // top bar
    RET

// Horizontal run of pixels
// r1 = X Start, r2 = Y, r3 = Width (1 or more)
.run
    STR r15 r2 1               // pixel Y
    .run_pixel
        STR r15 r1 0               // pixel X
        STR r15 r0 2               // write pixel
        INC r1
        DEC r3
        BRH NE .run_pixel
    RET