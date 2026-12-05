// >>>>>>>>>>>>>>>> Explorer <<<<<<<<<<<<<<<<
// 
// Author:      Nate-Wilkins
// Description: Walk around a large generated map and collect gold coins.
//
// Features
// - Map    :: Border | Obstacles | Coins | Screens
// - Player :: Walk | Blink | Collect
// - Score  :: Coin => Number Display
//
// // // // // // // // // // // // // //
//
// >>>>>>>>>>>>>>>> Data <<<<<<<<<<<<<<<<
// 
// __Screen__
// W x H                         :: (32 x 32) = 1024
// r15                           :: I/O Base Address (240)
//
// __World__
// Size                          :: (256 x 256) = 8 x 8 Screens
// Cells                         :: (2 x 2) Pixels => (128 x 128) Cells
// Border                        :: Cell 0 and Cell 127 => Wall
// Spawn                         :: Cells 63 - 66 are always Open (Player at 128, 128)
// Wall Block                    :: 2 x 2 Pixels (Looks like a Rock)
// Coin                          :: 1 Pixel at the Bottom Left of a Cell
// Player                        :: 1 Pixel (Blinks)
//
// __Player__
// r14, r13                      :: World Location (x, y)
// r12                           :: Score (0 - 255)
// r11                           :: Map Seed (Random each Run)
//
// __Collected__
// r10                           :: Pointer => End of the Collected List
// Mem[0]                        :: Blink State
// Mem[8 - 199]                  :: Collected Coins => (x, y) Pairs (Max 96)
//
// __Draw__
// r7, r8                        :: Cell => World Location (x, y)
// r1, r2                        :: Cell => Index (x, y)
// r3                            :: Cell Type => 0 Open | 1 Wall | 2 Coin
// r4, r5, r6                    :: Temporary
//
// __Controller__
// Up (W) 8 | Right (D) 4 | Down (S) 2 | Left (A) 1
//
// // // // // // // // // // // // // //
//
// >>>>>>>>>>>>>>>> Execution <<<<<<<<<<<<<<<<
//
// 1. Setup
//    - Assign Initial Data
//    - Assign a Random Seed
//    - Draw the Screen the Player is on
// 2. Game Loop
// 3. Blink the Player Pixel and Flush
// 4. Poll Game Input                       => Next Location
// 5. Check Next Location
//    1. If Wall (Border, Obstacle)         => Stay
//    2. If Coin not yet Collected          => Collect
// 6. Move the Player
// 7. If the Player Entered a new Screen    => Draw Screen
// 8. Goto (Game Loop)
// - [Cell]
//   1. Border and Spawn are decided first
//   2. Else Hash (Cell Index + Seed)
//   3. Low 4 Bits < 3                      => Wall
//   4. High 4 Bits == 0                    => Coin
// - [Collect]
//   1. Increase Score and Show it
//   2. Add the Coin Location to the Collected List
// - [Draw Screen]
//   1. Clear Screen Buffer
//   2. For each Cell of the Screen, Draw a Wall Block or a Coin
//      (Coins in the Collected List are Skipped)
//
// Example:
//     Player:     (31, 5) => Screen (0, 0)
//     Move Right: (32, 5) => Screen (1, 0) => Draw Screen
//     Screen:     (x & 224, y & 224) is the Bottom Left of the Screen
//
// // // // // // // // // // // // // //

// >>>>>>>>>>>>>>>> Setup <<<<<<<<<<<<<<<<
//
// >>>>> Environment
//
LDI r15 240        // I/O base (screen at 240+)
STR r0 r0 -3       // unsigned number mode (253)
LOD r0 r11 -2      // random seed (RNG 254)

// >>>>> Player
//
LDI r14 128
LDI r13 128
LDI r12 0
LDI r10 8          // collected list is empty (starts at address 8)
STR r0 r0 0        // blink state
STR r0 r12 -6      // show number (250)

// >>>>> Map
//
CAL .draw_room

