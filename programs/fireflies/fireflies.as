// >>>>>>>>>>>>>>>> Fireflies <<<<<<<<<<<<<<<<
// 
// Author:      Nate-Wilkins
// Description: Fireflies drift in circles around the display and glow on and off.
//
// Features
// - Fireflies :: 8 | Circles | Ellipses | Both Directions | 3 Speeds
// - Glow      :: Dim (1 Pixel) | Bright (Plus) | Dark
//
// // // // // // // // // // // // // //
//
// >>>>>>>>>>>>>>>> Data <<<<<<<<<<<<<<<<
// 
// __Screen__
// W x H                         :: (32 x 32) = 1024
// r15                           :: I/O Base Address (240)
//
// __Orbit__
// Angle                         :: 0 - 63 (64 Steps for a full Circle, 0 is Right, 16 is Up)
// Table                         :: T[a] = 16 + Round(14 * Cos(a)), Mem[64 + a]
//                                  y uses the Angle + 48, which is Sin
// Radius                        :: Table Value (Radius 14) plus a Bias, Shifted Right k times
//                                  k = 0 => Radius 14 | k = 1 => Radius 7 | k = 2 => Radius 4
// Bias                          :: (16 << k) - 16 => 0, 16, 48 (Keeps the Center at 16 when Shifted)
// Center                        :: (Center - 16) is added to the Result (Offset ox, oy)
//
// __Firefly__ (8 Bytes at Mem[128 + 8 * Firefly])
// Mem[+0]                       :: Angle
// Mem[+1]                       :: Blink Counter (Pattern Step = Counter & 15)
// Mem[+2]                       :: Direction + Mask * 2 (Direction 1 Angle Up, 0 Angle Down)
//                                  Moves when (Frame & Mask) == 0 => Mask 0 Fast | 1 Medium | 3 Slow
// Mem[+3], Mem[+4]              :: k of x and y (Radius)
// Mem[+5], Mem[+6]              :: Offset of x and y (Center - 16)
//
// __Memory__
// Mem[4 - 6]                    :: Bias of k = 0, 1, 2
// Mem[8 - 23]                   :: Glow Pattern (0 Dark, 1 Dim, 2 Bright)
// Mem[32 - 48]                  :: Quarter of the Table (Setup only)
// Mem[64 - 127]                 :: Table
// Mem[128 - 191]                :: Fireflies
//
// __Registers__
// r10                           :: Frame Counter
// r8                            :: Pointer => Firefly
// r7                            :: Fireflies Left
// r9                            :: Delay
// r1, r2, r3, r4, r5, r6        :: Temporary
//
// // // // // // // // // // // // // //
//
// >>>>>>>>>>>>>>>> Execution <<<<<<<<<<<<<<<<
//
// 1. Setup
//    - Write the Bias, the Glow Pattern and the Orbit Table to RAM
//    - Write the 8 Fireflies to RAM
// 2. Frame Loop
// 3. Clear Screen Buffer
// 4. For each Firefly
//    1. Move: Angle + 1 or - 1 (Wraps at 64) when (Frame & Mask) == 0, Blink Counter + 1
//    2. Glow: Pattern[Counter & 15]               => Dark | Dim | Bright
//    3. Position: x = ((T[Angle] + Bias(kx)) >> kx) + ox
//                 y = ((T[Angle + 48] + Bias(ky)) >> ky) + oy
//    4. Draw: Dim => 1 Pixel, Bright => Plus (5 Pixels)
// 5. Flush Screen Buffer
// 6. Wait, Goto (Frame Loop)
//
// Example:
//     Angle 0, k = 0:   x = 16 + 14 = 30, y = 16 + 0 = 16  (Right)
//     Angle 16, k = 1:  x = ((16 + 16) >> 1) + 0 = 16, y = ((30 + 16) >> 1) = 23  (Up, Radius 7)
//
// // // // // // // // // // // // // //

// >>>>>>>>>>>>>>>> Setup <<<<<<<<<<<<<<<<
//
// >>>>> Environment
//
LDI r15 240        // I/O base (screen at 240+)
LDI r10 0          // frame counter
STR r0 r0 -7       // clear character buffer (249)
LDI r1 "F"
STR r15 r1 7       // write character (247)
LDI r1 "I"
STR r15 r1 7
LDI r1 "R"
STR r15 r1 7
LDI r1 "E"
STR r15 r1 7
LDI r1 "F"
STR r15 r1 7
LDI r1 "L"
STR r15 r1 7
LDI r1 "I"
STR r15 r1 7
LDI r1 "E"
STR r15 r1 7
LDI r1 "S"
STR r15 r1 7
STR r0 r0 -8       // flush character buffer (248)

// >>>>> Bias :: Mem[4 - 6]
//
LDI r2 4
STR r2 r0 0
LDI r1 16
STR r2 r1 1
LDI r1 48
STR r2 r1 2

