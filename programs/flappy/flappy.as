// >>>>>>>>>>>>>>>> Flappy <<<<<<<<<<<<<<<<
// 
// Author:      Nate-Wilkins
// Description: Tap W to flap through the gaps between the pipes.
//
// Features
// - Bird   :: Flap | Fall | Crash
// - Pipe   :: Spawn | Scroll | Gap
// - Score  :: Pass a Pipe => Number Display
//
// // // // // // // // // // // // // //
//
// >>>>>>>>>>>>>>>> Data <<<<<<<<<<<<<<<<
// 
// __Screen__
// W x H                         :: (32 x 32) = 1024
// r15                           :: I/O Base Address (240)
// Ground                        :: Row y = 0
//
// __Bird__
// Size                          :: 2 x 2 at X = 8 - 9
// r14                           :: Bottom Row => Y (2 - 29 is Alive)
// r13                           :: Velocity + 4 (7 => Up 3, 4 => Still, 1 => Down 3)
//
// __Score__
// r12                           :: Score (0 - 255)
//
// __Pipes__
// Size                          :: 3 Wide, Gap 10 Tall
// Spacing                       :: 18 Columns (Cycle is 36)
// r11                           :: Pointer => Pipe (2 per Pipe)
// Mem[2i]                       :: Pipe[i] X (Left Column)
// Mem[2i + 1]                   :: Pipe[i] Gap Y (Bottom Row of the Gap, 4 - 19)
// Mem[4]                        :: Previous Controller State (W Only)
//
// __Temporary__
// r1, r2, r3, r4, r5            :: Subroutines
// r10                           :: Collision Count
//
// __Controller__
// W                             :: Bit 3 (8)
//
// // // // // // // // // // // // // //
//
// >>>>>>>>>>>>>>>> Execution <<<<<<<<<<<<<<<<
//
// 1. Setup
//    - Assign Initial Data
//    - Assign Random Gap to every Pipe
// 2. Frame Loop
// 3. Clear Screen Buffer
// 4. Draw Ground
// 5. For each Pipe
//    1. Move Left
//    2. If Pipe left the Screen          => Respawn on the Right
//    3. If Pipe is just behind the Bird  => Increase Score
//    4. Draw Pipe
// 6. Poll Input                          => Flap (Only on a new Press)
// 7. Apply Gravity and Move the Bird
// 8. If Bird left the Board              => Game Over
// 9. If a Pixel of the Bird is on a Pipe => Game Over
// 10. Draw Bird
// 11. Flush Screen Buffer
// 12. Goto (Frame Loop)
// - [Flap]
//   1. Velocity = 7 (Up 3)
// - [Gravity]
//   1. Velocity - 1 (Stops at 1 => Down 3)
//   2. Y = Y + Velocity - 4
// - [Game Over]
//   1. Draw Text
//   2. Wait for W to be released, then pressed
//   3. Goto (Setup)
//
// Example:
//     Flap:       Velocity 7 6 5 4 3 2 1 1 1
//     Movement:   Up 3, 2, 1, Still, Down 1, 2, 3, 3, 3
//
// // // // // // // // // // // // // //

// >>>>>>>>>>>>>>>> Setup <<<<<<<<<<<<<<<<
//
.start
// >>>>> Environment
//
LDI r15 240        // I/O base (screen at 240+)
STR r0 r0 -3       // unsigned number mode (253)

// >>>>> Bird
//
LDI r14 16         // start in the middle
LDI r13 4          // not moving
LDI r12 0          // score
STR r0 r12 -6      // show number (250)

// >>>>> Input
//
// Remember the current state of W, so a held button does not flap
LOD r0 r1 -1       // controller (255)
LDI r2 8
AND r1 r2 r1
STR r0 r1 4

// >>>>> Pipes
//
LDI r1 32
STR r0 r1 0        // pipe 0 x
CAL .random_gap
STR r0 r2 1        // pipe 0 gap
LDI r1 14
STR r0 r1 2        // pipe 1 x
CAL .random_gap
STR r0 r2 3        // pipe 1 gap

