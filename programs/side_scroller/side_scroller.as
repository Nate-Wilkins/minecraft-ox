// >>>>>>>>>>>>>>>> Platformer <<<<<<<<<<<<<<<<
// 
// Author:      Nate-Wilkins
// Description: A side scroller. Run and jump across platforms scoring points as you go!
//
// Features
// - Player  :: Run | Jump | Fall | Respawn
// - Map     :: Ground | Pits | Pipes | Platforms
// - Section :: 5 Sections (32 x 32) | Next | Previous
// - Coins   :: 3 per Section | Collect | Score
// - Goal    :: Flag Pole => Win
//
// // // // // // // // // // // // // //
//
// >>>>>>>>>>>>>>>> Data <<<<<<<<<<<<<<<<
// 
// __Screen__
// W x H                         :: (32 x 32) = 1024
// r15                           :: I/O Base Address (240)
// Origin                        :: Bottom Left (Up is Y + 1)
//
// __Player__
// Size                          :: 1 x 2 Pixels (Feet at Y, Head at Y + 1)
// r14                           :: X (0 - 31)
// r13                           :: Y => Feet (2 - 29)
// r12                           :: Velocity + 4 (7 => Up 3, 4 => Still, 1 => Down 3)
// r11                           :: Section (0 - 4)
// r10                           :: Coins Collected (0 - 15)
// r9                            :: Tick Counter
//
// __Frame__
// r7, r8                        :: Old Location (x, y)
// r1, r2, r3, r5, r6            :: Temporary
// r4                            :: Pixels left to move (Vertical)
//
// __Coins__
// Mem[0, 1]                     :: Player Feet, Head => Was the Pixel lit before (Platform)
// Mem[8 + Section * 8 + 0, 1]   :: Coin 1 => (x, y)
// Mem[8 + Section * 8 + 2, 3]   :: Coin 2 => (x, y)
// Mem[8 + Section * 8 + 4, 5]   :: Coin 3 => (x, y)
// x = 255                       :: Collected
// Spacing                       :: 3 Coins per Section, 6 or more Pixels apart
// Pixel                         :: Drawn as a lit Pixel, but never Solid
//                                  (Probes that find a lit Pixel check the Coin list)
//
// __Map__
// Ground                        :: Rows y = 0 - 1 (Player stands at y = 2)
// Pit                           :: A Gap in the Ground (Falling to y = 0 => Respawn)
// Platform                      :: 1 Pixel Thick, Can be jumped up through
// Pipe                          :: 2 Wide, Blocks the Player from the Side
// Pixels                        :: A lit Pixel is Solid (Read back with Load Pixel), except Coins
//
// __Controller__
// Jump  :: Up (W) 8 | A Button (J) 32
// Left  :: Left (A) 1
// Right :: Right (D) 4
//
// __Sections__
// 1 :: Pipe and Platform
// 2 :: Pit with a Stepping Stone
// 3 :: Floating Platforms over a Pit
// 4 :: Pipes, Platform and a Pit
// 5 :: Climb to the Flag Pole => Win
//
// // // // // // // // // // // // // //
//
// >>>>>>>>>>>>>>>> Execution <<<<<<<<<<<<<<<<
//
// 1. Setup
//    - Assign Initial Data
//    - Write the Coins of every Section to RAM
//    - Draw Section 1
// 2. Game Loop
// 3. Wait for the Frame (Every 8 Ticks)
// 4. Poll Game Input                       => Left | Right
// 5. Move Horizontally One Pixel
//    1. If Pixels in the Way (Feet, Head)  => Stay
//    2. If Edge of the Section             => Next | Previous Section
//    3. Collect the Coins on the Player
//    4. If Flag Pole Reached               => Win
// 6. If Standing on a Pixel                => Jump (Velocity = 7) | Still
//    Else Gravity (Velocity - 1, Stops at 1)
// 7. Move Vertically One Pixel at a time (Velocity - 4 Pixels)
//    1. Up   => Stop at the Top of the Screen
//    2. Down => Stop on a Pixel (Land)
//    3. Down => Reached y = 0 (Pit)        => Respawn
//    4. Collect the Coins on the Player after every Pixel
// 8. Erase the Old Player (Keep Pixels that were lit before, like Platforms)
//    Draw the New Player, Flush Screen Buffer
// 9. Goto (Game Loop)
// - [Jump]
//   1. Velocity 7 6 5 4 3 2 1 1 1
//   2. Movement Up 3, 2, 1, Still, Down 1, 2, 3, 3, 3
//   3. Height 6 Pixels, Distance about 7 Pixels
// - [Section]
//   1. Clear Screen Buffer
//   2. Draw the Ground, Pipes and Platforms
//   3. Draw the Coins that are not Collected
//   4. Draw the Player and Flush
// - [Collect]
//   1. A Coin on the Feet or the Head of the Player is Collected
//   2. Clear its Pixel, Mark it Collected (x = 255)
//   3. Increase Coins and Show it on the Number Display
// - [Respawn]
//   1. X = 2, Y = 2, Velocity = Still
//   2. Draw the Section again
//
// Example:
//     Ground:     y = 1 is lit, Player Feet at y = 2
//     Probe:      Load Pixel at (x, y - 1) => lit => Standing
//     Jump:       Velocity 7 6 5 4 3 2 1 => Feet at y = 5, 7, 8, 8, 7, 5, 2
//
// // // // // // // // // // // // // //

