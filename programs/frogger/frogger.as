// >>>>>>>>>>>>>>>> Frogger <<<<<<<<<<<<<<<<
// 
// Author:      Nate-Wilkins
// Description: Hop across the roads, dodge the cars and collect coins to win.
//
// Features
// - Frog    :: Hop (WASD) | Blink
// - Cars    :: Lanes | Speed | Direction | Wrap
// - Coins   :: 3 per Section | Collect | Score
// - Section :: 4 Sections | Reach the Top => Next Section
// - Goal    :: Score 9 => Win | Hit by a Car => Game Over
//
// // // // // // // // // // // // // //
//
// >>>>>>>>>>>>>>>> Data <<<<<<<<<<<<<<<<
// 
// __Screen__
// W x H                         :: (32 x 32) = 1024
// r15                           :: I/O Base Address (240)
// Rows                          :: 16 Rows of 2 Pixels (Row 0 is the Bottom, Row 15 is the Top)
//
// __Frog__
// Size                          :: 2 x 2 Pixels, Hops 2 Pixels at a time
// r14                           :: X (0 - 30, Even)
// r13                           :: Y (0 - 30, Even), Row = Y / 2
// Blink                         :: Visible for 6 of every 8 Frames
//
// __Game__
// r12                           :: Score (Coins)
// r11                           :: Section (0 - 3), after the last one the first loads again
// r10                           :: Frame Counter (Speed of the Cars, Blink)
//
// __Lanes__
// Config of a Row               :: 0 No Lane (Safe Row, Grass)
//                                  8 + Direction + Mask * 2 (Direction 1 Right 0 Left, Mask 0 Fast | 1 Medium | 3 Slow)
//                                  A Lane moves 1 Pixel when (Frame & Mask) == 0
// Cars                          :: 4 x 2 Pixels, 2 per Lane (Offset and Offset + 16)
// Offset                        :: Random 0 - 31 when the Section loads
//
// __Coins__
// Coin                          :: 2 Pixels (Diagonal) in a 2 x 2 Cell (Cell X, Cell Y), X = 255 is Collected
//
// __Memory__
// Mem[0]                        :: Previous State of the Buttons
// Mem[1]                        :: Pending Hop (0 None, 1 Up, 2 Down, 3 Left, 4 Right)
// Mem[2], Mem[3]                :: Saved r1, r2 while the Buttons are read
// Mem[16 - 31]                  :: Lane Config of the Rows 0 - 15 (This Section)
// Mem[32 - 47]                  :: Lane Offset of the Rows 0 - 15
// Mem[48 - 53]                  :: Coins (Cell X, Cell Y) x 3 (This Section)
// Mem[64 + Section * 16 + Row]  :: Lane Config of every Section
// Mem[128 + Section * 6]        :: Coins of every Section
//
// __Registers__
// r1, r2, r3, r4, r5, r6, r7    :: Temporary
// r8, r9                        :: Temporary
//
// __Controller__
// Up (W) 8 | Left (A) 1 | Down (S) 2 | Right (D) 4
//
// // // // // // // // // // // // // //
//
// >>>>>>>>>>>>>>>> Execution <<<<<<<<<<<<<<<<
//
// 1. Setup
//    - Write the Lanes and the Coins of every Section to RAM
// 2. Start
//    - Frog at the bottom, Score 0, Section 1
//    - Load the Section, Draw
// 3. Game Loop (Frame)
// 4. Read the Buttons                      => Pending Hop (Also while Drawing and Waiting)
// 5. Hop the Frog 2 Pixels                 => Up on the Top Row loads the next Section
// 6. Move the Cars (Every Lane by its Speed)
// 7. If the Frog is on a Car               => Game Over
// 8. If the Frog is on a Coin              => Score + 1, Score 9 => Win
// 9. Clear the Screen, Draw Grass, Coins, Cars and the Frog (Blinking), Flush
// 10. Wait a little, Goto (Game Loop)
// - [Section]
//   1. Copy the Lane Config and the Coins of the Section to RAM
//   2. Give every Lane a random Offset
//   3. The Frog goes back to the bottom Row
// - [Game Over | Win]
//   1. Show the Message
//   2. Wait for W to be Released, then Pressed => Start again
//
// Example:
//     Lane:       Config 11 => Direction 1 (Right), Mask 1 (every 2nd Frame)
//     Offset 30:  Cars at x = 30 - 1 (Wraps) and x = 14 - 1
//
// // // // // // // // // // // // // //

