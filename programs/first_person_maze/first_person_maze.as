// >>>>>>>>>>>>>>>> Maze 3D <<<<<<<<<<<<<<<<
// 
// Author:      Nate-Wilkins
// Description: A first person maze. Walls and depth are drawn as you look down the corridor.
//
// Features
// - Maze   :: Generate (Recursive Backtracker) | Grid in RAM
// - View   :: Depth 4 | Side Walls | Openings | Front Wall | Exit Marker
// - Player :: Walk | Turn Left | Turn Right | Turn Around
// - Score  :: Steps => Number Display | Facing => Character Display
//
// // // // // // // // // // // // // //
//
// >>>>>>>>>>>>>>>> Data <<<<<<<<<<<<<<<<
// 
// __Screen__
// W x H                         :: (32 x 32) = 1024
// r15                           :: I/O Base Address (240)
//
// __Maze__
// Grid                          :: (15 x 15) Blocks, a Block is a Wall (1) or Open (0)
// Cells                         :: Odd (x, y) => 1 - 13 => (7 x 7) = 49
// Walls                         :: Even x or y between two Cells
// Start                         :: Cell (1, 1)
// Exit                          :: Cell (13, 13) => X Marker on the far Wall
//
// __Player__
// r14, r13                      :: Location (x, y)
// r12                           :: Direction (0 North y + 1, 1 East x + 1, 2 South y - 1, 3 West x - 1)
// r11                           :: Steps (0 - 255)
//
// __View__
// Depth                         :: 4 Cells (0 - 3), Frame k is a Square 32 - 2 * L(k) Pixels wide
// L(k)                          :: Left Edge of Frame k => 0, 6, 10, 12, 13 (Right Edge is 31 - L)
// Wall Segment (Cell k)         :: 2 Vertical Lines (Frame k, Frame k + 1) and 2 Diagonals
// Front Wall                    :: Rectangle of Frame k + 1
// r6, r7                        :: Cell being drawn => Location (x, y)
// r8                            :: Pointer => L(k) (Mem[8 + k])
// r10                           :: Mirror (0 Left Side, 31 Right Side) => Pixel X xor Mirror
// r9                            :: Temporary (Line Drawing)
// r1, r2, r3, r4, r5            :: Temporary
//
// __Memory__
// Mem[0 - 3]                    :: Step X of Direction 0 - 3 (0, 1, 0, -1)
// Mem[4 - 7]                    :: Step Y of Direction 0 - 3 (1, 0, -1, 0)
// Mem[8 - 12]                   :: L(k) for k = 0 - 4 (0, 6, 10, 12, 13)
// Mem[13]                       :: Previous State of the Buttons
// Mem[16 - 47]                  :: Grid, 2 Bytes per Row (Bit x of Row y => Mem[16 + y * 2 + x / 8])
// Mem[48 - 96]                  :: Generator Stack, the Direction used to enter each Cell
//
// __Controller__
// Forward (W) 8 (Hold to Walk) | Turn Left (A) 1 | Turn Right (D) 4 | Turn Around (S) 2
//
// // // // // // // // // // // // // //
//
// >>>>>>>>>>>>>>>> Execution <<<<<<<<<<<<<<<<
//
// 1. Setup
//    - Assign Initial Data
//    - Write the Direction Steps and the Frame Table to RAM
//    - Generate the Maze
//    - Face an Open Direction at the Start
//    - Draw the View
// 2. Game Loop
// 3. Poll Game Input
//    1. W Held                        => Move Forward if the Block ahead is Open
//    2. A | D | S New Press           => Turn
// 4. Draw the View and Say the Direction (Only after the Player moved or turned)
// 5. If the Player is on the Exit      => Show "YOU WIN" => End Program
// 6. Goto (Game Loop)
// - [Generate] (Recursive Backtracker)
//   1. Fill the Grid with Walls, Open the Start Cell
//   2. Pick a Random Direction, try all 4 until the Cell 2 Blocks away is a Wall
//   3. Open the Wall between and the Cell, Push the Direction, Move
//   4. If no Direction works           => Pop the Direction and Step Back
//   5. If the Stack is Empty           => Done
// - [Draw View] (for Depth k = 0 - 3)
//   1. Left Block is a Wall            => Draw the Left Wall Segment of the Cell
//   2. Right Block is a Wall           => Draw the Right Wall Segment of the Cell
//   3. Cell is the Exit                => Draw an X on Frame k + 1
//   4. Block ahead is a Wall (or k = 3) => Draw the Front Wall (Rectangle of Frame k + 1), Done
//   5. Else Move the Cell one Block Forward
// - [Mirror]
//   1. Everything is Drawn as the Left Side, the Right Side uses Pixel X xor 31 (= 31 - X)
//
// Example:
//     Corridor:   Walls on both Sides for 2 Cells, an Opening on the Left at Cell 2, a Wall at Cell 3
//     Drawn:      Wall Segments 0 and 1 on both Sides, Right Segment 2, none for the Left Opening
//                 Front Wall at Frame 4
//
// // // // // // // // // // // // // //