// >>>>>>>>>>>>>>>> Setup <<<<<<<<<<<<<<<<
//
// >>>>> Environment
//
LDI r15 240        // I/O base (screen at 240+)
STR r0 r0 -3       // unsigned number mode (253)

// >>>>> Player
//
LDI r14 2
LDI r13 2
LDI r12 4          // not moving
LDI r11 0          // section 1
LDI r10 0          // coins collected
LDI r9 0           // tick counter
STR r0 r10 -6      // show number (250)

// >>>>> Coins
//
// 3 per section, (x, y) pairs at Mem[8 + Section * 8], Spaced out across the Section
LDI r2 8           // section 1
LDI r1 6
STR r2 r1 0
LDI r1 3
STR r2 r1 1        // (6, 3) on the ground
LDI r1 14
STR r2 r1 2
LDI r1 6
STR r2 r1 3        // (14, 6) on top of the pipe
LDI r1 22
STR r2 r1 4
LDI r1 10
STR r2 r1 5        // (22, 10) jump above the platform
LDI r2 16          // section 2
LDI r1 9
STR r2 r1 0
LDI r1 5
STR r2 r1 1        // (9, 5) jump above the ground
LDI r1 14
STR r2 r1 2
LDI r1 6
STR r2 r1 3        // (14, 6) on the stepping stone
LDI r1 24
STR r2 r1 4
LDI r1 8
STR r2 r1 5        // (24, 8) on the platform
LDI r2 24          // section 3
LDI r1 11
STR r2 r1 0
LDI r1 7
STR r2 r1 1        // (11, 7) on the first platform
LDI r1 17
STR r2 r1 2
LDI r1 12
STR r2 r1 3        // (17, 12) jump above the second platform
LDI r1 23
STR r2 r1 4
LDI r1 8
STR r2 r1 5        // (23, 8) on the third platform
LDI r2 32          // section 4
LDI r1 8
STR r2 r1 0
LDI r1 5
STR r2 r1 1        // (8, 5) on the short pipe
LDI r1 15
STR r2 r1 2
LDI r1 7
STR r2 r1 3        // (15, 7) on the tall pipe
LDI r1 20
STR r2 r1 4
LDI r1 11
STR r2 r1 5        // (20, 11) on the platform
LDI r2 40          // section 5
LDI r1 12
STR r2 r1 0
LDI r1 7
STR r2 r1 1        // (12, 7) on the first platform
LDI r1 17
STR r2 r1 2
LDI r1 10
STR r2 r1 3        // (17, 10) on the second platform
LDI r1 22
STR r2 r1 4
LDI r1 7
STR r2 r1 5        // (22, 7) on the third platform

// >>>>> Map
//
CAL .draw_section