// >>>>> Glow Pattern :: Mem[8 - 23] => 0 Dark, 1 Dim, 2 Bright
//
LDI r2 8
LDI r1 1
STR r2 r1 0
LDI r1 1
STR r2 r1 1
LDI r1 2
STR r2 r1 2
LDI r1 2
STR r2 r1 3
LDI r1 2
STR r2 r1 4
LDI r1 2
STR r2 r1 5
LDI r1 1
STR r2 r1 6
LDI r1 1
STR r2 r1 7
LDI r2 16
LDI r1 1
STR r2 r1 0
STR r2 r0 1
STR r2 r0 2
STR r2 r0 3
LDI r1 1
STR r2 r1 4
LDI r1 1
STR r2 r1 5
LDI r1 1
STR r2 r1 6
LDI r1 1
STR r2 r1 7

// >>>>> Quarter Table :: Mem[32 - 48] => 14 * Cos for the Angles 0 - 16
//
LDI r2 32
LDI r1 14
STR r2 r1 0
LDI r1 14
STR r2 r1 1
LDI r1 14
STR r2 r1 2
LDI r1 13
STR r2 r1 3
LDI r1 13
STR r2 r1 4
LDI r1 12
STR r2 r1 5
LDI r1 12
STR r2 r1 6
LDI r1 11
STR r2 r1 7
LDI r2 40
LDI r1 10
STR r2 r1 0
LDI r1 9
STR r2 r1 1
LDI r1 8
STR r2 r1 2
LDI r1 7
STR r2 r1 3
LDI r1 5
STR r2 r1 4
LDI r1 4
STR r2 r1 5
LDI r1 3
STR r2 r1 6
LDI r1 1
STR r2 r1 7
LDI r2 48
STR r2 r0 0

// >>>>> Table :: Mem[64 - 127] => T[a] = 16 + 14 * Cos(a), from the Quarter by Symmetry
//
LDI r2 64
LDI r1 30
STR r2 r1 0        // T[0]
LDI r2 96
LDI r1 2
STR r2 r1 0        // T[32]
LDI r1 33          // pointer => Quarter (1)
LDI r5 65          // pointer => T[i]
LDI r6 95          // pointer => T[32 - i]
LDI r7 97          // pointer => T[32 + i]
LDI r8 127         // pointer => T[64 - i]
LDI r9 16          // angles left
.table
    LOD r1 r2 0        // 14 * Cos
    LDI r3 16
    ADD r3 r2 r4       // 16 + Cos
    SUB r3 r2 r3       // 16 - Cos
    STR r5 r4 0        // T[i]
    STR r6 r3 0        // T[32 - i]
    STR r7 r3 0        // T[32 + i]
    STR r8 r4 0        // T[64 - i]
    INC r1
    INC r5
    DEC r6
    INC r7
    DEC r8
    DEC r9
    BRH NE .table

// >>>>> Fireflies :: Angle, Blink Counter, Direction + Mask * 2, kx, ky, Offset x, Offset y
//
// Firefly 1 :: center (16, 16), radius 14 x 14, up the angle, moves every 4 frames
LDI r2 128
STR r2 r0 0
STR r2 r0 1
LDI r1 7
STR r2 r1 2
STR r2 r0 3
STR r2 r0 4
STR r2 r0 5
STR r2 r0 6
// Firefly 2 :: center (16, 16), radius 14 x 14, down the angle, moves every 2 frames
LDI r2 136
LDI r1 32
STR r2 r1 0
LDI r1 5
STR r2 r1 1
LDI r1 2
STR r2 r1 2
STR r2 r0 3
STR r2 r0 4
STR r2 r0 5
STR r2 r0 6
// Firefly 3 :: center (16, 16), radius 14 x 7, up the angle, moves every 2 frames
LDI r2 144
LDI r1 16
STR r2 r1 0
LDI r1 9
STR r2 r1 1
LDI r1 3
STR r2 r1 2
STR r2 r0 3
LDI r1 1
STR r2 r1 4
STR r2 r0 5
STR r2 r0 6
// Firefly 4 :: center (16, 16), radius 7 x 14, down the angle, moves every 4 frames
LDI r2 152
LDI r1 48
STR r2 r1 0
LDI r1 3
STR r2 r1 1
LDI r1 6
STR r2 r1 2
LDI r1 1
STR r2 r1 3
STR r2 r0 4
STR r2 r0 5
STR r2 r0 6
// Firefly 5 :: center (9, 16), radius 7 x 7, up the angle, moves every frame
LDI r2 160
LDI r1 8
STR r2 r1 0
LDI r1 12
STR r2 r1 1
LDI r1 1
STR r2 r1 2
LDI r1 1
STR r2 r1 3
LDI r1 1
STR r2 r1 4
LDI r1 249
STR r2 r1 5
STR r2 r0 6
// Firefly 6 :: center (23, 16), radius 7 x 7, down the angle, moves every 2 frames
LDI r2 168
LDI r1 40
STR r2 r1 0
LDI r1 7
STR r2 r1 1
LDI r1 2
STR r2 r1 2
LDI r1 1
STR r2 r1 3
LDI r1 1
STR r2 r1 4
LDI r1 7
STR r2 r1 5
STR r2 r0 6
// Firefly 7 :: center (16, 24), radius 4 x 4, up the angle, moves every frame
LDI r2 176
LDI r1 24
STR r2 r1 0
LDI r1 1
STR r2 r1 1
LDI r1 1
STR r2 r1 2
LDI r1 2
STR r2 r1 3
LDI r1 2
STR r2 r1 4
STR r2 r0 5
LDI r1 8
STR r2 r1 6
// Firefly 8 :: center (16, 8), radius 4 x 4, down the angle, moves every 2 frames
LDI r2 184
LDI r1 56
STR r2 r1 0
LDI r1 11
STR r2 r1 1
LDI r1 2
STR r2 r1 2
LDI r1 2
STR r2 r1 3
LDI r1 2
STR r2 r1 4
STR r2 r0 5
LDI r1 248
STR r2 r1 6

