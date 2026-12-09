// >>>>>>>>>>>>>>>> Tic Tac Toe <<<<<<<<<<<<<<<<
// 
// Author:      Nate-Wilkins
// Description: Tic Tac Toe against the computer. You are X, the computer is O.
//
// Features
// - Board    :: 3 x 3 | Cursor (Blinks) | X and O
// - Computer :: Win | Block | Fork | Block Fork | Center | Corner | Edge (Plays to Win or Draw)
// - Game     :: You and the Computer Start Alternately | Wins on the Number Display
//
// // // // // // // // // // // // // //
//
// >>>>>>>>>>>>>>>> Data <<<<<<<<<<<<<<<<
// 
// __Screen__
// W x H                         :: (32 x 32) = 1024
// r15                           :: I/O Base Address (240)
// Cells                         :: 8 x 8 Pixels at x = 1, 12, 23 and y = 23, 12, 1 (Cell 0 is the Top Left)
// Grid                          :: Lines at x = 10, 21 and y = 10, 21 (1 Pixel Gap to the Cells)
// Mark                          :: 6 x 6 Pixels inside the Cell, X or O
// Cursor                        :: A Ring around the Cell (28 Pixels), Blinks
//
// __Board__
// Mem[8 - 16]                   :: Cells 0 - 8 => 0 Empty | 1 X (You) | 2 O (Computer)
//                                  Cell 0 1 2 / 3 4 5 / 6 7 8 => Address = 8 + Cell
// Lines                         :: Mem[24 - 47] => 8 Lines of 3 Cell Addresses
//
// __Game__
// r14, r13                      :: Cursor Row, Column (0 - 2, Row 0 is the Top)
// r12                           :: State (0 Playing, 1 Game Over)
// r9                            :: Blink Counter (The Cursor toggles every 128 Loops)
// r10, r11                      :: Temporary (Computer)
//
// __Memory__
// Mem[0]                        :: Wins (You)
// Mem[1]                        :: Who started the last Game (0 You, 1 Computer)
// Mem[2]                        :: Previous State of the Buttons
// Mem[3]                        :: First Fork Cell (Computer)
// Mem[4]                        :: Marks on the Board
// Mem[5]                        :: Cursor is on the Screen (1) or not (0)
// Mem[6]                        :: Mistakes of the Computer => 0 Never | 3 One Move in 4 | 7 One in 8
// Mem[7]                        :: Player of the last Move
// Mem[48 - 53]                  :: X Bitmap | Mem[56 - 61] :: O Bitmap
// Mem[64 - 81]                  :: Cell Positions (x, y)
// Mem[88 - 91]                  :: Corners | Mem[92 - 95] :: Edges | Mem[96 - 103] :: Opposite Corners
//
// __Controller__
// Move :: Up (W) 8 | Left (A) 1 | Down (S) 2 | Right (D) 4
// Play :: A Button (J) 32 | B Button (K) 16 => Place your X, or start the next Game
//
// // // // // // // // // // // // // //
//
// >>>>>>>>>>>>>>>> Execution <<<<<<<<<<<<<<<<
//
// 1. Setup
//    - Write the Lines, the Bitmaps, the Positions and the Move Lists to RAM
// 2. New Game
//    - Clear the Board and the Screen, Draw the Grid
//    - Alternate who Starts. If the Computer starts it plays now
// 3. Game Loop
// 4. Blink the Cursor (Every 128 Loops)
// 5. Read the Buttons (New Presses only)
//    1. Game Over            => J or K starts a New Game
//    2. W A S D              => Move the Cursor (Stays on the Board)
//    3. J or K on an empty Cell => Place X, Check the End
//       Then the Computer Moves, Check the End
// 6. Goto (Game Loop)
// - [Check the End]
//   1. 3 of the Player in a Line => Ring the 3 Cells, "YOU WIN" (Wins + 1) or "I WIN"
//   2. 9 Marks                   => "DRAW"
// - [Computer] (Tries in this Order)
//   1. First Move                => A random Corner
//   2. Win                       => Complete its own Line
//   3. Mistake                   => (Sometimes, see Mem[6]) a random empty Cell
//   4. Block                     => Stop a Line of the Player
//   5. Fork                      => A Cell that makes 2 Lines of 2 at once (Cannot be stopped)
//   6. Block the Fork of the Player => 1 Fork: take that Cell. 2 Forks: make 2 in a Line, so the Player has to block
//                                      and that block gives the Player no Fork
//   7. Center | Opposite Corner of the Player | Empty Corner | Empty Edge
//
// Example:
//     Cells:      X . . / . O . / . . X (X in Corners)
//     Computer:   2 Forks for X (Cells 2 and 6) => Plays a Corner that makes 2 in a Line, X has to block
//
// // // // // // // // // // // // // //