// >>>>>>>>>>>>>>>> Game <<<<<<<<<<<<<<<<
//
.loop
    // >>>>> Rate :: one frame every 8 ticks
    //
    INC r9
    LDI r1 7
    AND r9 r1 r1
    BRH NE .loop

    MOV r14 r7             // old x
    MOV r13 r8             // old y

    // >>>>> Move :: Horizontal
    //
    LOD r0 r1 -1           // controller (255)
    LDI r2 4
    AND r1 r2 r1
    BRH EQ .skip_right
        CAL .move_right
        CMP r5 r0
        BRH NE .loop           // changed section, the frame is done
        JMP .horizontal_done
    .skip_right
    LOD r0 r1 -1
    LDI r2 1
    AND r1 r2 r1
    BRH EQ .horizontal_done
        CAL .move_left
        CMP r5 r0
        BRH NE .loop           // changed section, the frame is done
    .horizontal_done

    // >>>>> Jump | Gravity
    //
    MOV r14 r1
    MOV r13 r2
    DEC r2
    CAL .solid             // r3 = 1 when standing on a pixel
    CMP r3 r0
    BRH EQ .airborne
        LDI r12 4              // standing
        LOD r0 r1 -1
        LDI r2 40
        AND r1 r2 r1           // W or A Button
        BRH EQ .vertical
            LDI r12 7              // jump, up 3
            JMP .vertical
    .airborne
        LDI r1 1
        CMP r12 r1
        BRH EQ .vertical       // already falling at full speed
            DEC r12

    // >>>>> Move :: Vertical
    //
    .vertical
        LDI r1 4
        CMP r12 r1
        BRH EQ .moved          // still
        BRH LT .fall

        // >>>>> Up
        //
        SUB r12 r1 r4          // pixels to move up
        .rise
            LDI r3 29
            CMP r13 r3
            BRH GE .ceiling        // the head would leave the screen
            INC r13
            CAL .collect
            DEC r4
            BRH NE .rise
        JMP .moved
        .ceiling
            LDI r12 3              // start falling
            JMP .moved

        // >>>>> Down
        //
        .fall
            SUB r1 r12 r4          // pixels to move down
            .fall_step
                MOV r14 r1
                MOV r13 r2
                DEC r2
                CAL .solid
                CMP r3 r0
                BRH NE .landed
                DEC r13
                BRH EQ .die            // reached the bottom row
                CAL .collect
                DEC r4
                BRH NE .fall_step
            JMP .moved
            .landed
                LDI r12 4
                JMP .moved

    // >>>>> Draw
    //
    .moved
        STR r15 r7 0           // pixel X (240)
        STR r15 r8 1           // pixel Y (241)
        LOD r0 r1 0            // was the pixel lit before the player was drawn?
        CMP r1 r0
        BRH NE .keep_feet      // yes (a platform), keep it lit
            STR r15 r0 3           // clear feet (243)
        .keep_feet
        MOV r8 r1
        INC r1
        STR r15 r1 1
        LOD r0 r1 1
        CMP r1 r0
        BRH NE .keep_head
            STR r15 r0 3           // clear head
        .keep_head
        CAL .draw_player
        STR r15 r0 5           // flush screen buffer (245)
        JMP .loop

    // >>>>> Respawn
    //
    .die
        LDI r14 2
        LDI r13 2
        LDI r12 4
        CAL .draw_section
        JMP .loop

    // >>>>> Win
    //
    .win
        STR r0 r0 -7           // clear character buffer (249)
        LDI r1 "Y"
        STR r15 r1 7           // write character (247)
        LDI r1 "O"
        STR r15 r1 7
        LDI r1 "U"
        STR r15 r1 7
        LDI r1 " "
        STR r15 r1 7
        LDI r1 "W"
        STR r15 r1 7
        LDI r1 "I"
        STR r15 r1 7
        LDI r1 "N"
        STR r15 r1 7
        STR r0 r0 -8           // flush character buffer (248)
        HLT

// >>>>>>>>>>>>>>>> Movement <<<<<<<<<<<<<<<<
//
// Move one pixel right, r5 = 1 if the Section changed
.move_right
    LDI r1 31
    CMP r14 r1
    BRH NE .right_inside
        // Edge of the section
        LDI r1 4
        CMP r11 r1
        BRH EQ .right_done     // last section
        INC r11
        LDI r14 0
        CAL .draw_section
        LDI r5 1
        RET
    .right_inside
    MOV r14 r1
    INC r1
    MOV r13 r2
    CAL .solid             // feet
    CMP r3 r0
    BRH NE .right_done
    MOV r13 r2
    INC r2
    CAL .solid             // head
    CMP r3 r0
    BRH NE .right_done
    INC r14
    CAL .collect
    // Flag pole in the last section
    LDI r1 4
    CMP r11 r1
    BRH NE .right_done
    LDI r1 29
    CMP r14 r1
    BRH LT .right_done
        JMP .win
    .right_done
    LDI r5 0
    RET