// >>>>>>>>>>>>>>>> Setup <<<<<<<<<<<<<<<<
//
// >>>>> Environment
//
LDI r15 240        // I/O base (screen at 240+)
STR r0 r0 -3       // unsigned number mode (253)

// >>>>> Tables
//
LDI r1 64
LDI r2 152
.clear_tables
    STR r1 r0 0
    INC r1
    CMP r1 r2
    BRH LT .clear_tables

// Lane Config 8 + Direction + Mask * 2 :: 15 Slow Right | 14 Slow Left | 11 Medium Right
//                                         10 Medium Left | 9 Fast Right | 8 Fast Left
// Section 1 :: Rows 1 - 3, 6 - 8 and 11 - 12
LDI r2 64
LDI r3 72
LDI r1 15
STR r2 r1 1
STR r2 r1 7
LDI r1 14
STR r2 r1 2
STR r3 r1 0
STR r3 r1 4
LDI r1 11
STR r2 r1 3
STR r3 r1 3
LDI r1 10
STR r2 r1 6

// Section 2 :: Rows 1 - 3, 5 - 7 and 9 - 11
LDI r2 80
LDI r3 88
LDI r1 10
STR r2 r1 1
STR r2 r1 6
STR r3 r1 3
LDI r1 11
STR r2 r1 2
STR r2 r1 5
STR r3 r1 2
LDI r1 14
STR r2 r1 3
STR r3 r1 1
LDI r1 15
STR r2 r1 7

// Section 3 :: Rows 1 - 2, 4 - 5, 7 - 8, 10 - 11 and 13
LDI r2 96
LDI r3 104
LDI r1 11
STR r2 r1 1
STR r3 r1 2
LDI r1 8
STR r2 r1 2
STR r3 r1 3
LDI r1 10
STR r2 r1 4
STR r3 r1 0
LDI r1 9
STR r2 r1 5
LDI r1 15
STR r2 r1 7
LDI r1 14
STR r3 r1 5

// Section 4 :: Rows 1 - 4, 6 - 9 and 11
LDI r2 112
LDI r3 120
LDI r1 9
STR r2 r1 1
STR r2 r1 7
STR r3 r1 3
LDI r1 10
STR r2 r1 2
STR r3 r1 0
LDI r1 8
STR r2 r1 3
STR r2 r1 6
STR r3 r1 1
LDI r1 11
STR r2 r1 4

// Coins :: (Cell X, Cell Y) x 3 per Section
LDI r2 128         // Section 1
LDI r1 3
STR r2 r1 0
LDI r1 4
STR r2 r1 1
LDI r1 12
STR r2 r1 2
LDI r1 9
STR r2 r1 3
LDI r1 7
STR r2 r1 4
LDI r1 14
STR r2 r1 5
LDI r2 134         // Section 2
LDI r1 8
STR r2 r1 0
LDI r1 4
STR r2 r1 1
STR r2 r1 3
LDI r1 4
STR r2 r1 2
LDI r1 8
STR r2 r1 3
LDI r1 11
STR r2 r1 4
LDI r1 12
STR r2 r1 5
LDI r2 140         // Section 3
LDI r1 13
STR r2 r1 0
LDI r1 3
STR r2 r1 1
LDI r1 2
STR r2 r1 2
LDI r1 6
STR r2 r1 3
LDI r1 9
STR r2 r1 4
LDI r1 10
STR r2 r1 5
LDI r2 146         // Section 4
LDI r1 4
STR r2 r1 0
LDI r1 5
STR r2 r1 1
LDI r1 12
STR r2 r1 2
LDI r1 10
STR r2 r1 3
LDI r1 6
STR r2 r1 4
LDI r1 7
STR r2 r1 5

// >>>>>>>>>>>>>>>> Start <<<<<<<<<<<<<<<<
//
.start
    LDI r14 14
    LDI r13 0
    LDI r12 0
    LDI r11 0
    LDI r10 0
    STR r0 r12 -6              // show number (250)
    STR r0 r0 1                // no pending hop
    LOD r0 r1 -1               // controller (255)
    LDI r2 15
    AND r1 r2 r1
    STR r0 r1 0                // a held button is not a new press
    CAL .load_section
    CAL .say_frog
    CAL .draw