// >>>>>>>>>>>>>>>> Setup <<<<<<<<<<<<<<<<
//
// >>>>> Environment
//
LDI r15 240        // I/O base (screen at 240+)
STR r0 r0 -3       // unsigned number mode (253)
STR r0 r0 0        // no wins yet
STR r0 r0 -6       // show number (250)
LDI r1 1
STR r0 r1 1        // the computer "started" the last game, so you start the first
STR r0 r0 2        // no buttons pressed
LDI r1 3
STR r0 r1 6        // the computer makes a mistake one move in 4

// >>>>> Lines :: Mem[24 - 47] => The 3 Cell Addresses of the 8 Lines (3 Rows, 3 Columns, 2 Diagonals)
//
LDI r2 24
LDI r1 8
STR r2 r1 0
LDI r1 9
STR r2 r1 1
LDI r1 10
STR r2 r1 2
LDI r1 11
STR r2 r1 3
LDI r1 12
STR r2 r1 4
LDI r1 13
STR r2 r1 5
LDI r1 14
STR r2 r1 6
LDI r1 15
STR r2 r1 7
LDI r2 32
LDI r1 16
STR r2 r1 0
LDI r1 8
STR r2 r1 1
LDI r1 11
STR r2 r1 2
LDI r1 14
STR r2 r1 3
LDI r1 9
STR r2 r1 4
LDI r1 12
STR r2 r1 5
LDI r1 15
STR r2 r1 6
LDI r1 10
STR r2 r1 7
LDI r2 40
LDI r1 13
STR r2 r1 0
LDI r1 16
STR r2 r1 1
LDI r1 8
STR r2 r1 2
LDI r1 12
STR r2 r1 3
LDI r1 16
STR r2 r1 4
LDI r1 10
STR r2 r1 5
LDI r1 12
STR r2 r1 6
LDI r1 14
STR r2 r1 7

// >>>>> X :: Mem[48 - 53] => 6 x 6, Rows from Bottom to Top
//
LDI r2 48
LDI r1 204
STR r2 r1 0
LDI r1 120
STR r2 r1 1
LDI r1 48
STR r2 r1 2
STR r2 r1 3
LDI r1 120
STR r2 r1 4
LDI r1 204
STR r2 r1 5

// >>>>> O :: Mem[56 - 61] => 6 x 6, Rows from Bottom to Top
//
LDI r2 56
LDI r1 120
STR r2 r1 0
LDI r1 132
STR r2 r1 1
STR r2 r1 2
STR r2 r1 3
STR r2 r1 4
LDI r1 120
STR r2 r1 5

// >>>>> Cell Positions :: Mem[64 - 81] => (x, y) of the Bottom Left of the 8 x 8 Cell, Cell 0 is the Top Left
//
LDI r2 64
LDI r1 1
STR r2 r1 0
LDI r1 23
STR r2 r1 1
LDI r1 12
STR r2 r1 2
LDI r1 23
STR r2 r1 3
STR r2 r1 4
STR r2 r1 5
LDI r1 1
STR r2 r1 6
LDI r1 12
STR r2 r1 7
LDI r2 72
LDI r1 12
STR r2 r1 0
STR r2 r1 1
LDI r1 23
STR r2 r1 2
LDI r1 12
STR r2 r1 3
LDI r1 1
STR r2 r1 4
STR r2 r1 5
LDI r1 12
STR r2 r1 6
LDI r1 1
STR r2 r1 7
LDI r2 80
LDI r1 23
STR r2 r1 0
LDI r1 1
STR r2 r1 1