// >>>>>>>>>>>>>>>> Game <<<<<<<<<<<<<<<<
//
.loop
    // >>>>> Blink
    //
    LOD r0 r1 0        // blink state
    LDI r2 1
    XOR r1 r2 r1
    STR r0 r1 0
    LDI r2 31
    AND r14 r2 r3      // screen x
    AND r13 r2 r4      // screen y
    STR r15 r3 0       // pixel X (240)
    STR r15 r4 1       // pixel Y (241)
    CMP r1 r0
    BRH EQ .blink_off
        STR r15 r0 2       // write pixel (242)
        JMP .blink_flush
    .blink_off
        STR r15 r0 3       // clear pixel (243)
    .blink_flush
    STR r15 r0 5       // flush screen buffer (245)

    // >>>>> Input
    //
    LOD r0 r3 -1       // controller (255)
    MOV r14 r7         // next x
    MOV r13 r8         // next y
    LDI r4 8
    AND r3 r4 r4
    BRH EQ .skip_up
        INC r8
        JMP .try_move
    .skip_up
    LDI r4 4
    AND r3 r4 r4
    BRH EQ .skip_right
        INC r7
        JMP .try_move
    .skip_right
    LDI r4 2
    AND r3 r4 r4
    BRH EQ .skip_down
        DEC r8
        JMP .try_move
    .skip_down
    LDI r4 1
    AND r3 r4 r4
    BRH EQ .loop       // no input
        DEC r7

    // >>>>> Check
    //
    .try_move
        RSH r7 r1          // cell x
        RSH r8 r2          // cell y
        CAL .cell
        LDI r4 1
        CMP r3 r4
        BRH EQ .loop       // wall, stay

        // >>>>> Collect
        //
        LDI r4 2
        CMP r3 r4
        BRH NE .move       // not a coin cell
        LDI r4 1
        AND r7 r4 r5
        BRH NE .move       // coins sit on even x
        AND r8 r4 r5
        BRH NE .move       // and even y
        CAL .collected
        CMP r3 r0
        BRH NE .move       // already collected
        INC r12
        STR r0 r12 -6      // show number (250)
        LDI r4 200
        CMP r10 r4
        BRH GE .move       // list is full, the coin comes back when you return
        STR r10 r7 0       // collected x
        STR r10 r8 1       // collected y
        ADI r10 2

    // >>>>> Move
    //
    .move
        // Erase the old pixel
        LDI r4 31
        AND r14 r4 r5
        AND r13 r4 r6
        STR r15 r5 0       // pixel X
        STR r15 r6 1       // pixel Y
        STR r15 r0 3       // clear pixel (243)

        // Entered a new screen?
        XOR r14 r7 r5
        XOR r13 r8 r6
        MOV r7 r14
        MOV r8 r13
        LDI r4 224
        AND r5 r4 r5
        BRH NE .new_room
        AND r6 r4 r6
        BRH EQ .loop
        .new_room
            CAL .draw_room
            JMP .loop

// >>>>>>>>>>>>>>>> Map <<<<<<<<<<<<<<<<
//
// Draw the screen the player is on
.draw_room
    STR r15 r0 6       // clear screen buffer (246)
    LDI r4 224
    AND r13 r4 r8      // world y of the bottom row of cells
    .draw_row
        LDI r4 224
        AND r14 r4 r7      // world x of the first cell
        .draw_cell
            RSH r7 r1
            RSH r8 r2
            CAL .cell
            CMP r3 r0
            BRH EQ .draw_next      // open
            LDI r4 1
            CMP r3 r4
            BRH NE .draw_coin

            // >>>>> Wall :: 2 x 2 Block
            //
            LDI r4 31
            AND r7 r4 r5
            AND r8 r4 r6
            STR r15 r5 0
            STR r15 r6 1
            STR r15 r0 2       // (x, y)
            INC r5
            STR r15 r5 0
            STR r15 r0 2       // (x + 1, y)
            INC r6
            STR r15 r6 1
            STR r15 r0 2       // (x + 1, y + 1)
            DEC r5
            STR r15 r5 0
            STR r15 r0 2       // (x, y + 1)
            JMP .draw_next

            // >>>>> Coin :: 1 Pixel
            //
            .draw_coin
                CAL .collected
                CMP r3 r0
                BRH NE .draw_next
                LDI r4 31
                AND r7 r4 r5
                AND r8 r4 r6
                STR r15 r5 0
                STR r15 r6 1
                STR r15 r0 2

        .draw_next
            ADI r7 2
            LDI r4 31
            AND r7 r4 r4
            BRH NE .draw_cell      // more cells in this row
        ADI r8 2
        LDI r4 31
        AND r8 r4 r4
        BRH NE .draw_row           // more rows on this screen
    RET