// Move one pixel left, r5 = 1 if the Section changed
.move_left
    CMP r14 r0
    BRH NE .left_inside
        // Edge of the section
        CMP r11 r0
        BRH EQ .left_done      // first section
        DEC r11
        LDI r14 31
        CAL .draw_section
        LDI r5 1
        RET
    .left_inside
    MOV r14 r1
    DEC r1
    MOV r13 r2
    CAL .solid             // feet
    CMP r3 r0
    BRH NE .left_done
    MOV r13 r2
    INC r2
    CAL .solid             // head
    CMP r3 r0
    BRH NE .left_done
    DEC r14
    CAL .collect
    .left_done
    LDI r5 0
    RET

// Is the pixel at (r1, r2) solid? A lit pixel is, unless it is a coin
// r3 = 1 if it is, Clobbers r5, r6
.solid
    STR r15 r1 0           // pixel X
    STR r15 r2 1           // pixel Y
    LOD r15 r3 4           // load pixel (244)
    CMP r3 r0
    BRH EQ .solid_done     // dark
    CAL .coin_at           // a coin is not solid
    .solid_done
    RET

// Is there a coin of this section at (r1, r2)?
// r3 = 0 if there is (not solid), 1 if not, Clobbers r5, r6
.coin_at
    MOV r11 r5
    ADD r5 r5 r5
    ADD r5 r5 r5
    ADD r5 r5 r5
    ADI r5 8               // 8 + section * 8
    LDI r6 3
    .coin_at_slot
        LOD r5 r3 0
        CMP r3 r1
        BRH NE .coin_at_next
        LOD r5 r3 1
        CMP r3 r2
        BRH EQ .coin_at_found
        .coin_at_next
        ADI r5 2
        DEC r6
        BRH NE .coin_at_slot
    LDI r3 1
    RET
    .coin_at_found
        LDI r3 0
        RET

// Collect the coins on the player (feet or head)
// Clobbers r1, r2, r3, r5, r6
.collect
    MOV r11 r5
    ADD r5 r5 r5
    ADD r5 r5 r5
    ADD r5 r5 r5
    ADI r5 8               // 8 + section * 8
    LDI r6 3
    .collect_slot
        LOD r5 r2 0            // coin x (255 = collected)
        CMP r2 r14
        BRH NE .collect_next
        LOD r5 r1 1            // coin y
        CMP r1 r13
        BRH EQ .collect_hit    // feet
        MOV r13 r3
        INC r3
        CMP r1 r3
        BRH NE .collect_next   // not the head either
        .collect_hit
            STR r15 r2 0           // pixel X
            STR r15 r1 1           // pixel Y
            STR r15 r0 3           // clear the coin pixel (243)
            LDI r3 255
            STR r5 r3 0            // collected
            INC r10
            STR r0 r10 -6          // show number (250)
        .collect_next
        ADI r5 2
        DEC r6
        BRH NE .collect_slot
    RET

// >>>>>>>>>>>>>>>> Graphics <<<<<<<<<<<<<<<<
//
// Draw the 1 x 2 player at (x, y)
// Mem[0] and Mem[1] remember if the Feet and Head were on a lit pixel (a platform)
// so they are not erased when the player moves on
// Clobbers r1, r2, r3
.draw_player
    STR r15 r14 0          // pixel X
    STR r15 r13 1          // pixel Y (feet)
    LOD r15 r1 4           // load pixel (244)
    STR r0 r1 0            // feet were lit
    MOV r13 r2
    INC r2
    STR r15 r2 1           // pixel Y (head)
    LOD r15 r3 4
    STR r0 r3 1            // head was lit
    STR r15 r0 2           // write pixel (242)
    STR r15 r13 1          // pixel Y (feet)
    STR r15 r0 2           // write pixel
    RET

// Horizontal run of pixels
// r1 = X Start, r2 = Y, r3 = Width (1 or more)
.run
    STR r15 r2 1           // pixel Y
    .run_pixel
        STR r15 r1 0           // pixel X
        STR r15 r0 2           // write pixel
        INC r1
        DEC r3
        BRH NE .run_pixel
    RET

// Vertical run of pixels
// r1 = X, r2 = Y Start, r3 = Height (1 or more)
.pillar
    STR r15 r1 0           // pixel X
    .pillar_pixel
        STR r15 r2 1           // pixel Y
        STR r15 r0 2           // write pixel
        INC r2
        DEC r3
        BRH NE .pillar_pixel
    RET

// Two rows of ground
// r1 = X Start, r3 = Width
.ground
    MOV r1 r5
    MOV r3 r6
    LDI r2 1
    CAL .run
    MOV r5 r1
    MOV r6 r3
    LDI r2 0
    CAL .run
    RET