// >>>>> Corners :: Mem[88 - 91], Edges :: Mem[92 - 95], Opposite Corners :: Mem[96 - 103] (Corner, Opposite)
//
LDI r2 88
LDI r1 8
STR r2 r1 0
LDI r1 10
STR r2 r1 1
LDI r1 14
STR r2 r1 2
LDI r1 16
STR r2 r1 3
LDI r1 9
STR r2 r1 4
LDI r1 11
STR r2 r1 5
LDI r1 13
STR r2 r1 6
LDI r1 15
STR r2 r1 7
LDI r2 96
LDI r1 8
STR r2 r1 0
LDI r1 16
STR r2 r1 1
STR r2 r1 2
LDI r1 8
STR r2 r1 3
LDI r1 10
STR r2 r1 4
LDI r1 14
STR r2 r1 5
STR r2 r1 6
LDI r1 10
STR r2 r1 7

// >>>>>>>>>>>>>>>> New Game <<<<<<<<<<<<<<<<
//
.start_game
    LDI r1 8
    LDI r2 17
    .clear_board
        STR r1 r0 0
        INC r1
        CMP r1 r2
        BRH LT .clear_board
    STR r0 r0 4                // no marks
    STR r0 r0 5                // no cursor on the screen
    STR r15 r0 6               // clear screen buffer (246)
    CAL .draw_grid
    LDI r14 1
    LDI r13 1                  // the cursor is in the middle
    LDI r12 0
    LDI r9 0
    LOD r0 r1 1
    LDI r2 1
    XOR r1 r2 r1
    STR r0 r1 1                // the other player starts
    CMP r1 r0
    BRH EQ .human_starts
        CAL .ai_turn
    .human_starts
    CAL .say_your_move
    CAL .cursor_on
    STR r15 r0 5               // flush screen buffer (245)

// >>>>>>>>>>>>>>>> Game <<<<<<<<<<<<<<<<
//
.loop
    INC r9

    // >>>>> Blink the Cursor
    //
    LDI r1 127
    AND r9 r1 r1
    BRH NE .skip_blink
        CMP r12 r0
        BRH NE .skip_blink     // no cursor after the game
        LOD r0 r1 5
        CMP r1 r0
        BRH EQ .blink_on
            CAL .cursor_off
            JMP .blink_flush
        .blink_on
            CAL .cursor_on
        .blink_flush
        STR r15 r0 5
    .skip_blink

    // >>>>> Input :: new presses only
    //
    LOD r0 r1 -1               // controller (255)
    LDI r2 63
    AND r1 r2 r1
    LOD r0 r2 2                // previous state
    STR r0 r1 2
    XOR r1 r2 r2
    AND r1 r2 r3               // buttons that are new presses
    BRH EQ .loop
    CMP r12 r0
    BRH NE .game_over_state

    LDI r4 8
    AND r3 r4 r4
    BRH EQ .not_up
        CMP r14 r0
        BRH EQ .loop
        CAL .cursor_off
        DEC r14
        JMP .moved
    .not_up
    LDI r4 2
    AND r3 r4 r4
    BRH EQ .not_down
        LDI r4 2
        CMP r14 r4
        BRH EQ .loop
        CAL .cursor_off
        INC r14
        JMP .moved
    .not_down
    LDI r4 1
    AND r3 r4 r4
    BRH EQ .not_left
        CMP r13 r0
        BRH EQ .loop
        CAL .cursor_off
        DEC r13
        JMP .moved
    .not_left
    LDI r4 4
    AND r3 r4 r4
    BRH EQ .not_right
        LDI r4 2
        CMP r13 r4
        BRH EQ .loop
        CAL .cursor_off
        INC r13
        JMP .moved
    .not_right
    LDI r4 48
    AND r3 r4 r4
    BRH EQ .loop
    JMP .place

    .moved
        CAL .cursor_on
        LDI r9 1               // the cursor stays on for a while
        STR r15 r0 5
        JMP .loop

    // >>>>> Place your X
    //
    .place
        CAL .cursor_addr
        LOD r1 r2 0
        CMP r2 r0
        BRH NE .loop           // the cell is taken
        MOV r1 r10
        CAL .cursor_off
        LDI r4 1
        STR r10 r4 0           // X
        MOV r10 r1
        LDI r2 1
        CAL .draw_mark
        LOD r0 r5 4
        INC r5
        STR r0 r5 4
        LDI r1 1
        CAL .after_move
        CMP r3 r0
        BRH NE .ended
        CAL .ai_turn
        CMP r3 r0
        BRH NE .ended
        CAL .say_your_move
        CAL .cursor_on
        STR r15 r0 5
        JMP .loop
    .ended
        LDI r12 1
        STR r15 r0 5
        JMP .loop

    // >>>>> Game over, J or K starts the next game
    //
    .game_over_state
        LDI r4 48
        AND r3 r4 r4
        BRH EQ .loop
        JMP .start_game

