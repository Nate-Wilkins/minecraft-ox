// >>>>>>>>>>>>>>>> Maze <<<<<<<<<<<<<<<<
// 
// Author:      Nate-Wilkins
// Description: Draws a maze using Randomized Prim's Algorithm.
//
// Features
// - Maze     :: Start Cell | Carve | Frontier
// - Frontier :: Push | Random Pop | Discard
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
// Cells                         :: Odd (x, y) => 1 - 31 => (16 x 16) = 256
// Walls                         :: Even x or y between two Cells
// Border                        :: Left (x = 0) and Bottom (y = 0) are Walls
//                                  Right (x = 31) and Top (y = 31) are Cells
// Lit Pixel                     :: Passage (In the Maze)
// Dark Pixel                    :: Wall    (Not in the Maze)
//
// __Frontier__
// r14                           :: Frontier Length in Bytes (2 per Cell, max 240)
// r3                            :: Pointer => Picked Frontier Cell
//
// __Buffer__
// Mem[2i]                       :: Frontier[i] X
// Mem[2i + 1]                   :: Frontier[i] Y
//
// __Cell__
// r1, r2                        :: Current Cell => Location (x, y)
// r4, r5                        :: Direction => Step (dx, dy)
// r6, r7                        :: Wall Between => Location (x, y)
// r8, r9                        :: Neighbor Cell => Location (x, y)
// r10, r11                      :: Temporary
//
// // // // // // // // // // // // // //
//
// >>>>>>>>>>>>>>>> Execution <<<<<<<<<<<<<<<<
//
// 1. Setup
//    - Assign Initial Data
//    - Carve the Start Cell (15, 15)
//    - Add its Neighbors to the Frontier
// 2. Frontier Loop
// 3. If Frontier is Empty                  => Done
// 4. Pick a Random Frontier Cell and Remove it
//    (Move the Last Entry into its Slot)
// 5. If Cell is already in the Maze        => Discard => Goto (Frontier Loop)
// 6. Pick Random Directions until the Neighbor is on the Board and in the Maze
// 7. Carve the Wall between them and the Cell
// 8. Add the Cell's Neighbors that are not in the Maze to the Frontier
// 9. Flush Screen Buffer
// 10. Goto (Frontier Loop)
// - [Push]
//   1. Neighbor must be on the Board (1 - 31)
//   2. Neighbor must not be in the Maze
//   3. Frontier must not be full
// - [Random Pop]
//   1. Random even Offset
//   2. Subtract the Length until the Offset fits
// - [On the Board]
//   1. (Coordinate - 1) must be less than 31 (Unsigned)
//   2. Coordinates wrap at 32, so this must be checked before reading a Pixel
//
// Example:
//     Cells:      A (3, 3) is in the Maze, B (5, 3) is on the Frontier
//     Carve:      Wall (4, 3) and Cell (5, 3) are drawn
//     Result:     A - B are now connected
//
// // // // // // // // // // // // // //

// >>>>>>>>>>>>>>>> Setup <<<<<<<<<<<<<<<<
//
// >>>>> Environment
//
LDI r15 240        // I/O base (screen at 240+)
LDI r14 0          // frontier is empty
STR r15 r0 6       // clear screen buffer (246)

// >>>>> Start Cell
//
LDI r1 15
LDI r2 15
STR r15 r1 0       // pixel X (240)
STR r15 r2 1       // pixel Y (241)
STR r15 r0 2       // write pixel (242)
CAL .add_frontier