// >>>>>>>>>>>>>>>> Game <<<<<<<<<<<<<<<<
//
.frame
    INC r10                    // frame
    CAL .poll
    CAL .move_frog
    CAL .update_lanes
    CAL .poll
    CAL .check_hit
    CMP r8 r0
    BRH NE .game_over          // a car hit the frog
    CAL .check_coin
    CMP r8 r0
    BRH NE .win                // enough coins
    CAL .draw

    // >>>>> Wait :: keeps reading the buttons
    //
    LDI r9 8
    .wait
        CAL .poll
        DEC r9
        BRH NE .wait
    JMP .frame

// >>>>>>>>>>>>>>>> End <<<<<<<<<<<<<<<<
//
.game_over
    LDI r10 0                  // the frog is visible
    CAL .draw
    CAL .say_game_over
    JMP .wait_restart
.win
    CAL .say_win
.wait_restart
    .release
        LOD r0 r1 -1
        LDI r2 8
        AND r1 r2 r1
        BRH NE .release
    .press
        LOD r0 r1 -1
        LDI r2 8
        AND r1 r2 r1
        BRH EQ .press
    JMP .start

// >>>>>>>>>>>>>>>> Input <<<<<<<<<<<<<<<<
//
// Read the buttons, a new press becomes the pending hop (Mem[1])
// Called often (also while drawing) so a short tap is never missed
// Keeps r1 and r2 (Saved in Mem[2], Mem[3])
.poll
    STR r0 r1 2                // save r1
    STR r0 r2 3                // save r2
    LOD r0 r1 -1               // controller (255)
    LDI r2 15
    AND r1 r2 r1
    LOD r0 r2 0                // previous state
    STR r0 r1 0                // save the current state
    XOR r1 r2 r2
    AND r1 r2 r1               // buttons that are new presses
    BRH EQ .poll_done
    LDI r2 8
    AND r1 r2 r2
    BRH EQ .poll_down
        LDI r2 1               // up
        JMP .poll_store
    .poll_down
    LDI r2 2
    AND r1 r2 r2
    BRH EQ .poll_left
        LDI r2 2               // down
        JMP .poll_store
    .poll_left
    LDI r2 1
    AND r1 r2 r2
    BRH EQ .poll_right
        LDI r2 3               // left
        JMP .poll_store
    .poll_right
    LDI r2 4                   // right
    .poll_store
    STR r0 r2 1                // pending hop
    .poll_done
    LOD r0 r1 2                // restore r1
    LOD r0 r2 3                // restore r2
    RET

// >>>>>>>>>>>>>>>> Frog <<<<<<<<<<<<<<<<
//
// Hop the frog 2 pixels in the pending direction
.move_frog
    LOD r0 r1 1                // pending hop
    CMP r1 r0
    BRH EQ .hop_done
    STR r0 r0 1                // clear it
    LDI r2 1
    CMP r1 r2
    BRH NE .hop_down
        // Up
        ADI r13 2
        LDI r2 30
        CMP r13 r2
        BRH NE .hop_done
        JMP .next_section      // the top row
    .hop_down
    LDI r2 2
    CMP r1 r2
    BRH NE .hop_left
        CMP r13 r0
        BRH EQ .hop_done       // bottom of the screen
        ADI r13 -2
        RET
    .hop_left
    LDI r2 3
    CMP r1 r2
    BRH NE .hop_right
        CMP r14 r0
        BRH EQ .hop_done       // left edge
        ADI r14 -2
        RET
    .hop_right
        LDI r2 30
        CMP r14 r2
        BRH GE .hop_done       // right edge
        ADI r14 2
    .hop_done
    RET

// The frog reached the top, the next section loads and the frog is at the bottom again
.next_section
    INC r11
    LDI r1 4
    CMP r11 r1
    BRH NE .section_ok
        LDI r11 0              // after the last section the first one is back
    .section_ok
    LDI r13 0
    CAL .load_section
    RET

// Copy the lanes and the coins of the section to RAM, random offsets
.load_section
    MOV r11 r1
    ADD r1 r1 r1
    ADD r1 r1 r1
    ADD r1 r1 r1
    ADD r1 r1 r1               // section * 16
    ADI r1 64                  // source => lanes of the section
    LDI r2 16                  // destination => lane config
    LDI r5 32                  // destination => lane offset
    LDI r3 16                  // rows left
    LDI r6 31
    .load_lane
        LOD r1 r4 0
        STR r2 r4 0
        LOD r0 r4 -2           // RNG (254)
        AND r4 r6 r4
        STR r5 r4 0
        INC r1
        INC r2
        INC r5
        DEC r3
        BRH NE .load_lane
    MOV r11 r1
    ADD r1 r1 r2               // section * 2
    ADD r2 r2 r3               // section * 4
    ADD r3 r2 r1               // section * 6
    ADI r1 128                 // source => coins of the section
    LDI r2 48                  // destination => coins
    LDI r3 6
    .load_coin
        LOD r1 r4 0
        STR r2 r4 0
        INC r1
        INC r2
        DEC r3
        BRH NE .load_coin
    RET