// >>>>>>>>>>>>>>>> Game <<<<<<<<<<<<<<<<
//
.frame
    // >>>>> Clear
    //
    STR r15 r0 6       // clear screen buffer (246)

    // >>>>> Ground
    //
    STR r15 r0 1       // pixel Y = 0 (241)
    LDI r1 0
    .ground
        STR r15 r1 0       // pixel X (240)
        STR r15 r0 2       // write pixel (242)
        INC r1
        LDI r2 32
        CMP r1 r2
        BRH LT .ground

    // >>>>> Pipes
    //
    LDI r11 0
    .pipe
        LOD r11 r1 0       // r1 = x
        LOD r11 r2 1       // r2 = gap y
        DEC r1             // move left

        LDI r3 253
        CMP r1 r3
        BRH NE .skip_respawn
            LDI r1 33          // left the screen (x = -3), respawn on the right
            CAL .random_gap
        .skip_respawn

        LDI r3 5
        CMP r1 r3
        BRH NE .skip_score
            INC r12            // just behind the bird (x + 2 < 8)
            STR r0 r12 -6      // show number (250)
        .skip_score

        STR r11 r1 0       // save x
        STR r11 r2 1       // save gap y
        CAL .draw_pipe

        ADI r11 2
        LDI r3 4
        CMP r11 r3
        BRH LT .pipe

    // >>>>> Gravity
    //
    DEC r13
    BRH NE .skip_floor
        LDI r13 1          // fastest fall
    .skip_floor

    // >>>>> Input
    //
    LOD r0 r1 -1       // controller (255)
    LDI r2 8
    AND r1 r2 r1       // r1 = 8 if W is down
    LOD r0 r3 4        // previous state
    STR r0 r1 4        // save current state
    CMP r3 r0
    BRH NE .skip_flap  // was already down
    CMP r1 r0
    BRH EQ .skip_flap  // not pressed
        LDI r13 7          // flap
    .skip_flap

    // >>>>> Move
    //
    ADD r14 r13 r14
    ADI r14 -4

    // >>>>> Board
    //
    // Alive if (y - 2) is less than 28 (Unsigned), so y is 2 - 29
    MOV r14 r1
    ADI r1 -2
    LDI r2 28
    CMP r1 r2
    BRH GE .lose

    // >>>>> Crash
    //
    // Pipes are in the buffer, the bird is not yet. Any lit pixel under the bird is a pipe
    LDI r10 0
    LDI r1 8
    MOV r14 r2
    CAL .probe         // (8, y)
    INC r2
    CAL .probe         // (8, y + 1)
    LDI r1 9
    CAL .probe         // (9, y + 1)
    DEC r2
    CAL .probe         // (9, y)
    CMP r10 r0
    BRH EQ .alive
        CAL .draw_bird
        JMP .lose
    .alive

    // >>>>> Draw
    //
    CAL .draw_bird

    // >>>>> Flush
    //
    STR r15 r0 5       // flush screen buffer (245)
    JMP .frame

// >>>>>>>>>>>>>>>> Game Over <<<<<<<<<<<<<<<<
//
.lose
    STR r15 r0 5       // flush screen buffer (245)
    STR r0 r0 -7       // clear character buffer (249)
    LDI r1 "G"
    STR r15 r1 7       // write character (247)
    LDI r1 "A"
    STR r15 r1 7
    LDI r1 "M"
    STR r15 r1 7
    LDI r1 "E"
    STR r15 r1 7
    LDI r1 " "
    STR r15 r1 7
    LDI r1 "O"
    STR r15 r1 7
    LDI r1 "V"
    STR r15 r1 7
    LDI r1 "E"
    STR r15 r1 7
    LDI r1 "R"
    STR r15 r1 7
    STR r0 r0 -8       // flush character buffer (248)

    // >>>>> Release
    //
    .release
        LOD r0 r1 -1
        LDI r2 8
        AND r1 r2 r1
        BRH NE .release

    // >>>>> Press
    //
    .press
        LOD r0 r1 -1
        LDI r2 8
        AND r1 r2 r1
        BRH EQ .press

    // >>>>> Restart
    //
    STR r0 r0 -7       // clear character buffer (249)
    STR r0 r0 -8       // flush character buffer (248)
    JMP .start

// >>>>>>>>>>>>>>>> Pipes <<<<<<<<<<<<<<<<
//
// Random gap y (4 - 19)
// r2 = Gap Y
.random_gap
    LOD r0 r2 -2       // RNG (254)
    LDI r3 15
    AND r2 r3 r2
    ADI r2 4
    RET

// Draw one pipe (3 columns, skips columns off the screen)
// r1 = X, r2 = Gap Y
.draw_pipe
    LDI r3 3           // columns left
    .pipe_column
        LDI r4 32
        CMP r1 r4
        BRH GE .skip_pipe_column   // off the screen (negative wraps to 224 - 255)
        STR r15 r1 0       // pixel X

        // Bottom :: y = 1 -> gap (Exclusive)
        LDI r5 1
        .pipe_bottom
            CMP r5 r2
            BRH GE .pipe_bottom_done
            STR r15 r5 1       // pixel Y
            STR r15 r0 2       // write pixel
            INC r5
            JMP .pipe_bottom
        .pipe_bottom_done

        // Top :: y = gap + 10 -> 31
        MOV r2 r5
        ADI r5 10
        .pipe_top
            LDI r4 32
            CMP r5 r4
            BRH GE .skip_pipe_column
            STR r15 r5 1       // pixel Y
            STR r15 r0 2       // write pixel
            INC r5
            JMP .pipe_top
        .skip_pipe_column
        INC r1
        DEC r3
        BRH NE .pipe_column
    RET

// >>>>>>>>>>>>>>>> Bird <<<<<<<<<<<<<<<<
//
// Add the pixel at (r1, r2) to the Collision Count
.probe
    STR r15 r1 0       // pixel X
    STR r15 r2 1       // pixel Y
    LOD r15 r3 4       // load pixel (244)
    ADD r10 r3 r10
    RET

// Draw the 2 x 2 bird at (8, y)
.draw_bird
    LDI r1 8
    LDI r3 9
    MOV r14 r4
    INC r4
    STR r15 r1 0       // pixel X = 8
    STR r15 r14 1      // pixel Y = y
    STR r15 r0 2       // write pixel
    STR r15 r3 0       // pixel X = 9
    STR r15 r0 2       // write pixel
    STR r15 r4 1       // pixel Y = y + 1
    STR r15 r0 2       // write pixel
    STR r15 r1 0       // pixel X = 8
    STR r15 r0 2       // write pixel
    RET