// >>>>>>>>>>>>>>>> Loop <<<<<<<<<<<<<<<<
//
.prim
    // >>>>> Done?
    //
    CMP r14 r0
    BRH EQ .done

    // >>>>> Pick
    //
    LOD r0 r3 -2       // RNG (254)
    LDI r4 254
    AND r3 r4 r3       // random even offset
    .reduce
        CMP r3 r14
        BRH LT .picked
        SUB r3 r14 r3      // offset - length
        JMP .reduce
    .picked
    LOD r3 r1 0        // r1 = x
    LOD r3 r2 1        // r2 = y

    // >>>>> Remove
    //
    ADI r14 -2
    LOD r14 r4 0       // last entry x
    LOD r14 r5 1       // last entry y
    STR r3 r4 0        // move into the picked slot
    STR r3 r5 1

    // >>>>> Discard
    //
    STR r15 r1 0       // pixel X
    STR r15 r2 1       // pixel Y
    LOD r15 r4 4       // load pixel (244)
    CMP r4 r0
    BRH NE .prim       // already in the maze

    // >>>>> Direction
    //
    .pick_dir
        LOD r0 r3 -2       // RNG (254)
        LDI r4 3
        AND r3 r4 r3       // random direction 0 - 3
        LDI r4 0           // dx
        LDI r5 0           // dy
        CMP r3 r0
        BRH NE .dir_down
            LDI r4 1           // 0 => right
            JMP .have_dir
        .dir_down
        LDI r6 1
        CMP r3 r6
        BRH NE .dir_left
            LDI r5 1           // 1 => up (y + 1)
            JMP .have_dir
        .dir_left
        LDI r6 2
        CMP r3 r6
        BRH NE .dir_up
            LDI r4 -1          // 2 => left
            JMP .have_dir
        .dir_up
            LDI r5 -1          // 3 => down (y - 1)
        .have_dir

        ADD r1 r4 r6       // wall x
        ADD r2 r5 r7       // wall y
        ADD r6 r4 r8       // neighbor x
        ADD r7 r5 r9       // neighbor y

        // On the board? (Unsigned (n - 1) < 31 => n is 1 - 31)
        LDI r11 31
        MOV r8 r10
        DEC r10
        CMP r10 r11
        BRH GE .pick_dir   // off the board, try again
        MOV r9 r10
        DEC r10
        CMP r10 r11
        BRH GE .pick_dir   // off the board, try again

        STR r15 r8 0       // pixel X
        STR r15 r9 1       // pixel Y
        LOD r15 r10 4      // load pixel (244)
        CMP r10 r0
        BRH EQ .pick_dir   // neighbor not in the maze, try again

    // >>>>> Carve
    //
    STR r15 r6 0       // wall pixel
    STR r15 r7 1
    STR r15 r0 2       // write pixel (242)
    STR r15 r1 0       // cell pixel
    STR r15 r2 1
    STR r15 r0 2       // write pixel

    // >>>>> Frontier
    //
    CAL .add_frontier

    // >>>>> Flush
    //
    STR r15 r0 5       // flush screen buffer (245)
    JMP .prim

.done
    HLT

// >>>>>>>>>>>>>>>> Frontier <<<<<<<<<<<<<<<<
//
// Push the four neighbors of a cell
// r1, r2 = Cell
.add_frontier
    LDI r3 2
    ADD r1 r3 r8       // right
    MOV r2 r9
    CAL .push_neighbor
    SUB r1 r3 r8       // left
    MOV r2 r9
    CAL .push_neighbor
    MOV r1 r8          // up
    ADD r2 r3 r9
    CAL .push_neighbor
    MOV r1 r8          // down
    SUB r2 r3 r9
    CAL .push_neighbor
    RET

// Push a neighbor if it is on the board, not in the maze, and there is room
// r8, r9 = Neighbor
.push_neighbor
    LDI r11 31
    MOV r8 r10
    DEC r10            // unsigned (x - 1) < 31 => x is 1 - 31
    CMP r10 r11
    BRH GE .push_skip
    MOV r9 r10
    DEC r10
    CMP r10 r11
    BRH GE .push_skip
    STR r15 r8 0       // pixel X
    STR r15 r9 1       // pixel Y
    LOD r15 r10 4      // load pixel (244)
    CMP r10 r0
    BRH NE .push_skip  // already in the maze
    LDI r11 240
    CMP r14 r11
    BRH GE .push_skip  // frontier is full
    STR r14 r8 0       // frontier x
    STR r14 r9 1       // frontier y
    ADI r14 2
    .push_skip
    RET