// >>>>>>>>>>>>>>>> Sections <<<<<<<<<<<<<<<<
//
// Draw the Section and the Player
.draw_section
    STR r15 r0 6           // clear screen buffer (246)
    CMP r11 r0
    BRH EQ .section_1
    LDI r1 1
    CMP r11 r1
    BRH EQ .section_2
    LDI r1 2
    CMP r11 r1
    BRH EQ .section_3
    LDI r1 3
    CMP r11 r1
    BRH EQ .section_4
    JMP .section_5

// >>>>> Section 1 :: Pipe and Platform
//
.section_1
    LDI r1 0
    LDI r3 32
    CAL .ground
    LDI r1 14              // pipe, x = 14 - 15, rows 2 - 4
    LDI r2 2
    LDI r3 3
    CAL .pillar
    LDI r1 15
    LDI r2 2
    LDI r3 3
    CAL .pillar
    LDI r1 20              // platform
    LDI r2 6
    LDI r3 6
    CAL .run
    JMP .section_end

// >>>>> Section 2 :: Pit with a Stepping Stone
//
.section_2
    LDI r1 0
    LDI r3 12
    CAL .ground
    LDI r1 17
    LDI r3 15
    CAL .ground
    LDI r1 14              // stepping stone over the pit
    LDI r2 4
    LDI r3 2
    CAL .run
    LDI r1 22              // platform
    LDI r2 6
    LDI r3 5
    CAL .run
    JMP .section_end

// >>>>> Section 3 :: Floating Platforms over a Pit
//
.section_3
    LDI r1 0
    LDI r3 8
    CAL .ground
    LDI r1 27
    LDI r3 5
    CAL .ground
    LDI r1 9
    LDI r2 5
    LDI r3 4
    CAL .run
    LDI r1 15
    LDI r2 8
    LDI r3 4
    CAL .run
    LDI r1 21
    LDI r2 6
    LDI r3 4
    CAL .run
    JMP .section_end

// >>>>> Section 4 :: Pipes, Platform and a Pit
//
.section_4
    LDI r1 0
    LDI r3 26
    CAL .ground
    LDI r1 29
    LDI r3 3
    CAL .ground
    LDI r1 8               // short pipe, x = 8 - 9, rows 2 - 3
    LDI r2 2
    LDI r3 2
    CAL .pillar
    LDI r1 9
    LDI r2 2
    LDI r3 2
    CAL .pillar
    LDI r1 14              // tall pipe, x = 14 - 15, rows 2 - 5
    LDI r2 2
    LDI r3 4
    CAL .pillar
    LDI r1 15
    LDI r2 2
    LDI r3 4
    CAL .pillar
    LDI r1 18              // platform
    LDI r2 9
    LDI r3 4
    CAL .run
    JMP .section_end

// >>>>> Section 5 :: Climb to the Flag Pole
//
.section_5
    LDI r1 0
    LDI r3 9
    CAL .ground
    LDI r1 26
    LDI r3 6
    CAL .ground
    LDI r1 11
    LDI r2 5
    LDI r3 3
    CAL .run
    LDI r1 16
    LDI r2 8
    LDI r3 3
    CAL .run
    LDI r1 21
    LDI r2 5
    LDI r3 3
    CAL .run
    LDI r1 30              // flag pole, rows 2 - 11
    LDI r2 2
    LDI r3 10
    CAL .pillar
    LDI r1 28              // flag
    LDI r2 11
    LDI r3 2
    CAL .run

// >>>>> Section :: Done
//
.section_end
    CAL .draw_coins
    CAL .draw_player
    STR r15 r0 5           // flush screen buffer (245)
    RET

// Draw the coins of this section that are not collected
.draw_coins
    MOV r11 r5
    ADD r5 r5 r5
    ADD r5 r5 r5
    ADD r5 r5 r5
    ADI r5 8               // 8 + section * 8
    LDI r6 3
    .draw_coin_slot
        LOD r5 r1 0            // coin x (255 = collected)
        LDI r3 255
        CMP r1 r3
        BRH EQ .draw_coin_next
        LOD r5 r2 1            // coin y
        STR r15 r1 0           // pixel X
        STR r15 r2 1           // pixel Y
        STR r15 r0 2           // write pixel (242)
        .draw_coin_next
        ADI r5 2
        DEC r6
        BRH NE .draw_coin_slot
    RET