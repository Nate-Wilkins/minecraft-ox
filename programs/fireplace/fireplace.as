// >>>>>>>>>>>>>>>> Fire <<<<<<<<<<<<<<<<
// 
// Author:      Nate-Wilkins
// Description: A campfire. Flames rise from a pile of logs and flicker out.
//
// Features
// - Logs  :: Base Log | Leaning Logs | Coals | Rings
// - Flame :: Spawn | Rise | Drift | Burn Out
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
// __Logs__
// r10                           :: Run => Y
// r13, r11                      :: Run => X Start, X End (Exclusive)
//
// __Flames__
// r12                           :: Flame Count * 4 (Buffer Length)
// r13                           :: Pointer => Flame
// r1, r2                        :: Current Flame => Location (x, y)
// r3                            :: Current Flame => Burn Out Height
//
// __Buffer__
// Mem[4i]                       :: Flame[i] X
// Mem[4i + 1]                   :: Flame[i] Y
// Mem[4i + 2]                   :: Flame[i] Burn Out Height
//
// __Logs Layout__               :: x = 4 -> 27, y = 0 -> 5
//
//     y = 5   .......####..####.......
//     y = 4   .....####.####.####.....
//     y = 3   ...##################...
//     y = 2   ########################
//     y = 1   #.####################.#
//     y = 0   ########################
//
// // // // // // // // // // // // // //
//
// >>>>>>>>>>>>>>>> Execution <<<<<<<<<<<<<<<<
//
// 1. Setup
//    - Assign Initial Data
//    - Draw Logs
//    - Zero every Flame (Respawns on the first frame)
// 2. Frame Loop
// 3. For each Flame
//    1. Erase Pixel at Flame Location
//    2. Rise (y + 1)
//    3. If Flame reached Burn Out Height => Respawn
//    4. Else Drift                       => Left | Right | Stay
//    5. Save Flame
//    6. Draw Pixel at Flame Location
// 4. Flush Screen Buffer
// 5. Goto (Frame Loop)
// - [Drift]
//   1. Random 0 => X - 1
//   2. Random 1 => X + 1
//   3. Random 2 | 3 => Stay
// - [Respawn]
//   1. X = Random (12 - 19) in the gap above the Logs
//   2. Y = 6
//   3. Burn Out Height = Random (12 - 27)
//
// // // // // // // // // // // // // //

// >>>>>>>>>>>>>>>> Setup <<<<<<<<<<<<<<<<
//
// >>>>> Environment
//
LDI r15 240        // I/O base (screen at 240+)
LDI r14 31         // mask for 5-bit coordinates
LDI r12 96         // FLAMES * 4  (96 = 24 flames, max 240)

// >>>>> Logs
//
// Base Log :: y = 0 -> 2, x = 4 -> 27
LDI r10 0
.logs_base
    LDI r13 4
    LDI r11 28
    CAL .draw_run
    INC r10
    LDI r9 3
    CMP r10 r9
    BRH LT .logs_base

// Rings :: Hollow Centre of each End of the Base Log
LDI r1 5
LDI r2 1
STR r15 r1 0       // pixel X (240)
STR r15 r2 1       // pixel Y (241)
STR r15 r0 3       // clear pixel (243)
LDI r1 26
STR r15 r1 0       // pixel X
STR r15 r2 1       // pixel Y
STR r15 r0 3       // clear pixel

// Left Log :: Leaning Up and Right
LDI r10 3
LDI r13 7
LDI r11 11
CAL .draw_run
LDI r10 4
LDI r13 9
LDI r11 13
CAL .draw_run
LDI r10 5
LDI r13 11
LDI r11 15
CAL .draw_run

// Right Log :: Leaning Up and Left
LDI r10 3
LDI r13 21
LDI r11 25
CAL .draw_run
LDI r10 4
LDI r13 19
LDI r11 23
CAL .draw_run
LDI r10 5
LDI r13 17
LDI r11 21
CAL .draw_run

// Coals :: Between the Leaning Logs
LDI r10 3
LDI r13 11
LDI r11 21
CAL .draw_run
LDI r10 4
LDI r13 14
LDI r11 18
CAL .draw_run

// >>>>> Flames
//
// Zero every Flame (Respawns on the first frame)
LDI r13 0
.init
    STR r13 r0 0       // x
    STR r13 r0 1       // y
    STR r13 r0 2       // burn out height
    ADI r13 4
    CMP r13 r12
    BRH LT .init

// >>>>>>>>>>>>>>>> Game <<<<<<<<<<<<<<<<
//
.frame
    LDI r13 0

    .flame
        // >>>>> Load
        //
        LOD r13 r1 0       // r1 = x
        LOD r13 r2 1       // r2 = y
        LOD r13 r3 2       // r3 = burn out height

        // >>>>> Erase
        //
        STR r15 r1 0       // pixel X
        STR r15 r2 1       // pixel Y
        STR r15 r0 3       // clear old pixel (243)

        // >>>>> Rise
        //
        INC r2
        CMP r2 r3
        BRH GE .respawn

        // >>>>> Drift
        //
        LOD r0 r4 -2       // RNG (254)
        LDI r11 3
        AND r4 r11 r4      // random 0 - 3
        BRH NE .drift_right
            DEC r1             // 0 => left
            JMP .draw
        .drift_right
            LDI r10 1
            CMP r4 r10
            BRH NE .draw
                INC r1             // 1 => right
                JMP .draw

        // >>>>> Respawn
        //
        .respawn
            LOD r0 r1 -2       // random column in the gap above the logs
            LDI r11 7
            AND r1 r11 r1
            ADI r1 12          // x = 12 - 19
            LDI r2 6           // just above the logs
            LOD r0 r3 -2
            LDI r11 15
            AND r3 r11 r3
            ADI r3 12          // burn out height = 12 - 27

        // >>>>> Draw
        //
        .draw
            AND r1 r14 r1      // keep x on screen
            STR r13 r1 0       // save x
            STR r13 r2 1       // save y
            STR r13 r3 2       // save burn out height
            STR r15 r1 0       // pixel X
            STR r15 r2 1       // pixel Y
            STR r15 r0 2       // write pixel (242)

        // >>>>> Next Flame
        //
        ADI r13 4
        CMP r13 r12
        BRH LT .flame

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