// >>>>>>>>>>>>>>>> Moves <<<<<<<<<<<<<<<<
//
// The computer moves and draws its O, r3 = 1 if the game ended
.ai_turn
    CAL .say_my_move
    CAL .ai_move               // r3 = cell address
    LDI r4 2
    STR r3 r4 0
    LOD r0 r5 4
    INC r5
    STR r0 r5 4
    MOV r3 r1
    LDI r2 2
    CAL .draw_mark
    LDI r1 2
    CAL .after_move
    RET

// Did the move of the player (r1) end the game?
// r3 = 1 if it did (Win or Draw), 0 if not
.after_move
    STR r0 r1 7
    CAL .check_win
    LDI r4 255
    CMP r3 r4
    BRH EQ .no_win
        MOV r3 r10             // pointer => the winning line
        LDI r11 3
        .highlight
            LOD r10 r1 0
            CAL .cell_pos
            LDI r4 242
            CAL .ring
            INC r10
            DEC r11
            BRH NE .highlight
        LOD r0 r1 7
        LDI r2 1
        CMP r1 r2
        BRH NE .computer_won
            LOD r0 r5 0
            INC r5
            STR r0 r5 0        // one more win for you
            STR r0 r5 -6       // show number (250)
            CAL .say_you_win
            LDI r3 1
            RET
        .computer_won
            CAL .say_i_win
            LDI r3 1
            RET
    .no_win
    LOD r0 r5 4
    LDI r6 9
    CMP r5 r6
    BRH NE .not_draw
        CAL .say_draw
        LDI r3 1
        RET
    .not_draw
    LDI r3 0
    RET

// Is there a line of 3 of the player (r1)?
// r3 = pointer => the line, 255 if there is none
.check_win
    LDI r2 24
    LDI r8 8
    .win_line
        CAL .eval_line
        LDI r4 3
        CMP r7 r4
        BRH NE .win_next
        MOV r2 r3
        RET
        .win_next
        ADI r2 3
        DEC r8
        BRH NE .win_line
    LDI r3 255
    RET