// >>>>>>>>>>>>>>>> Setup <<<<<<<<<<<<<<<<
//
// >>>>> Environment
//
LDI r15 240        // I/O base (screen at 240+)
STR r0 r0 -3       // unsigned number mode (253)

// >>>>> Direction Steps :: Mem[0 - 3] X, Mem[4 - 7] Y
//
LDI r1 1
STR r0 r1 1        // East x + 1
STR r0 r1 4        // North y + 1
LDI r1 255
STR r0 r1 3        // West x - 1
STR r0 r1 6        // South y - 1

// >>>>> View Table :: Mem[8 - 12] => L(k)
//
LDI r2 8
LDI r1 6
STR r2 r1 1
LDI r1 10
STR r2 r1 2
LDI r1 12
STR r2 r1 3
LDI r1 13
STR r2 r1 4
STR r2 r0 5        // Mem[13], the buttons are not pressed

// >>>>> Maze
//
CAL .say_building
CAL .generate

// >>>>> Player
//
LDI r14 1
LDI r13 1
LDI r11 0
STR r0 r11 -6      // show number (250)
LDI r12 1          // face East when it is open
LDI r1 2
LDI r2 1
CAL .get_cell
CMP r3 r0
BRH EQ .start_direction
    LDI r12 0          // otherwise North
.start_direction
CAL .render
CAL .say_dir

// >>>>>>>>>>>>>>>> Game <<<<<<<<<<<<<<<<
//
.loop
    // >>>>> Input
    //
    LOD r0 r1 -1           // controller (255)
    LDI r2 15
    AND r1 r2 r1           // W D S A
    LDI r4 13
    LOD r4 r2 0            // previous state
    STR r4 r1 0            // save the current state
    XOR r1 r2 r3
    AND r1 r3 r3           // buttons that are new presses
    LDI r5 8
    AND r1 r5 r5
    BRH NE .go_forward     // W is held
    LDI r5 1
    AND r3 r5 r5
    BRH NE .turn_left
    LDI r5 4
    AND r3 r5 r5
    BRH NE .turn_right
    LDI r5 2
    AND r3 r5 r5
    BRH NE .turn_around
    JMP .loop

    // >>>>> Turn
    //
    .turn_left
        ADI r12 3
        JMP .turned
    .turn_right
        ADI r12 1
        JMP .turned
    .turn_around
        ADI r12 2
    .turned
        LDI r1 3
        AND r12 r1 r12
        CAL .render
        CAL .say_dir
        JMP .loop

    // >>>>> Forward
    //
    .go_forward
        LOD r12 r6 0
        ADD r14 r6 r6          // x ahead
        LOD r12 r7 4
        ADD r13 r7 r7          // y ahead
        MOV r6 r1
        MOV r7 r2
        CAL .get_cell
        CMP r3 r0
        BRH NE .loop           // a wall, stay
        MOV r6 r14
        MOV r7 r13
        INC r11
        STR r0 r11 -6          // show number (250)
        CAL .render
        LDI r1 13
        CMP r14 r1
        BRH NE .moved
        CMP r13 r1
        BRH NE .moved
            JMP .win           // on the exit
        .moved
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

