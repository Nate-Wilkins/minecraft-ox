// >>>>>>>>>>>>>>>> Maze <<<<<<<<<<<<<<<<
// 
// Author:      Nate-Wilkins
// Description: Draws a maze using the Recursive Backtracker (Depth First Search).
//
// Features
// - Maze  :: Start Cell | Carve | Backtrack
// - Stack :: Push Direction | Pop Direction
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
// Size                          :: (31 x 31) => Walls and Cells are 1 Pixel
// Cells                         :: Odd (x, y) => 1 - 29 => (15 x 15) = 225
// Walls                         :: Even x or y between two Cells
// Border                        :: Left (x = 0) and Bottom (y = 0) are Walls
//                                  Right (x = 30) and Top (y = 30) are Walls
//                                  x = 31 and y = 31 are the spare Line (Dark)
// Lit Pixel                     :: Passage (In the Maze)
// Dark Pixel                    :: Wall    (Not in the Maze)
//
// __Direction__
// 0 => Right (x + 1)  1 => Up (y + 1)  2 => Left (x - 1)  3 => Down (y - 1)
// Opposite                      :: Direction XOR 2
//
// __Stack__
// r14                           :: Stack Length (1 Byte per Cell, max 224)
// Mem[i]                        :: Direction taken to Enter the i-th Cell
//
// __Cell__
// r1, r2                        :: Current Cell => Location (x, y)
// r3                            :: Direction
// r4, r5                        :: Direction => Step (dx, dy)
// r6, r7                        :: Neighbor Cell => Location (x, y)
// r8, r9                        :: Wall Between => Location (x, y)
// r13                           :: Directions Left to Try
// r10, r11, r12                 :: Temporary
//
// // // // // // // // // // // // // //
//
// >>>>>>>>>>>>>>>> Execution <<<<<<<<<<<<<<<<
//
// 1. Setup
//    - Assign Initial Data
//    - Carve the Start Cell (1, 1)
// 2. Step Loop
// 3. Pick a Random Direction
// 4. Try each of the 4 Directions in turn (Wraps)
//    1. Neighbor must be on the Board
//    2. Neighbor must not be in the Maze
// 5. If a Direction works                  => Carve
// 6. If no Direction works                 => Backtrack
// 7. Goto (Step Loop)
// - [Carve]
//   1. Draw the Wall and the Neighbor
//   2. Push the Direction onto the Stack
//   3. Move to the Neighbor
//   4. Flush Screen Buffer
// - [Backtrack]
//   1. If the Stack is Empty               => Done
//   2. Pop the Direction
//   3. Move two Pixels in the Opposite Direction
// - [Done]
//   1. Flush Screen Buffer
//   2. End Program
//
// Example:
//     Cell:       A (3, 3), Stack: | Right |
//     Try:        Right (5, 3) is in the Maze, Up (3, 5) is empty
//     Carve:      Wall (3, 4) and Cell (3, 5) are drawn
//     Stack:      | Right | Up |
//     Dead End:   Pop Up => Move Down => Back at A (3, 3)
//
// // // // // // // // // // // // // //

// >>>>>>>>>>>>>>>> Setup <<<<<<<<<<<<<<<<
//
// >>>>> Environment
//
LDI r15 240        // I/O base (screen at 240+)
LDI r14 0          // stack is empty
STR r15 r0 6       // clear screen buffer (246)

// >>>>> Start Cell
//
LDI r1 1
LDI r2 1
STR r15 r1 0       // pixel X (240)
STR r15 r2 1       // pixel Y (241)
STR r15 r0 2       // write pixel (242)

// >>>>>>>>>>>>>>>> Game <<<<<<<<<<<<<<<<
//
.step
    // >>>>> Direction
    //
    LOD r0 r3 -2       // RNG (254)
    LDI r10 3
    AND r3 r10 r3      // random direction 0 - 3
    LDI r13 4          // directions left to try

    .try
        CAL .get_step      // r4, r5 = step for r3

        ADD r1 r4 r8       // wall x
        ADD r2 r5 r9       // wall y
        ADD r8 r4 r6       // neighbor x
        ADD r9 r5 r7       // neighbor y

        // On the board? (Unsigned (n - 1) < 29 => n is 1 - 29)
        LDI r11 29
        MOV r6 r10
        DEC r10
        CMP r10 r11
        BRH GE .next_try   // off the board
        MOV r7 r10
        DEC r10
        CMP r10 r11
        BRH GE .next_try   // off the board

        // In the maze?
        STR r15 r6 0       // pixel X
        STR r15 r7 1       // pixel Y
        LOD r15 r10 4      // load pixel (244)
        CMP r10 r0
        BRH EQ .carve      // not in the maze

        .next_try
        INC r3
        LDI r10 3
        AND r3 r10 r3      // next direction (wraps 3 -> 0)
        DEC r13
        BRH NE .try

    // >>>>> Backtrack
    //
    CMP r14 r0
    BRH EQ .done           // stack is empty
    DEC r14
    LOD r14 r3 0           // direction used to enter this cell
    LDI r10 2
    XOR r3 r10 r3          // opposite direction
    CAL .get_step
    ADD r1 r4 r1           // move back one cell (two pixels)
    ADD r1 r4 r1
    ADD r2 r5 r2
    ADD r2 r5 r2
    JMP .step

    // >>>>> Carve
    //
    .carve
        STR r15 r8 0       // wall pixel
        STR r15 r9 1
        STR r15 r0 2       // write pixel (242)
        STR r15 r6 0       // cell pixel
        STR r15 r7 1
        STR r15 r0 2       // write pixel
        STR r14 r3 0       // push direction
        INC r14
        MOV r6 r1          // move to the neighbor
        MOV r7 r2

        // >>>>> Flush
        //
        STR r15 r0 5       // flush screen buffer (245)
        JMP .step

.done
    STR r15 r0 5       // flush screen buffer (245)
    HLT

// >>>>>>>>>>>>>>>> Direction <<<<<<<<<<<<<<<<
//
// Step for a direction
// r3 = Direction, r4, r5 = Step (dx, dy)
.get_step
    LDI r4 0
    LDI r5 0
    CMP r3 r0
    BRH NE .step_up
        LDI r4 1           // 0 => right
        RET
    .step_up
    LDI r10 1
    CMP r3 r10
    BRH NE .step_left
        LDI r5 1           // 1 => up (y + 1)
        RET
    .step_left
    LDI r10 2
    CMP r3 r10
    BRH NE .step_down
        LDI r4 -1          // 2 => left
        RET
    .step_down
        LDI r5 -1          // 3 => down (y - 1)
        RET