// >>>>>>>>>>>>>>>> Computer <<<<<<<<<<<<<<<<
//
// The cell the computer plays, r3 = cell address
.ai_move
    // >>>>> First move of the game :: a random corner
    //
    LOD r0 r5 4
    CMP r5 r0
    BRH NE .ai_not_first
        LOD r0 r1 -2           // RNG (254)
        LDI r2 3
        AND r1 r2 r1
        ADI r1 88              // pointer => corners
        LOD r1 r3 0
        RET
    .ai_not_first

    // >>>>> Win
    //
    LDI r1 2
    CAL .find_win
    LDI r4 255
    CMP r3 r4
    BRH NE .ai_done

    // >>>>> Mistake :: sometimes a random empty cell instead
    //
    LOD r0 r2 6
    CMP r2 r0
    BRH EQ .ai_careful         // never
    LOD r0 r1 -2
    AND r1 r2 r1
    BRH NE .ai_careful
        CAL .random_empty
        RET
    .ai_careful

    // >>>>> Block
    //
    LDI r1 1
    CAL .find_win
    LDI r4 255
    CMP r3 r4
    BRH NE .ai_done

    // >>>>> Fork
    //
    LDI r1 2
    CAL .find_fork
    LDI r4 255
    CMP r3 r4
    BRH NE .ai_done

    // >>>>> Block the fork of the player
    //
    LDI r1 1
    CAL .find_fork
    LDI r4 255
    CMP r3 r4
    BRH EQ .ai_no_fork
        LDI r4 2
        CMP r11 r4
        BRH LT .ai_done        // one fork, take that cell
        CAL .find_force        // two forks, make 2 in a line so the player has to defend
        LDI r4 255
        CMP r3 r4
        BRH NE .ai_done
        LDI r2 92
        CAL .pick_empty        // (not needed)
        RET
    .ai_no_fork

    // >>>>> Center
    //
    LDI r4 12
    LOD r4 r5 0
    CMP r5 r0
    BRH NE .ai_opposite
        MOV r4 r3
        RET
    .ai_opposite

    // >>>>> Opposite corner of the player
    //
    LDI r2 96
    LDI r8 4
    .ai_opposite_pair
        LOD r2 r4 0
        LOD r2 r5 1
        LOD r4 r6 0
        LDI r7 1
        CMP r6 r7
        BRH NE .ai_opposite_next
        LOD r5 r6 0
        CMP r6 r0
        BRH NE .ai_opposite_next
        MOV r5 r3
        RET
        .ai_opposite_next
        ADI r2 2
        DEC r8
        BRH NE .ai_opposite_pair

    // >>>>> Empty corner, then empty edge
    //
    LDI r2 88
    CAL .pick_empty
    LDI r4 255
    CMP r3 r4
    BRH NE .ai_done
    LDI r2 92
    CAL .pick_empty
    .ai_done
    RET

// Is there a line with 2 of the player (r1) and an empty cell?
// r3 = the empty cell, 255 if there is none
.find_win
    LDI r2 24
    LDI r8 8
    .fw_line
        CAL .eval_line
        LDI r4 2
        CMP r7 r4
        BRH NE .fw_next
        LDI r4 1
        CMP r5 r4
        BRH NE .fw_next
        RET
        .fw_next
        ADI r2 3
        DEC r8
        BRH NE .fw_line
    LDI r3 255
    RET

// The cells where the player (r1) would make 2 lines with 2 of its own and an empty cell at once
// r3 = the first of them (255 if none), r11 = how many there are
.find_fork
    LDI r11 0
    LDI r3 255
    STR r0 r3 3
    LDI r9 8
    .ff_cell
        LOD r9 r4 0
        CMP r4 r0
        BRH NE .ff_next        // not empty
        STR r9 r1 0            // try the player here
        CAL .count_threats
        STR r9 r0 0            // take it back
        LDI r4 2
        CMP r10 r4
        BRH LT .ff_next
            INC r11
            LOD r0 r4 3
            LDI r5 255
            CMP r4 r5
            BRH NE .ff_next
            STR r0 r9 3        // the first fork
        .ff_next
        INC r9
        LDI r4 17
        CMP r9 r4
        BRH LT .ff_cell
    LOD r0 r3 3
    RET

// A cell where the computer makes 2 in a line, so the player is forced to block the third cell
// and that block does not give the player a fork. r3 = the cell, 255 if there is none
.find_force
    LDI r9 8
    .fo_cell
        LOD r9 r4 0
        CMP r4 r0
        BRH NE .fo_next
        LDI r4 2
        STR r9 r4 0            // try an O here
        LDI r1 2
        CAL .find_win          // r3 = the cell the player must block
        LDI r4 255
        CMP r3 r4
        BRH NE .fo_threat
        STR r9 r0 0            // no 2 in a line, take it back
        JMP .fo_next
        .fo_threat
        MOV r3 r11
        LDI r4 1
        STR r11 r4 0           // the player blocks there
        LDI r1 1
        CAL .count_threats
        STR r11 r0 0
        STR r9 r0 0            // take both back
        LDI r4 2
        CMP r10 r4
        BRH GE .fo_next        // the block would give the player a fork
        MOV r9 r3
        RET
        .fo_next
        INC r9
        LDI r4 17
        CMP r9 r4
        BRH LT .fo_cell
    LDI r3 255
    RET