// >>>>>>>>>>>>>>>> View <<<<<<<<<<<<<<<<
//
// Draw what the player sees and flush
.render
    STR r15 r0 6               // clear screen buffer (246)
    MOV r14 r6                 // cell x
    MOV r13 r7                 // cell y
    LDI r8 8                   // pointer => L(0)
    .depth
        // >>>>> Left Wall
        //
        MOV r12 r1
        ADI r1 3
        LDI r2 3
        AND r1 r2 r1           // direction to the left
        CAL .probe
        CMP r3 r0
        BRH EQ .skip_left
            LDI r10 0
            CAL .draw_side
        .skip_left

        // >>>>> Right Wall
        //
        MOV r12 r1
        ADI r1 1
        LDI r2 3
        AND r1 r2 r1           // direction to the right
        CAL .probe
        CMP r3 r0
        BRH EQ .skip_right
            LDI r10 31
            CAL .draw_side
        .skip_right
        LDI r10 0

        // >>>>> Exit
        //
        LDI r1 13
        CMP r6 r1
        BRH NE .skip_exit
        CMP r7 r1
        BRH NE .skip_exit
            CAL .draw_cross
        .skip_exit

        // >>>>> Ahead
        //
        MOV r12 r1
        CAL .probe
        CMP r3 r0
        BRH NE .front          // a wall ahead
        LDI r1 11
        CMP r8 r1
        BRH EQ .front          // the end of the view
        LOD r12 r1 0
        ADD r6 r1 r6           // next cell
        LOD r12 r1 4
        ADD r7 r1 r7
        INC r8
        JMP .depth
    .front
    CAL .draw_front
    STR r15 r0 5               // flush screen buffer (245)
    RET

// The block next to the cell (r6, r7) in direction r1
// r3 = 1 if it is a wall, Clobbers r1 - r5
.probe
    LOD r1 r2 0            // step x
    LOD r1 r3 4            // step y
    ADD r6 r2 r1           // x
    ADD r7 r3 r2           // y
    JMP .get_cell

// Wall segment of the cell on one side, from Frame k to Frame k + 1
// r8 = Pointer => L(k), r10 = Mirror (0 Left, 31 Right)
.draw_side
    LOD r8 r1 0                // near edge, x = L(k)
    MOV r1 r2
    LDI r3 31
    SUB r3 r1 r3
    CAL .vline
    LOD r8 r1 1                // far edge, x = L(k + 1)
    MOV r1 r2
    LDI r3 31
    SUB r3 r1 r3
    CAL .vline
    LOD r8 r1 0                // top line, from (L(k), 31 - L(k)) going right and down
    LDI r2 31
    SUB r2 r1 r2
    LOD r8 r3 1
    SUB r3 r1 r3
    LDI r4 1
    LDI r5 255
    CAL .diag
    LOD r8 r1 0                // bottom line, from (L(k), L(k)) going right and up
    MOV r1 r2
    LOD r8 r3 1
    SUB r3 r1 r3
    LDI r4 1
    LDI r5 1
    CAL .diag
    RET