// >>>>>>>>>>>>>>>> Game <<<<<<<<<<<<<<<<
//
.frame
    INC r10                    // frame
    STR r15 r0 6               // clear screen buffer (246)
    LDI r8 128                 // pointer => first firefly
    LDI r7 8                   // fireflies left
    .firefly
        CAL .move
        CAL .draw_firefly
        ADI r8 8
        DEC r7
        BRH NE .firefly
    STR r15 r0 5               // flush screen buffer (245)

    // >>>>> Wait
    //
    LDI r9 100
    .wait
        DEC r9
        BRH NE .wait
    JMP .frame

// >>>>>>>>>>>>>>>> Firefly <<<<<<<<<<<<<<<<
//
// Move the firefly along its orbit and advance its blink
// r8 = Pointer => Firefly, Clobbers r1 - r3
.move
    LOD r8 r1 2                // direction + mask * 2
    RSH r1 r2
    LDI r3 3
    AND r2 r3 r2               // mask
    AND r10 r2 r2
    BRH NE .blink_step         // does not move this frame
    LOD r8 r2 0                // angle
    LDI r3 1
    AND r1 r3 r3               // direction
    BRH EQ .angle_down
        INC r2
        JMP .angle_store
    .angle_down
        DEC r2
    .angle_store
    LDI r3 63
    AND r2 r3 r2               // wraps at 64
    STR r8 r2 0
    .blink_step
    LOD r8 r2 1
    INC r2
    STR r8 r2 1
    RET

// Draw the firefly, how it glows depends on the blink counter
// r8 = Pointer => Firefly, Clobbers r1 - r6
.draw_firefly
    LOD r8 r1 1                // blink counter
    LDI r2 15
    AND r1 r2 r1
    ADI r1 8                   // pointer => glow pattern
    LOD r1 r6 0                // glow (0 Dark, 1 Dim, 2 Bright)
    CMP r6 r0
    BRH EQ .draw_done          // dark

    // >>>>> x
    //
    LOD r8 r1 0                // angle
    ADI r1 64                  // pointer => T[angle]
    LOD r1 r2 0
    LOD r8 r4 3                // kx
    LOD r4 r5 4                // bias of kx
    ADD r2 r5 r2
    CMP r4 r0
    BRH EQ .x_done
    .x_shift
        RSH r2 r2
        DEC r4
        BRH NE .x_shift
    .x_done
    LOD r8 r5 5
    ADD r2 r5 r2               // x

    // >>>>> y
    //
    LOD r8 r1 0                // angle
    ADI r1 48
    LDI r5 63
    AND r1 r5 r1               // angle + 48 (Sin)
    ADI r1 64                  // pointer => T[angle + 48]
    LOD r1 r3 0
    LOD r8 r4 4                // ky
    LOD r4 r5 4                // bias of ky
    ADD r3 r5 r3
    CMP r4 r0
    BRH EQ .y_done
    .y_shift
        RSH r3 r3
        DEC r4
        BRH NE .y_shift
    .y_done
    LOD r8 r5 6
    ADD r3 r5 r3               // y

    // >>>>> Draw
    //
    STR r15 r2 0               // pixel X (240)
    STR r15 r3 1               // pixel Y (241)
    STR r15 r0 2               // write pixel (242)
    LDI r4 2
    CMP r6 r4
    BRH NE .draw_done          // dim, one pixel
    INC r2
    STR r15 r2 0
    STR r15 r0 2               // (x + 1, y)
    DEC r2
    DEC r2
    STR r15 r2 0
    STR r15 r0 2               // (x - 1, y)
    INC r2
    STR r15 r2 0               // x
    INC r3
    STR r15 r3 1
    STR r15 r0 2               // (x, y + 1)
    DEC r3
    DEC r3
    STR r15 r3 1
    STR r15 r0 2               // (x, y - 1)
    .draw_done
    RET