// How many lines have 2 of the player (r1) and an empty cell? r10 = the number
.count_threats
    LDI r10 0
    LDI r2 24
    LDI r8 8
    .ct_line
        CAL .eval_line
        LDI r4 2
        CMP r7 r4
        BRH NE .ct_next
        LDI r4 1
        CMP r5 r4
        BRH NE .ct_next
            INC r10
        .ct_next
        ADI r2 3
        DEC r8
        BRH NE .ct_line
    RET

// Look at one line (r2 = pointer), r1 = player
// r7 = cells of the player, r5 = empty cells, r3 = an empty cell (255 if none)
.eval_line
    LDI r7 0
    LDI r5 0
    LDI r3 255
    LOD r2 r4 0
    CAL .tally
    LOD r2 r4 1
    CAL .tally
    LOD r2 r4 2
    CAL .tally
    RET
.tally
    LOD r4 r6 0                // r4 = cell address
    CMP r6 r1
    BRH NE .tally_other
        INC r7
        RET
    .tally_other
    CMP r6 r0
    BRH NE .tally_done
        INC r5
        MOV r4 r3
    .tally_done
    RET

// The first empty cell of a list of 4 (r2 = pointer), r3 = cell address, 255 if there is none
.pick_empty
    LDI r8 4
    .pick
        LOD r2 r4 0
        LOD r4 r5 0
        CMP r5 r0
        BRH NE .pick_next
        MOV r4 r3
        RET
        .pick_next
        INC r2
        DEC r8
        BRH NE .pick
    LDI r3 255
    RET

// A random empty cell, r3 = cell address
.random_empty
    .random_cell
        LOD r0 r1 -2           // RNG (254)
        LDI r2 15
        AND r1 r2 r1
        LDI r2 9
        CMP r1 r2
        BRH GE .random_cell    // 0 - 8 only
        ADI r1 8
        LOD r1 r4 0
        CMP r4 r0
        BRH NE .random_cell    // taken
    MOV r1 r3
    RET

// >>>>>>>>>>>>>>>> Cursor <<<<<<<<<<<<<<<<
//
// Address of the cell under the cursor, r1
.cursor_addr
    ADD r14 r14 r1
    ADD r1 r14 r1              // row * 3
    ADD r1 r13 r1
    ADI r1 8
    RET

.cursor_on
    LDI r8 242                 // write pixel
    CAL .cursor_ring
    LDI r1 1
    STR r0 r1 5
    RET
.cursor_off
    LOD r0 r1 5
    CMP r1 r0
    BRH EQ .cursor_done        // not on the screen
    LDI r8 243                 // clear pixel
    CAL .cursor_ring
    STR r0 r0 5
    .cursor_done
    RET

// r8 = 242 (write) or 243 (clear)
.cursor_ring
    CAL .cursor_addr
    CAL .cell_pos
    MOV r8 r4
    CAL .ring
    RET

// >>>>>>>>>>>>>>>> Graphics <<<<<<<<<<<<<<<<
//
// Position of a cell, r1 = cell address => r2 = x, r3 = y (Bottom Left of the 8 x 8 cell)
.cell_pos
    ADD r1 r1 r4
    ADI r4 48                  // pointer => Mem[64 + 2 * cell]
    LOD r4 r2 0
    LOD r4 r3 1
    RET

// Ring around an 8 x 8 cell, r2 = x, r3 = y, r4 = 242 (write) or 243 (clear)
.ring
    MOV r2 r5                  // x
    LDI r6 8
    .ring_row
        STR r15 r5 0           // pixel X (240)
        STR r15 r3 1           // pixel Y (241), the bottom row
        STR r4 r0 0
        MOV r3 r7
        ADI r7 7
        STR r15 r7 1           // the top row
        STR r4 r0 0
        INC r5
        DEC r6
        BRH NE .ring_row
    MOV r3 r5
    INC r5                     // y of the first row of the sides
    LDI r6 6
    .ring_column
        STR r15 r5 1           // pixel Y
        STR r15 r2 0           // the left side
        STR r4 r0 0
        MOV r2 r7
        ADI r7 7
        STR r15 r7 0           // the right side
        STR r4 r0 0
        INC r5
        DEC r6
        BRH NE .ring_column
    RET