// Rectangle of Frame k + 1
// r8 = Pointer => L(k), r10 = 0
.draw_front
    LOD r8 r1 1
    LDI r2 31
    SUB r2 r1 r2               // x2 = 31 - L
    MOV r1 r3                  // y = L
    CAL .hline                 // bottom
    LOD r8 r1 1
    LDI r2 31
    SUB r2 r1 r2
    MOV r2 r3                  // y = 31 - L
    CAL .hline                 // top
    LOD r8 r1 1                // x = L
    MOV r1 r2                  // y1 = L
    LDI r3 31
    SUB r3 r1 r3               // y2 = 31 - L
    CAL .vline                 // left
    LOD r8 r2 1                // y1 = L
    LDI r1 31
    SUB r1 r2 r1               // x = 31 - L
    LDI r3 31
    SUB r3 r2 r3               // y2 = 31 - L
    CAL .vline                 // right
    RET

// X across Frame k + 1, marks the exit
// r8 = Pointer => L(k), r10 = 0
.draw_cross
    LOD r8 r1 1                // from (L, L) going right and up
    MOV r1 r2
    LDI r3 32
    SUB r3 r1 r3
    SUB r3 r1 r3               // 32 - 2 * L pixels
    LDI r4 1
    LDI r5 1
    CAL .diag
    LOD r8 r1 1                // from (L, 31 - L) going right and down
    LDI r2 31
    SUB r2 r1 r2
    LDI r3 32
    SUB r3 r1 r3
    SUB r3 r1 r3
    LDI r4 1
    LDI r5 255
    CAL .diag
    RET

// >>>>>>>>>>>>>>>> Lines <<<<<<<<<<<<<<<<
//
// Vertical line, X is mirrored by r10
// r1 = X, r2 = Y Start, r3 = Y End (Start or more)
.vline
    XOR r1 r10 r4
    STR r15 r4 0               // pixel X (240)
    .vline_pixel
        STR r15 r2 1               // pixel Y (241)
        STR r15 r0 2               // write pixel (242)
        CMP r2 r3
        BRH EQ .vline_done
        INC r2
        JMP .vline_pixel
    .vline_done
    RET

// Horizontal line
// r1 = X Start, r2 = X End (Start or more), r3 = Y
.hline
    STR r15 r3 1               // pixel Y
    .hline_pixel
        STR r15 r1 0               // pixel X
        STR r15 r0 2               // write pixel
        CMP r1 r2
        BRH EQ .hline_done
        INC r1
        JMP .hline_pixel
    .hline_done
    RET

// Diagonal line, X is mirrored by r10
// r1 = X, r2 = Y, r3 = Pixels (1 or more), r4 = Step X, r5 = Step Y (1 or 255 for -1)
.diag
    .diag_pixel
        XOR r1 r10 r9
        STR r15 r9 0               // pixel X
        STR r15 r2 1               // pixel Y
        STR r15 r0 2               // write pixel
        ADD r1 r4 r1
        ADD r2 r5 r2
        DEC r3
        BRH NE .diag_pixel
    RET

// >>>>>>>>>>>>>>>> Grid <<<<<<<<<<<<<<<<
//
// Is the block at (r1, r2) a wall?
// r3 = 1 if it is, 0 if it is open, Clobbers r1 - r5
.get_cell
    ADD r2 r2 r4               // y * 2
    RSH r1 r5
    RSH r5 r5
    RSH r5 r5                  // x / 8
    ADD r4 r5 r4
    ADI r4 16                  // grid starts at Mem[16]
    LOD r4 r3 0                // the byte
    LDI r5 7
    AND r1 r5 r1               // bit of the byte
    BRH EQ .get_done
    .get_shift
        RSH r3 r3
        DEC r1
        BRH NE .get_shift
    .get_done
    LDI r5 1
    AND r3 r5 r3
    RET

// Open the block at (r1, r2), it must be a wall
// Clobbers r1 - r5
.set_open
    ADD r2 r2 r4
    RSH r1 r5
    RSH r5 r5
    RSH r5 r5
    ADD r4 r5 r4
    ADI r4 16
    LOD r4 r3 0
    LDI r5 7
    AND r1 r5 r1
    LDI r2 1                   // mask of the bit
    CMP r1 r0
    BRH EQ .mask_done
    .mask_shift
        ADD r2 r2 r2
        DEC r1
        BRH NE .mask_shift
    .mask_done
    XOR r3 r2 r3               // 1 => 0
    STR r4 r3 0
    RET