// >>>>>>>>>>>>>>>> Cars <<<<<<<<<<<<<<<<
//
// Move every lane 1 Pixel when (Frame & Mask) == 0
.update_lanes
    LDI r1 16                  // pointer => lane config of the row
    LDI r7 32                  // pointer => lane offset of the row
    LDI r6 16                  // rows left
    .lane
        LOD r1 r2 0
        CMP r2 r0
        BRH EQ .lane_next      // no lane
        RSH r2 r3
        LDI r4 3
        AND r3 r4 r3           // mask
        AND r10 r3 r3
        BRH NE .lane_next      // not this frame
        LOD r7 r5 0            // offset
        LDI r4 1
        AND r2 r4 r4           // direction
        BRH EQ .lane_left
            INC r5
            JMP .lane_store
        .lane_left
            DEC r5
        .lane_store
        LDI r4 31
        AND r5 r4 r5
        STR r7 r5 0
        .lane_next
        INC r1
        INC r7
        DEC r6
        BRH NE .lane
    RET

// Is the frog on a car of its row?
// r8 = 1 if it is
.check_hit
    LDI r8 0
    RSH r13 r1                 // row of the frog
    ADI r1 16                  // pointer => lane config
    LOD r1 r2 0
    CMP r2 r0
    BRH EQ .hit_done           // a safe row
    ADI r1 16                  // pointer => lane offset
    LOD r1 r3 0                // x of the first car
    LDI r5 31
    LDI r6 4
    CAL .hit_car
    ADI r3 16
    AND r3 r5 r3               // x of the second car
    CAL .hit_car
    .hit_done
    RET

// Car at x = r3 (4 wide) and the frog at x = r14 (2 wide), r5 = 31, r6 = 4
// r8 = 1 if the frog is on the car
.hit_car
    SUB r14 r3 r4
    AND r4 r5 r4               // frog x - car x
    CMP r4 r6
    BRH LT .hit                // the left pixel of the frog is on the car
    INC r4
    AND r4 r5 r4
    CMP r4 r6
    BRH GE .hit_miss           // the right pixel is on the car as well
    .hit
        LDI r8 1
    .hit_miss
    RET

// Is the frog on a coin?
// r8 = 1 if that was the coin that wins the game
.check_coin
    LDI r8 0
    RSH r14 r1                 // cell x
    RSH r13 r2                 // cell y
    LDI r3 48                  // pointer => coins
    LDI r4 3                   // coins left
    .coin
        LOD r3 r5 0
        CMP r5 r1
        BRH NE .coin_next
        LOD r3 r5 1
        CMP r5 r2
        BRH NE .coin_next
            LDI r5 255
            STR r3 r5 0        // collected
            INC r12
            STR r0 r12 -6      // show number (250)
            LDI r5 9
            CMP r12 r5
            BRH LT .coin_next
                LDI r8 1       // enough coins
                RET
        .coin_next
        ADI r3 2
        DEC r4
        BRH NE .coin
    RET

// >>>>>>>>>>>>>>>> Graphics <<<<<<<<<<<<<<<<
//
// Clear the screen, draw everything and flush
.draw
    STR r15 r0 6               // clear screen buffer (246)
    CAL .draw_grass
    CAL .poll
    CAL .draw_coins
    CAL .draw_cars
    CAL .draw_frog
    STR r15 r0 5               // flush screen buffer (245)
    RET

// Grass on the rows that have no lane (a dot every 8 pixels), and the finish line along the top (every 2nd pixel)
.draw_grass
    LDI r1 16                  // pointer => lane config of the row
    LDI r6 0                   // y of the row
    LDI r7 16                  // rows left
    .grass_row
        LOD r1 r2 0
        CMP r2 r0
        BRH NE .grass_next     // a lane
        STR r15 r6 1           // pixel Y (241)
        LDI r3 0
        .grass_dot
            STR r15 r3 0           // pixel X (240)
            STR r15 r0 2           // write pixel (242)
            ADI r3 8
            LDI r4 32
            CMP r3 r4
            BRH LT .grass_dot
        .grass_next
        INC r1
        ADI r6 2
        DEC r7
        BRH NE .grass_row
    LDI r1 31                  // finish line, y = 31
    STR r15 r1 1
    LDI r3 0
    .finish
        STR r15 r3 0
        STR r15 r0 2
        ADI r3 2
        CMP r3 r4
        BRH LT .finish
    RET