// What is in a cell?
// r1, r2 = Cell Index (x, y), r3 = Type (0 Open, 1 Wall, 2 Coin)
// Clobbers r1 - r6
.cell
    // >>>>> Border
    //
    CMP r1 r0
    BRH EQ .cell_wall
    CMP r2 r0
    BRH EQ .cell_wall
    LDI r4 127
    CMP r1 r4
    BRH EQ .cell_wall
    CMP r2 r4
    BRH EQ .cell_wall

    // >>>>> Spawn :: Cells 63 - 66 are Always Open
    //
    LDI r4 4
    MOV r1 r5
    ADI r5 -63
    CMP r5 r4
    BRH GE .cell_hash          // outside the spawn (unsigned)
    MOV r2 r5
    ADI r5 -63
    CMP r5 r4
    BRH GE .cell_hash
    LDI r3 0
    RET

    // >>>>> Hash
    //
    .cell_hash
        ADD r1 r11 r3          // h = x + seed
        ADD r2 r2 r4           // y << 1
        ADD r4 r4 r4           // y << 2
        ADD r4 r4 r4           // y << 3
        XOR r4 r2 r4           // (y << 3) ^ y
        XOR r3 r4 r3           // h ^= (y << 3) ^ y
        ADD r3 r3 r4           // h << 1
        ADD r4 r4 r4           // h << 2
        ADD r4 r4 r4           // h << 3
        XOR r3 r4 r3           // h ^= h << 3
        RSH r3 r4
        RSH r4 r4              // h >> 2
        XOR r3 r4 r3           // h ^= h >> 2
        ADD r1 r1 r4           // x << 1
        ADD r4 r4 r4           // x << 2
        ADD r3 r4 r3           // h += x << 2
        ADD r3 r2 r3           // h += y
        ADD r3 r3 r4           // h << 1
        XOR r3 r4 r3           // h ^= h << 1
        RSH r3 r4
        RSH r4 r4
        RSH r4 r4              // h >> 3
        XOR r3 r4 r3           // h ^= h >> 3

    // >>>>> Type
    //
    LDI r4 15
    AND r3 r4 r5
    LDI r4 3
    CMP r5 r4
    BRH LT .cell_wall          // low 4 bits < 3
    LDI r4 240
    AND r3 r4 r5
    BRH NE .cell_open          // high 4 bits are not 0
    LDI r3 2                   // coin
    RET
    .cell_open
        LDI r3 0
        RET
    .cell_wall
        LDI r3 1
        RET

// Was the coin at (r7, r8) collected already?
// r3 = Result (1 Collected, 0 Not), Clobbers r4, r5
.collected
    LDI r3 0
    LDI r5 8               // start of the list
    .scan
        CMP r5 r10
        BRH GE .scan_done
        LOD r5 r4 0
        CMP r4 r7
        BRH NE .scan_next
        LOD r5 r4 1
        CMP r4 r8
        BRH NE .scan_next
        LDI r3 1
        RET
        .scan_next
        ADI r5 2
        JMP .scan
    .scan_done
    RET