// >>>>>>>>>>>>>>>> Generate <<<<<<<<<<<<<<<<
//
// Recursive Backtracker, on the grid in RAM
// r6, r7 = Cell, r8 = Stack Pointer, r9 = Direction, r10 = Directions left to try
// r11, r12 = Cell 2 Blocks away
.generate
    // >>>>> Walls everywhere
    //
    LDI r1 16
    LDI r2 255
    LDI r3 48
    .fill
        STR r1 r2 0
        INC r1
        CMP r1 r3
        BRH LT .fill

    // >>>>> Start Cell
    //
    LDI r6 1
    LDI r7 1
    MOV r6 r1
    MOV r7 r2
    CAL .set_open
    LDI r8 48                  // the stack is empty

    .gen_step
        LOD r0 r9 -2           // RNG (254)
        LDI r1 3
        AND r9 r1 r9           // random direction
        LDI r10 4              // directions left to try
        .gen_try
            LOD r9 r1 0
            ADD r1 r1 r1
            ADD r6 r1 r11      // x 2 blocks away
            LOD r9 r1 4
            ADD r1 r1 r1
            ADD r7 r1 r12      // y 2 blocks away

            // Inside the maze? (Unsigned (n - 1) < 13 => n is 1 - 13)
            LDI r2 13
            MOV r11 r1
            DEC r1
            CMP r1 r2
            BRH GE .gen_next
            MOV r12 r1
            DEC r1
            CMP r1 r2
            BRH GE .gen_next

            // Still a wall?
            MOV r11 r1
            MOV r12 r2
            CAL .get_cell
            CMP r3 r0
            BRH EQ .gen_next   // already part of the maze

            // >>>>> Carve
            //
            LOD r9 r1 0
            ADD r6 r1 r1
            LOD r9 r2 4
            ADD r7 r2 r2
            CAL .set_open      // the wall between
            MOV r11 r1
            MOV r12 r2
            CAL .set_open      // the cell
            STR r8 r9 0        // push the direction
            INC r8
            MOV r11 r6
            MOV r12 r7
            JMP .gen_step

        .gen_next
            INC r9
            LDI r1 3
            AND r9 r1 r9
            DEC r10
            BRH NE .gen_try

        // >>>>> Backtrack
        //
        LDI r1 48
        CMP r8 r1
        BRH EQ .gen_done       // the stack is empty
        DEC r8
        LOD r8 r9 0            // direction used to enter this cell
        LDI r1 2
        XOR r9 r1 r9           // opposite direction
        LOD r9 r1 0
        ADD r1 r1 r1
        ADD r6 r1 r6
        LOD r9 r1 4
        ADD r1 r1 r1
        ADD r7 r1 r7
        JMP .gen_step
    .gen_done
    RET

// >>>>>>>>>>>>>>>> Text <<<<<<<<<<<<<<<<
//
.say_dir
    STR r0 r0 -7               // clear character buffer (249)
    LDI r1 "N"
    CMP r12 r0
    BRH EQ .dir_write
    LDI r1 "E"
    LDI r2 1
    CMP r12 r2
    BRH EQ .dir_write
    LDI r1 "S"
    LDI r2 2
    CMP r12 r2
    BRH EQ .dir_write
    LDI r1 "W"
    .dir_write
    STR r15 r1 7               // write character (247)
    STR r0 r0 -8               // flush character buffer (248)
    RET
.say_building
    STR r0 r0 -7
    LDI r1 "M"
    STR r15 r1 7
    LDI r1 "A"
    STR r15 r1 7
    LDI r1 "Z"
    STR r15 r1 7
    LDI r1 "E"
    STR r15 r1 7
    STR r0 r0 -8
    RET