// The coins that are not collected, 2 pixels each
.draw_coins
    LDI r1 48
    LDI r6 3
    .draw_coin
        LOD r1 r2 0            // cell x (255 = collected)
        LDI r3 255
        CMP r2 r3
        BRH EQ .draw_coin_next
        LOD r1 r4 1            // cell y
        ADD r2 r2 r2           // x
        ADD r4 r4 r4           // y
        STR r15 r2 0
        STR r15 r4 1
        STR r15 r0 2           // (x, y)
        INC r2
        INC r4
        STR r15 r2 0
        STR r15 r4 1
        STR r15 r0 2           // (x + 1, y + 1)
        .draw_coin_next
        ADI r1 2
        DEC r6
        BRH NE .draw_coin
    RET

// Two cars on every lane
.draw_cars
    LDI r1 16                  // pointer => lane config of the row
    LDI r7 32                  // pointer => lane offset of the row
    LDI r6 0                   // y of the row
    LDI r8 16                  // rows left
    .cars_row
        LOD r1 r2 0
        CMP r2 r0
        BRH EQ .cars_next      // no lane
        LOD r7 r3 0            // x of the first car
        MOV r6 r4              // y
        CAL .draw_car
        ADI r3 16
        LDI r5 31
        AND r3 r5 r3           // x of the second car
        CAL .draw_car
        CAL .poll
        .cars_next
        INC r1
        INC r7
        ADI r6 2
        DEC r8
        BRH NE .cars_row
    RET

// A car, 4 x 2 pixels, wraps around the screen
// r3 = X (Left), r4 = Y (Bottom), Clobbers r2, r5, r9
.draw_car
    LDI r9 31
    MOV r3 r5
    MOV r4 r2
    INC r2                     // y + 1
    STR r15 r5 0
    STR r15 r4 1
    STR r15 r0 2
    STR r15 r2 1
    STR r15 r0 2
    INC r5
    AND r5 r9 r5
    STR r15 r5 0
    STR r15 r4 1
    STR r15 r0 2
    STR r15 r2 1
    STR r15 r0 2
    INC r5
    AND r5 r9 r5
    STR r15 r5 0
    STR r15 r4 1
    STR r15 r0 2
    STR r15 r2 1
    STR r15 r0 2
    INC r5
    AND r5 r9 r5
    STR r15 r5 0
    STR r15 r4 1
    STR r15 r0 2
    STR r15 r2 1
    STR r15 r0 2
    RET

// The frog, 2 x 2 pixels, hidden for 2 of every 8 frames so it blinks
.draw_frog
    LDI r1 7
    AND r10 r1 r1
    LDI r2 6
    CMP r1 r2
    BRH GE .frog_hidden
    STR r15 r14 0
    STR r15 r13 1
    STR r15 r0 2               // (x, y)
    MOV r14 r1
    INC r1
    STR r15 r1 0
    STR r15 r0 2               // (x + 1, y)
    MOV r13 r2
    INC r2
    STR r15 r2 1
    STR r15 r0 2               // (x + 1, y + 1)
    STR r15 r14 0
    STR r15 r0 2               // (x, y + 1)
    .frog_hidden
    RET

// >>>>>>>>>>>>>>>> Text <<<<<<<<<<<<<<<<
//
.say_frog
    STR r0 r0 -7               // clear character buffer (249)
    LDI r1 "F"
    STR r15 r1 7               // write character (247)
    LDI r1 "R"
    STR r15 r1 7
    LDI r1 "O"
    STR r15 r1 7
    LDI r1 "G"
    STR r15 r1 7
    STR r0 r0 -8               // flush character buffer (248)
    RET
.say_game_over
    STR r0 r0 -7
    LDI r1 "G"
    STR r15 r1 7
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
    STR r0 r0 -8
    RET
.say_win
    STR r0 r0 -7
    LDI r1 "Y"
    STR r15 r1 7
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
    STR r0 r0 -8
    RET