// Draw X or O in a cell, r1 = cell address, r2 = player (1 X, 2 O)
.draw_mark
    MOV r2 r8
    CAL .cell_pos
    INC r2
    INC r3                     // the 6 x 6 mark has a margin of 1
    ADD r8 r8 r1
    ADD r1 r1 r1
    ADD r1 r1 r1
    ADI r1 40                  // pointer => bitmap (48 for X, 56 for O)
    LDI r5 6
    CAL .draw_bitmap
    RET

// The lines of the grid
.draw_grid
    LDI r1 10
    LDI r2 1
    LDI r3 30
    CAL .vline
    LDI r1 21
    LDI r2 1
    LDI r3 30
    CAL .vline
    LDI r1 1
    LDI r2 30
    LDI r3 10
    CAL .hline
    LDI r1 1
    LDI r2 30
    LDI r3 21
    CAL .hline
    RET

// Vertical line, r1 = X, r2 = Y Start, r3 = Y End
.vline
    STR r15 r1 0
    .vline_pixel
        STR r15 r2 1
        STR r15 r0 2
        CMP r2 r3
        BRH EQ .vline_done
        INC r2
        JMP .vline_pixel
    .vline_done
    RET

// Horizontal line, r1 = X Start, r2 = X End, r3 = Y
.hline
    STR r15 r3 1
    .hline_pixel
        STR r15 r1 0
        STR r15 r0 2
        CMP r1 r2
        BRH EQ .hline_done
        INC r1
        JMP .hline_pixel
    .hline_done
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

// >>>>>>>>>>>>>>>> Text <<<<<<<<<<<<<<<<
//

.say_your_move
    STR r0 r0 -7               // clear character buffer (249)
    LDI r1 "Y"
    STR r15 r1 7               // write character (247)
    LDI r1 "O"
    STR r15 r1 7
    LDI r1 "U"
    STR r15 r1 7
    LDI r1 "R"
    STR r15 r1 7
    LDI r1 " "
    STR r15 r1 7
    LDI r1 "M"
    STR r15 r1 7
    LDI r1 "O"
    STR r15 r1 7
    LDI r1 "V"
    STR r15 r1 7
    LDI r1 "E"
    STR r15 r1 7
    STR r0 r0 -8               // flush character buffer (248)
    RET

.say_my_move
    STR r0 r0 -7               // clear character buffer (249)
    LDI r1 "M"
    STR r15 r1 7               // write character (247)
    LDI r1 "Y"
    STR r15 r1 7
    LDI r1 " "
    STR r15 r1 7
    LDI r1 "M"
    STR r15 r1 7
    LDI r1 "O"
    STR r15 r1 7
    LDI r1 "V"
    STR r15 r1 7
    LDI r1 "E"
    STR r15 r1 7
    STR r0 r0 -8               // flush character buffer (248)
    RET

.say_you_win
    STR r0 r0 -7               // clear character buffer (249)
    LDI r1 "Y"
    STR r15 r1 7               // write character (247)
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
    STR r0 r0 -8               // flush character buffer (248)
    RET

.say_i_win
    STR r0 r0 -7               // clear character buffer (249)
    LDI r1 "I"
    STR r15 r1 7               // write character (247)
    LDI r1 " "
    STR r15 r1 7
    LDI r1 "W"
    STR r15 r1 7
    LDI r1 "I"
    STR r15 r1 7
    LDI r1 "N"
    STR r15 r1 7
    STR r0 r0 -8               // flush character buffer (248)
    RET

.say_draw
    STR r0 r0 -7               // clear character buffer (249)
    LDI r1 "D"
    STR r15 r1 7               // write character (247)
    LDI r1 "R"
    STR r15 r1 7
    LDI r1 "A"
    STR r15 r1 7
    LDI r1 "W"
    STR r15 r1 7
    STR r0 r0 -8               // flush character buffer (248)
    RET